#!/usr/bin/env python3
"""Verify the CPMA asset blob (raw build/assets.bin or __DATA,__cpassets in the dylib)."""
import struct, sys, io, os

SECT = b"__cpassets"
SEG = b"__DATA"


def section_from_macho(path):
    data = open(path, "rb").read()
    magic = struct.unpack_from("<I", data, 0)[0]
    if magic != 0xFEEDFACF:
        sys.exit("not a 64-bit little-endian Mach-O: 0x%08x" % magic)
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == 0x19:
            nsects = struct.unpack_from("<I", data, off + 64)[0]
            so = off + 72
            for _ in range(nsects):
                sectname = data[so:so + 16].split(b"\x00")[0]
                segname = data[so + 16:so + 32].split(b"\x00")[0]
                addr, size, foff = struct.unpack_from("<QQI", data, so + 32)
                if sectname == SECT and segname == SEG:
                    return data[foff:foff + size], foff
                so += 80
        off += cmdsize
    sys.exit("section not found")

def load_names():
    idx = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Sources", "CPPetAssetIndex.m")
    names = []
    if os.path.isfile(idx):
        for line in open(idx, encoding="utf-8"):
            line = line.strip()
            if line.startswith('{ "'):
                names.append(line.split('"')[1])
    return names


def scan_pngs(blob, start):
    pos = start
    found = []
    while pos + 8 <= len(blob):
        if blob[pos:pos + 8] == b"\x89PNG\r\n\x1a\n":
            end = pos + 8
            ok = False
            while end + 12 <= len(blob):
                ln = struct.unpack_from(">I", blob, end)[0]
                typ = blob[end + 4:end + 8]
                end += 12 + ln
                if typ == b"IEND":
                    ok = True
                    break
            if ok:
                found.append((pos, end - pos))
                pos = end
                while pos % 4:
                    pos += 1
                continue
        pos += 1
    return found


def load_table():
    idx = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Sources", "CPPetAssetIndex.m")
    out = []
    if os.path.isfile(idx):
        for line in open(idx, encoding="utf-8"):
            line = line.strip()
            if line.startswith('{ "'):
                parts = line.split('"')
                name = parts[1]
                nums = parts[2].replace(",", " ").split()
                out.append((name, int(nums[0]), int(nums[1])))
    return out


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else "build/assets.bin"
    if open(path, "rb").read(4) == b"CPMA":
        blob = open(path, "rb").read()
        where = "raw blob"
    else:
        blob, foff = section_from_macho(path)
        where = "Mach-O section @0x%x" % foff
    if blob[:4] != b"CPMA":
        sys.exit("bad magic %r" % blob[:4])
    version, count, header_size = struct.unpack_from("<III", blob, 4)
    print("source   : %s" % where)
    print("blob     : magic=CPMA version=%d header=%d entries=%d size=%d (%.2f MB)"
          % (version, header_size, count, len(blob), len(blob) / 1e6))
    table = load_table()
    print("table    : %d rows from CPPetAssetIndex.m" % len(table))
    bad = []
    for name, off, ln in table:
        if off < header_size or off + ln > len(blob):
            bad.append((name, "out of bounds"))
        elif not name.startswith("meta/") and blob[off:off + 8] != b"\x89PNG\r\n\x1a\n":
            bad.append((name, "not a PNG"))
    print("table chk: %s" % ("OK — every row points at a PNG inside the blob" if not bad else "FAIL %r" % bad[:5]))
    found = scan_pngs(blob, header_size)
    print("png scan : %d payloads, %.2f MB total" % (len(found), sum(l for _, l in found) / 1e6))
    poses = {}
    for name, _, _ in table:
        if "/" in name:
            cid, pose = name.split("/", 1)
            poses.setdefault(cid, []).append(pose)
    for cid in sorted(poses):
        print("  %-9s %2d: %s" % (cid, len(poses[cid]), ", ".join(sorted(poses[cid]))))
    try:
        from PIL import Image
        if found:
            im = Image.open(io.BytesIO(blob[found[0][0]:found[0][0] + found[0][1]]))
            print("first png: %s %s" % (im.size, im.mode))
    except Exception as exc:
        print("(PIL skipped: %s)" % exc)
    if len(table) != count or bad:
        sys.exit("FAILED")
    print("VERIFY OK: %d/%d entries" % (len(table), count))


if __name__ == "__main__":
    main()
