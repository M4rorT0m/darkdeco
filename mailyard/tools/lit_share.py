#!/usr/bin/env python3
"""Share of warm lit pixels on the Mail Yard: this scene against the casino tower (scene "tower").

usage:
  python mailyard/tools/lit_share.py [--views 01_overview_se,02_air_approach]
                                     [--against-views front_full,mid_front] [--tag now]

The few-windows check (docs/BUILDING_GUIDE.md): a new building should not be clearly more lit than
the casino tower. Adapted from blank/tools/lit_share.py (same measure): each view is rendered twice,
the whole scene and only its env region (--only=env); the building mask is every pixel that differs
from the env-only frame; a pixel is "warm lit" when it is bright and amber (R > 150, G > 95,
R - B > 60; the red sky fails G). This scene's poses (and their extra args, e.g. --free) come from
mailyard/tools/views.py views(): by default the overview (01) and the air approach (02). The tower's
poses come from tower/tools/views.py (default front_full and mid_front). Frames:
screenshots/mailyard_work/lit_share/. Renders through tools/shot.py (hidden desktop) on Windows.
"""
import argparse
import importlib.util
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import views as V  # noqa: E402

AGAINST = "tower"


def _tower_poses():
    path = os.path.join(V.ROOT, AGAINST, "tools", "views.py")
    spec = importlib.util.spec_from_file_location(AGAINST + "_views", path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return {n: (p, []) for n, p, _ in m.views(80.0, 450.0)}


def _render(out, pose, extra, scene):
    """views.render() renders this scene; for the tower, swap the scene name for one call."""
    keep = V.SCENE
    V.SCENE = scene
    try:
        return V.render(out, pose, extra)
    finally:
        V.SCENE = keep


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--views", default="01_overview_se,02_air_approach")
    ap.add_argument("--against-views", default="front_full,mid_front")
    ap.add_argument("--tag", default="now")
    a = ap.parse_args()
    out_dir = os.path.join(V.ROOT, "screenshots", V.SCENE + "_work", "lit_share")
    os.makedirs(out_dir, exist_ok=True)
    mine = {n: (p, x) for n, p, _, x in V.views(80.0, 450.0)}
    jobs = [(V.SCENE, mine, a.views), (AGAINST, _tower_poses(), a.against_views)]
    for scene, poses, names in jobs:
        for v in [s for s in names.split(",") if s]:
            if v not in poses:
                print("%-8s %-16s (no such view)" % (scene, v))
                continue
            pose, extra = poses[v]
            full_p, _ = _render(os.path.join(out_dir, "%s_%s_%s.png" % (a.tag, scene, v)), pose, extra, scene)
            env_p, _ = _render(os.path.join(out_dir, "%s_%s_%s_env.png" % (a.tag, scene, v)), pose, extra + ["--only=env"], scene)
            if not full_p or not env_p:
                print("%-8s %-16s render FAILED" % (scene, v))
                continue
            full = np.asarray(Image.open(full_p).convert("RGB")).astype(int)
            env = np.asarray(Image.open(env_p).convert("RGB")).astype(int)
            bld = np.abs(full - env).sum(axis=2) > 12
            r, g, b = full[..., 0], full[..., 1], full[..., 2]
            lit = bld & (r > 150) & (g > 95) & (r - b > 60)
            nb, nl = int(bld.sum()), int(lit.sum())
            print("%-8s %-16s building %8d px   warm lit %7d px   share %.2f%%" % (scene, v, nb, nl, 100.0 * nl / max(nb, 1)))


if __name__ == "__main__":
    main()
