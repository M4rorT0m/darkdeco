#!/usr/bin/env python3
"""Sample colors (3x3 median) from the concept art, and optionally from a render.

usage: python tools/sample.py "u,v" ["u,v" ...] [--shot RENDER.png] [--r 1]
       python tools/sample.py --rect x0,y0,x1,y1 [--shot RENDER.png]   (median + mean of a rect)
"""
import argparse, os
import numpy as np
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# another scene's concept: set DECO_CONCEPT (e.g. casino/reference/concept.png)
CONCEPT = os.environ.get("DECO_CONCEPT") or os.path.join(ROOT, "reference", "concept.jpg")

def hexc(m): return "#%02x%02x%02x" % tuple(int(round(c)) for c in m)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("points", nargs="*")
    ap.add_argument("--shot", default="")
    ap.add_argument("--rect", default="")
    ap.add_argument("--r", type=int, default=1)
    a = ap.parse_args()
    ims = [("concept", np.asarray(Image.open(CONCEPT).convert("RGB")).astype(float))]
    if a.shot:
        im = Image.open(a.shot).convert("RGB")
        if im.size != (1672, 941): im = im.resize((1672, 941), Image.LANCZOS)
        ims.append(("render", np.asarray(im).astype(float)))
    if a.rect:
        x0, y0, x1, y1 = [int(v) for v in a.rect.split(",")]
        for name, im in ims:
            p = im[y0:y1, x0:x1].reshape(-1, 3)
            print(f"{name:8s} rect median {hexc(np.median(p, 0))} mean {hexc(p.mean(0))} min {hexc(p.min(0))} max {hexc(p.max(0))}")
    for pt in a.points:
        u, v = [int(float(x)) for x in pt.split(",")]
        line = f"({u:4d},{v:3d})"
        for name, im in ims:
            p = im[max(0, v - a.r):v + a.r + 1, max(0, u - a.r):u + a.r + 1].reshape(-1, 3)
            line += f"  {name} {hexc(np.median(p, 0))}"
        print(line)

if __name__ == "__main__":
    main()
