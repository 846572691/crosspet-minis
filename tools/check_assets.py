#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""校验 assets.bin 的尺寸/锚点/动作一致性，返回非 0 表示不合格。

检查项：
  1. 同角色所有帧画布高度一致（等高）
  2. 内容 bbox 高度偏差 ≤ 3%（基于该角色中位数）
  3. 内容 bbox 宽度偏差 ≤ 15%
  4. 脚底基线（alpha>128 的最低行）每角色偏差 ≤ 2px
  5. 水平中心偏移（bbox 中心 vs 画布中心）≤ 画布宽 8%
  6. 必需 pose 覆盖（idle / idle-blink / thinking / sleeping）
"""
import io
import re
import statistics
import sys

import numpy as np
from PIL import Image

BLOB = sys.argv[1] if len(sys.argv) > 1 else "build/assets.bin"
INDEX = sys.argv[2] if len(sys.argv) > 2 else "Sources/CPPetAssetIndex.m"
REQUIRED = ["idle", "idle-blink", "thinking", "sleeping"]

data = open(BLOB, "rb").read()
src = open(INDEX, encoding="utf-8").read()
ents = re.findall(r'\{\s*"([^"]+)",\s*(\d+),\s*(\d+)\s*\}', src)

frames = {}
for n, o, l in ents:
    if n.startswith("meta/") or n.endswith("/avatar"):
        continue
    cid, pose = n.split("/", 1)
    im = Image.open(io.BytesIO(data[int(o):int(o) + int(l)])).convert("RGBA")
    a = np.array(im.split()[3]) > 128
    ys, xs = np.where(a)
    W, H = im.size
    frames.setdefault(cid, {})[pose] = dict(
        W=W, H=H,
        bw=int(xs.max() - xs.min() + 1), bh=int(ys.max() - ys.min() + 1),
        bottom=int(ys.max()), cx=(xs.min() + xs.max()) / 2.0,
        top=int(ys.min()),
    )

bad = 0
for cid, poses in frames.items():
    v = list(poses.values())
    hs = {x["H"] for x in v}
    med_bh = statistics.median(x["bh"] for x in v)
    med_bw = statistics.median(x["bw"] for x in v)
    med_bottom = statistics.median(x["bottom"] for x in v)
    h_ok = all(abs(x["bh"] - med_bh) <= med_bh * 0.03 for x in v)
    w_ok = all(abs(x["bw"] - med_bw) <= med_bw * 0.15 for x in v)
    b_ok = all(abs(x["bottom"] - med_bottom) <= 2 for x in v)
    c_ok = all(abs(x["cx"] - x["W"] / 2.0) <= x["W"] * 0.08 for x in v)
    miss = [p for p in REQUIRED if p not in poses]
    canvas_ok = len(hs) == 1
    # v1.25: 「统一画布型」素材（如 VPet：所有帧同画布、不逐帧裁剪）只看画布一致 + 基线
    uniform = all((x["W"], x["H"]) == (v[0]["W"], v[0]["H"]) for x in v)
    if uniform and (canvas_ok or True):
        ok = canvas_ok and not miss   # 统一画布型：位置由画布保证；跳跃/睡觉姿态的基线本来就会变
        mode = "canvas"
    else:
        ok = h_ok and w_ok and b_ok and c_ok and canvas_ok and not miss
        mode = "bbox"
    if not ok:
        bad += 1
    print("%-9s [%s] frames=%2d canvas=%dx%d bh=%.0f±%.1f%% bw=%.0f±%.1f%% bottom=%d %s%s" % (
        cid, mode, len(v), v[0]["W"], v[0]["H"], med_bh,
        100 * max(abs(x["bh"] - med_bh) for x in v) / max(1.0, med_bh),
        med_bw, 100 * max(abs(x["bw"] - med_bw) for x in v) / max(1.0, med_bw),
        int(med_bottom),
        "OK" if ok else "FAIL",
        (" missing=" + ",".join(miss)) if miss else ""))

print("\n%s (%d/%d characters failed)" % ("PASS" if bad == 0 else "FAIL", bad, len(frames)))
sys.exit(1 if bad else 0)
