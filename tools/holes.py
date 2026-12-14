#!/usr/bin/env python3
"""Prove a scene has no holes anywhere in its camera drift box.

Renders the scene at the corners, face centers and center of the drift box
(DRIFT_MIN..DRIFT_MAX from the scene config), each twice: once with a magenta and once with
a green background (--gap-color). Any pixel that differs between the two shows the bare
background, fully or partially, so it is a hole. Exit code 1 if any hole is found.

usage:
  python tools/holes.py [--scene city|rooftops] [--out DIR] [--jobs 4] [--extra=--foo ...]
"""
import argparse
import itertools
import os
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from PIL import Image

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONFIGS = {"city": "scripts/scenes/city.gd", "rooftops": "rooftops/scene.gd", "undercity": "undercity/scene.gd", "interior": "interior/scene.gd",
           "casino": "casino/scene.gd", "seraphine": "seraphine/scene.gd"}


def read_vec3(src: str, name: str):
    m = re.search(r"const\s+%s\s*:?=\s*Vector3\(([^)]*)\)" % name, src)
    if not m:
        raise SystemExit("no %s in the scene config" % name)
    return [float(v) for v in m.group(1).split(",")]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--scene", default="city")
    ap.add_argument("--out", default="")
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--extra", action="append", default=[])
    a = ap.parse_args()
    src = open(os.path.join(PROJECT, CONFIGS.get(a.scene, a.scene)), encoding="utf-8").read()
    lo, hi = read_vec3(src, "DRIFT_MIN"), read_vec3(src, "DRIFT_MAX")
    mid = [(l + h) / 2 for l, h in zip(lo, hi)]
    offs = set(itertools.product(*zip(lo, hi)))                    # 8 corners
    for i in range(3):                                             # 6 face centers
        for v in (lo[i], hi[i]):
            o = list(mid)
            o[i] = v
            offs.add(tuple(o))
    offs.add(tuple(mid))
    offs.add((0.0, 0.0, 0.0))
    offs = sorted(offs)
    out = a.out or os.path.join(tempfile.gettempdir(), "darkdeco_holes", a.scene)
    os.makedirs(out, exist_ok=True)

    def name(o):
        return "o_" + "_".join("%+.2f" % v for v in o)

    def render(job):
        o, col = job
        path = os.path.join(out, "%s_%s.png" % (name(o), col[1:3]))
        cmd = [sys.executable, os.path.join(PROJECT, "tools", "shot.py"), path, "--scene", a.scene,
               "--extra=--cam-shift=%g,%g,%g" % o, "--extra=--gap-color=" + col] + ["--extra=" + e for e in a.extra]
        subprocess.run(cmd, capture_output=True, text=True, cwd=PROJECT)
        return path

    jobs = [(o, c) for o in offs for c in ("#ff00ff", "#00ff00")]
    with ThreadPoolExecutor(a.jobs) as ex:
        list(ex.map(render, jobs))
    total = 0
    for o in offs:
        try:
            m_img = np.asarray(Image.open(os.path.join(out, name(o) + "_ff.png")).convert("RGB")).astype(int)
            g_img = np.asarray(Image.open(os.path.join(out, name(o) + "_00.png")).convert("RGB")).astype(int)
        except FileNotFoundError:
            print("%-28s RENDER FAILED" % name(o))
            total += 1
            continue
        d = np.abs(m_img - g_img).sum(2)
        holes = d > 6
        n = int(holes.sum())
        total += n
        if n:
            ys, xs = np.nonzero(holes)
            Image.fromarray(np.where(holes[..., None], [255, 0, 255], m_img // 2).astype(np.uint8)).save(
                os.path.join(out, name(o) + "_holes.png"))
            print("%-28s holes %6d px (strong %d)  u %d-%d  v %d-%d" % (
                name(o), n, int((d > 120).sum()), xs.min(), xs.max(), ys.min(), ys.max()))
        else:
            print("%-28s holes      0" % name(o))
    print("TOTAL %d hole px over %d offsets; images in %s" % (total, len(offs), out))
    return 1 if total else 0


if __name__ == "__main__":
    sys.exit(main())
