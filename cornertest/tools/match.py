#!/usr/bin/env python3
"""Corner test: does the rebuilt city match scene 1 from the scene 1 camera?

Renders cornertest at rail position 0 and compares it with scene 1 (rendered fresh).
Prints the mean absolute error (0..255) and the share of pixels that differ by more than 8/255
in any channel, for the whole frame or a --region, plus the worst 80 px cells. Writes
<out>_diff.png (difference x4) and <out>_sbs.png (scene 1 above, rebuild below; crop of the region).

usage:
  python cornertest/tools/match.py [--region u0,v0,u1,v1] [--out screenshots/cornertest/match]
                                   [--only a,b] [--no-actors] [--time T]
--only renders just those regions of BOTH scenes (the region names are the same), to judge one piece.
"""
import argparse
import os
import subprocess
import sys

import numpy as np
from PIL import Image

PROJECT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def shot(path, scene, a):
    cmd = [sys.executable, os.path.join(PROJECT, "tools", "shot.py"), path, "--scene", scene, "--time", str(a.time)]
    if a.only:
        cmd += ["--only", a.only]
    if a.no_actors or a.only:
        cmd.append("--no-actors")
    p = subprocess.run(cmd, capture_output=True, text=True)
    for line in p.stdout.splitlines():
        if "ERROR" in line or "   at:" in line or "NO SCREENSHOT" in line:
            print("[%s] %s" % (scene, line))
    return np.asarray(Image.open(path).convert("RGB")).astype(int)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--region", default="")
    ap.add_argument("--out", default="screenshots/cornertest/match")
    ap.add_argument("--only", default="")
    ap.add_argument("--no-actors", action="store_true")
    ap.add_argument("--time", type=float, default=0.0)
    a = ap.parse_args()
    out = os.path.join(PROJECT, a.out)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    ref = shot(out + "_ref.png", "city", a)
    new = shot(out + "_new.png", "cornertest", a)
    u0, v0, u1, v1 = 0, 0, ref.shape[1], ref.shape[0]
    if a.region:
        u0, v0, u1, v1 = [int(float(x)) for x in a.region.split(",")]
    d = np.abs(ref - new)
    r = d[v0:v1, u0:u1]
    bad = r.max(axis=2) > 8
    print("region u %d..%d v %d..%d: MAE %.3f, pixels off by > 8/255: %.3f %% (%d px)" % (u0, u1, v0, v1, r.mean(), 100.0 * bad.mean(), int(bad.sum())))
    cells = []
    for y in range(v0, v1, 80):
        for x in range(u0, u1, 80):
            c = d[y:min(y + 80, v1), x:min(x + 80, u1)]
            cells.append((float(c.mean()), x, y))
    cells.sort(reverse=True)
    for m, x, y in cells[:8]:
        if m > 0.5:
            rm = ref[y:y + 80, x:x + 80].reshape(-1, 3).mean(axis=0)
            nm = new[y:y + 80, x:x + 80].reshape(-1, 3).mean(axis=0)
            print("  cell u %4d v %4d  MAE %6.2f  scene1 #%02x%02x%02x  rebuild #%02x%02x%02x" % ((x, y, m) + tuple(int(v) for v in rm) + tuple(int(v) for v in nm)))
    Image.fromarray(np.clip(d * 4, 0, 255).astype(np.uint8)).save(out + "_diff.png")
    sbs = np.concatenate([ref[v0:v1, u0:u1], new[v0:v1, u0:u1]], axis=0).astype(np.uint8)
    Image.fromarray(sbs).save(out + "_sbs.png")
    print(out + "_diff.png")


if __name__ == "__main__":
    main()
