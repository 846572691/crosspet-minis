#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
CrossPet Minis — asset packer
=============================
Takes the CrossPet character pack (https://github.com/lokicorvus/crosspet,
CC BY-NC-SA 4.0) and packs the poses the iOS desk pet needs into one binary
blob that gets linked straight into the dylib via `-sectcreate __DATA __cpassets`.

Outputs
-------
  build/assets.bin            blob (magic "CPMA" + u32 version + u32 count + PNG payloads)
  Sources/CPPetAssetIndex.m   generated name/offset/length table
  build/assets_report.txt     human readable summary

Blob layout (little endian):
  0x00  'C' 'P' 'M' 'A'
  0x04  u32 version  (= 1)
  0x08  u32 entry count
  0x0C  u32 header size (= 16)
  0x10  payloads...   (each entry 4-byte aligned)

Pose set per character (only if the webp exists in the pack):
  idle, idle-2, idle-3, idle-blink, pat, pat-2, happy, happy-2,
  thinking, thinking-2, sleeping, sleeping-2, proud
Plus one meta entry:  meta/characters.json  (names, accents, greeting, lines)
"""
import argparse
import io
import json
import os
import struct
import sys

try:
    from PIL import Image
except Exception as exc:  # pragma: no cover
    sys.exit("Pillow is required: apk add py3-pillow / apt-get install python3-pil (%s)" % exc)

CHARS = ["claude", "gpt", "deepseek", "gemini", "glm",
         "qwen", "kimi", "grok", "doubao", "minimax"]

POSES = ["idle", "idle-2", "idle-3", "idle-blink",
         "pat", "pat-2", "happy", "happy-2",
         "thinking", "thinking-2", "sleeping", "sleeping-2", "proud",
         "hum", "stretch", "yawn", "surprised",
         "listening", "asking",
         "writing", "reading", "reading-2", "running", "searching", "delegating",
         "annoyed", "puffed", "sulk", "forgiven", "coaxed", "dizzy",
         "greet_dawn", "greet_morning", "greet_noon", "greet_afternoon", "greet_evening", "greet_night",
         "drink", "fest_newyear", "fest_spring",
         "avatar"]

LINE_KEYS = ["idle", "thinking", "reading", "writing", "happy", "proud",
             "pat", "sleeping", "tired", "surprised", "hum", "stretch", "yawn",
             "listening", "asking", "running", "searching", "delegating", "oops",
             "annoyed", "puffed", "sulk", "dizzy", "coaxed", "forgiven", "bye",
             "greet_dawn", "greet_morning", "greet_noon", "greet_afternoon", "greet_evening", "greet_night",
             "poke", "eat", "dance", "lion", "rope", "work", "drink", "read", "stroll", "play", "drag"]

TARGET_H = 360          # pixel height of every packed frame (3x of the 132pt pet)
QUANT_COLORS = 256      # PNG8 palette -> ~8x smaller than RGBA
SKIP_POSES = {"mini"}   # never packed


def png_bytes(src, height):
    im = Image.open(src)
    im = im.convert("RGBA")
    w, h = im.size
    if h != height:
        nw = max(1, int(round(w * height / float(h))))
        im = im.resize((nw, height), Image.LANCZOS)
    q = im.quantize(colors=QUANT_COLORS, method=Image.FASTOCTREE, dither=Image.NONE)
    buf = io.BytesIO()
    q.save(buf, "PNG", optimize=True)
    return buf.getvalue()


def build_meta(chars_dir, present):
    out = {"version": 1, "source": "crosspet", "chars": []}
    for cid in CHARS:
        if cid not in present:
            continue
        cj = os.path.join(chars_dir, cid, "character.json")
        try:
            with open(cj, "r", encoding="utf-8") as fh:
                d = json.load(fh)
        except Exception:
            d = {}
        raw_lines = d.get("lines") or {}
        lines = {}
        for k in LINE_KEYS:
            v = raw_lines.get(k)
            if isinstance(v, list):
                v = [str(x) for x in v if isinstance(x, (str, int, float))]
                if v:
                    lines[k] = v
        out["chars"].append({
            "id": cid,
            "name": d.get("name") or cid,
            "accent": d.get("accent") or "#8e8e93",
            "greeting": d.get("greeting") or "",
            "lines": lines,
        })
    # per-character extra lines (tools/character_lines.json) -> appended into chars[i]["lines"]
    cl_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "character_lines.json")
    if os.path.isfile(cl_path):
        try:
            with open(cl_path, "r", encoding="utf-8") as fh:
                cl = json.load(fh)
            for ch in out["chars"]:
                extra_cl = cl.get(ch["id"]) or {}
                for k, v in extra_cl.items():
                    if not isinstance(v, list):
                        continue
                    cur = ch["lines"].get(k) or []
                    ch["lines"][k] = cur + [str(x) for x in v if str(x)]
        except Exception as exc:
            print("  ! character_lines.json skipped: %s" % exc)

    extra_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "extra_lines.json")
    if os.path.isfile(extra_path):
        try:
            with open(extra_path, "r", encoding="utf-8") as fh:
                extra = json.load(fh)
            if isinstance(extra, dict):
                out["extra"] = {k: [str(x) for x in v] for k, v in extra.items() if isinstance(v, list)}
        except Exception as exc:
            print("  ! extra_lines.json skipped: %s" % exc)
    return json.dumps(out, ensure_ascii=False, separators=(",", ":")).encode("utf-8")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--chars-dir", required=True, help="crosspet/characters directory")
    ap.add_argument("--out", default="build/assets.bin")
    ap.add_argument("--index", default="Sources/CPPetAssetIndex.m")
    ap.add_argument("--report", default="build/assets_report.txt")
    ap.add_argument("--height", type=int, default=TARGET_H)
    args = ap.parse_args()

    chars_dir = args.chars_dir
    present = [c for c in CHARS if os.path.isdir(os.path.join(chars_dir, c))]
    if not present:
        sys.exit("no character directories under %s" % chars_dir)

    entries = []   # (name, bytes)

    # 1) meta first
    entries.append(("meta/characters.json", build_meta(chars_dir, present)))

    # 2) frames
    for cid in present:
        for pose in POSES:
            if pose in SKIP_POSES:
                continue
            src = os.path.join(chars_dir, cid, pose + ".webp")
            if not os.path.isfile(src):
                src = os.path.join(chars_dir, cid, pose + ".png")
            if not os.path.isfile(src):
                continue
            try:
                h = 160 if pose == "avatar" else args.height
                data = png_bytes(src, h)
            except Exception as exc:
                print("  ! %s/%s failed: %s" % (cid, pose, exc))
                continue
            entries.append(("%s/%s" % (cid, pose), data))

    # 3) blob
    header_size = 16
    blob = bytearray()
    table = []
    cursor = header_size
    for name, data in entries:
        pad = (4 - (cursor % 4)) % 4
        if pad:
            blob += b"\x00" * pad
            cursor += pad
        table.append((name, cursor, len(data)))
        blob += data
        cursor += len(data)
    final = bytearray(b"CPMA") + struct.pack("<III", 1, len(entries), header_size) + blob

    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    with open(args.out, "wb") as fh:
        fh.write(final)

    # 4) ObjC table
    lines = []
    lines.append("// Generated by tools/build_assets.py — DO NOT EDIT.")
    lines.append("// Source art: CrossPet (https://github.com/lokicorvus/crosspet), CC BY-NC-SA 4.0")
    lines.append('#import "CPPetAssetIndex.h"')
    lines.append("")
    lines.append("const CPPetAssetEntry kCPPetAssetEntries[] = {")
    for name, off, ln in table:
        lines.append('    { "%s", %d, %d },' % (name, off, ln))
    lines.append("};")
    lines.append("const uint32_t kCPPetAssetCount = %d;" % len(table))
    lines.append("")
    idx_dir = os.path.dirname(os.path.abspath(args.index))
    if idx_dir and not os.path.isdir(idx_dir):
        os.makedirs(idx_dir)
    with open(args.index, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines))

    # 5) report
    rep = []
    rep.append("chars: %s" % ", ".join(present))
    rep.append("entries: %d" % len(table))
    rep.append("blob size: %.2f MB (%d bytes)" % (len(final) / 1e6, len(final)))
    per_char = {}
    for name, off, ln in table:
        if name.startswith("meta/"):
            continue
        cid = name.split("/")[0]
        per_char.setdefault(cid, [0, 0])
        per_char[cid][0] += 1
        per_char[cid][1] += ln
    for cid in present:
        if cid in per_char:
            rep.append("  %-9s %2d frames  %.2f MB" % (cid, per_char[cid][0], per_char[cid][1] / 1e6))
    missing = {}
    for cid in present:
        names = {n.split("/")[1] for n, _, _ in table if n.startswith(cid + "/")}
        miss = [p for p in POSES if p not in names]
        if miss:
            missing[cid] = miss
    rep.append("poses absent from the pack (runtime falls back): %s" % json.dumps(missing, ensure_ascii=False))
    with open(args.report, "w", encoding="utf-8") as fh:
        fh.write("\n".join(rep) + "\n")
    print("\n".join(rep))


if __name__ == "__main__":
    main()
