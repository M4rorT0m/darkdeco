#!/usr/bin/env python3
"""Share of warm lit pixels on the building, scene "press" against the casino tower (scene "tower").

usage:
  python press/tools/lit_share.py [--views mid_front,front_full] [--scenes press,tower] [--tag now]

For each scene and view (poses from press/tools/views.py and tower/tools/views.py) it renders the
frame twice through tools/shot.py (hidden desktop): the whole scene, and only its env region
(--only=env). The building mask is every pixel that differs from the env-only frame; a pixel is
"warm lit" when it is bright and amber (R > 150, G > 95, R - B > 60; the red sky fails G).
Prints lit / building pixels per scene and view. Frames: screenshots/press_work/lit_share/.
"""
import argparse
import importlib.util
import os
import subprocess
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SHOT = os.path.join(ROOT, "tools", "shot.py")


def _views(scene):
    path = os.path.join(ROOT, scene, "tools", "views.py")
    spec = importlib.util.spec_from_file_location(scene + "_views", path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return {n: p for n, p, _ in m.views(80.0, 450.0)}


def render(scene, pose, out, extra=()):
    cmd = [sys.executable, SHOT, out, "--scene", scene,
           "--extra=--pose=%s" % ",".join("%.2f" % v for v in pose)] + ["--extra=" + e for e in extra]
    subprocess.run(cmd, capture_output=True, text=True)
    return np.asarray(Image.open(out).convert("RGB")).astype(int)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--views", default="mid_front,front_full")
    ap.add_argument("--scenes", default="press,tower")
    ap.add_argument("--tag", default="now")
    a = ap.parse_args()
    out_dir = os.path.join(ROOT, "screenshots", "press_work", "lit_share")
    os.makedirs(out_dir, exist_ok=True)
    for scene in a.scenes.split(","):
        vs = _views(scene)
        for v in a.views.split(","):
            full = render(scene, vs[v], os.path.join(out_dir, "%s_%s_%s.png" % (a.tag, scene, v)))
            env = render(scene, vs[v], os.path.join(out_dir, "%s_%s_%s_env.png" % (a.tag, scene, v)), ["--only=env"])
            bld = np.abs(full - env).sum(axis=2) > 12
            r, g, b = full[..., 0], full[..., 1], full[..., 2]
            lit = bld & (r > 150) & (g > 95) & (r - b > 60)
            nb, nl = int(bld.sum()), int(lit.sum())
            print("%-6s %-11s building %8d px   warm lit %7d px   share %.2f%%" % (scene, v, nb, nl, 100.0 * nl / max(nb, 1)))


if __name__ == "__main__":
    main()
