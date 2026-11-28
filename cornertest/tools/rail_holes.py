#!/usr/bin/env python3
"""Corner test: the hole test along the rail.

Each stop (walker S meters along his route, the camera where the rail puts it) is rendered
with a magenta and with a green background, at several mouse-parallax positions. A pixel that
differs between the two shows the bare background: a hole. Writes <out>/holes_s<S>.png maps
(holes in red over a dimmed frame) and prints the hole count and bounding box per stop.
Exit code 1 if any hole is found.

usage:
  python cornertest/tools/rail_holes.py [--s 0,14,27,...] [--out DIR] [--par rest|all] [--jobs 4]
"""
import argparse
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from PIL import Image

PROJECT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
STOPS = "0,7,14,20,27,33,38,43,48,51,53,56,58,61,63,65,67,72,80,86,92,98,104"
PARS = {"rest": ["0,0"], "all": ["0,0", "-1,-1", "1,-1", "-1,1", "1,1"]}


def render(path, s, par, color):
    cmd = [sys.executable, os.path.join(PROJECT, "tools", "shot.py"), path, "--scene", "cornertest", "--no-actors",
           "--extra=--rail=" + s, "--extra=--par=" + par, "--extra=--gap-color=" + color]
    subprocess.run(cmd, capture_output=True, text=True)
    return os.path.exists(path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--s", default=STOPS)
    ap.add_argument("--out", default="screenshots/cornertest/holes")
    ap.add_argument("--par", default="rest", choices=list(PARS))
    ap.add_argument("--jobs", type=int, default=4)
    a = ap.parse_args()
    out = os.path.join(PROJECT, a.out)
    os.makedirs(out, exist_ok=True)
    stops = [x.strip() for x in a.s.split(",") if x.strip()]
    jobs = []
    for s in stops:
        for pi, par in enumerate(PARS[a.par]):
            for col, tag in (("#ff00ff", "m"), ("#00ff00", "g")):
                jobs.append((os.path.join(out, "_s%s_p%d_%s.png" % (s.replace(".", "_"), pi, tag)), s, par, col))
    # --no-actors: the walker is not placed, so the camera would stay at s = 0; the rail reads
    # --rail itself, see camera_rail.gd (_place_walker falls back to the bare progress)
    with ThreadPoolExecutor(a.jobs) as ex:
        list(ex.map(lambda j: render(*j), jobs))
    total = 0
    for s in stops:
        worst = 0
        for pi, par in enumerate(PARS[a.par]):
            base = os.path.join(out, "_s%s_p%d_" % (s.replace(".", "_"), pi))
            if not (os.path.exists(base + "m.png") and os.path.exists(base + "g.png")):
                print("s=%-5s par=%-6s RENDER FAILED" % (s, par))
                total += 1
                continue
            m = np.asarray(Image.open(base + "m.png").convert("RGB")).astype(int)
            g = np.asarray(Image.open(base + "g.png").convert("RGB")).astype(int)
            hole = np.abs(m - g).sum(axis=2) > 6
            n = int(hole.sum())
            total += n
            if n > worst:
                worst = n
                ys, xs = np.nonzero(hole)
                dim = (m * 0.35).astype(np.uint8)
                dim[hole] = (255, 40, 40)
                Image.fromarray(dim).save(os.path.join(out, "holes_s%s.png" % s.replace(".", "_")))
                print("s=%-5s par=%-6s %7d hole px  box u %d..%d  v %d..%d" % (s, par, n, xs.min(), xs.max(), ys.min(), ys.max()))
        if worst == 0:
            print("s=%-5s ok" % s)
            stale = os.path.join(out, "holes_s%s.png" % s.replace(".", "_"))
            if os.path.exists(stale):
                os.remove(stale)
    for f in os.listdir(out):
        if f.startswith("_s"):
            os.remove(os.path.join(out, f))
    print("TOTAL hole px: %d" % total)
    sys.exit(1 if total else 0)


if __name__ == "__main__":
    main()
