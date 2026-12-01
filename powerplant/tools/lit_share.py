#!/usr/bin/env python3
"""Share of warm lit pixels on the power plant, per view (the method of press/tools/lit_share.py).

usage:
  python powerplant/tools/lit_share.py [--views front_full,corner_full,...] [--tag now] [--max 0.3]

Each view is rendered twice: the whole scene and only its env region (--only=env). The structure
mask is every pixel that differs from the env-only frame; a pixel is "warm lit" when it is bright
and amber (R > 150, G > 95, R - B > 60; the red sky fails G). Default views: the far views
(views.FAR_VIEWS). Prints the share per view and flags any above --max (per cent).
Frames: screenshots/powerplant_work/lit_share/. Windows: tools/shot.py (hidden desktop).
"""
import argparse
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import views as V  # noqa: E402


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--views", default=",".join(V.FAR_VIEWS))
    ap.add_argument("--tag", default="now")
    ap.add_argument("--max", type=float, default=0.3)
    a = ap.parse_args()
    out_dir = os.path.join(V.ROOT, "screenshots", V.SCENE + "_work", "lit_share")
    os.makedirs(out_dir, exist_ok=True)
    table = {v[0]: v for v in V.views(80.0, 450.0)}
    worst = 0.0
    for name in [s for s in a.views.split(",") if s]:
        if name not in table:
            print("%-12s (no such view)" % name)
            continue
        v = table[name]
        extra = list(v[3]) if len(v) > 3 else []
        full_p, bad1 = V.render(os.path.join(out_dir, "%s_%s.png" % (a.tag, name)), v[1], extra)
        env_p, bad2 = V.render(os.path.join(out_dir, "%s_%s_env.png" % (a.tag, name)), v[1], extra + ["--only=env"])
        if not full_p or not env_p:
            print("%-12s render FAILED" % name)
            continue
        full = np.asarray(Image.open(full_p).convert("RGB")).astype(int)
        env = np.asarray(Image.open(env_p).convert("RGB")).astype(int)
        st = np.abs(full - env).sum(axis=2) > 12
        r, g, b = full[..., 0], full[..., 1], full[..., 2]
        lit = st & (r > 150) & (g > 95) & (r - b > 60)
        ns, nl = int(st.sum()), int(lit.sum())
        share = 100.0 * nl / max(ns, 1)
        worst = max(worst, share)
        print("%-12s structure %8d px   warm lit %6d px   share %.3f%%  %s%s" % (
            name, ns, nl, share, "ok" if share <= a.max else "TOO HIGH", "  (log: %d lines)" % len(bad1 + bad2) if bad1 or bad2 else ""))
    print("worst share: %.3f%% (limit %.2f%%)" % (worst, a.max))


if __name__ == "__main__":
    main()
