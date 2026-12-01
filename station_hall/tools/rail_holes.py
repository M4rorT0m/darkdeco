#!/usr/bin/env python3
"""Hole test along the casino's camera (station_hall/camera_rail.gd): the rail AND the table stage.

tools/holes.py only tests the drift box around the entry pose. This one follows the camera:
  * the rail: STEPS points of the walker's progress (game arg --rail=S),
  * the table stage: the glide from the rail's end into the close table view, at a quarter,
    half, three quarters and all of the way (--stage-blend=B with --rail=1),
each at the rest position and at the four corners of the mouse parallax (--par=mx,my), each
rendered twice: with a magenta and with a green background (--gap-color). Any pixel that
differs between the two shows the bare background, fully or partly, so it is a hole.
Exit code 1 if one is found.

--backstop  renders everything WITHOUT the backstop region (the dark shell around the hall).
            What then shows the gap color is what the backstop alone is covering in the normal
            game: places where real walls, floor or ceiling are still missing. Every such
            area is listed with its pixel box, so it can be handed to the region's owner.

usage (from the repo root):
  python station_hall/tools/rail_holes.py [--backstop] [--rest-only] [--no-table] [--steps 9] [--out DIR] [--jobs 4] [--extra=--foo ...]
"""
import argparse
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PARS = [(0, 0), (-1, -1), (1, -1), (-1, 1), (1, 1)]
STAGE_BLENDS = [0.25, 0.5, 0.75, 1.0]
CELL = 8        # px: areas are found on a grid of this size


def areas(mask):
    """Connected areas of a boolean pixel mask (on a CELL px grid): [(px count, u0, v0, u1, v1)], biggest first."""
    h, w = mask.shape
    gh, gw = (h + CELL - 1) // CELL, (w + CELL - 1) // CELL
    pad = np.zeros((gh * CELL, gw * CELL), bool)
    pad[:h, :w] = mask
    grid = pad.reshape(gh, CELL, gw, CELL).any(axis=(1, 3))
    seen = np.zeros_like(grid)
    out = []
    for gy, gx in zip(*np.nonzero(grid)):
        if seen[gy, gx]:
            continue
        stack = [(gy, gx)]
        seen[gy, gx] = True
        cells = []
        while stack:
            y, x = stack.pop()
            cells.append((y, x))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    yy, xx = y + dy, x + dx
                    if 0 <= yy < gh and 0 <= xx < gw and grid[yy, xx] and not seen[yy, xx]:
                        seen[yy, xx] = True
                        stack.append((yy, xx))
        ys = [c[0] for c in cells]
        xs = [c[1] for c in cells]
        y0, y1, x0, x1 = min(ys) * CELL, (max(ys) + 1) * CELL, min(xs) * CELL, (max(xs) + 1) * CELL
        sub = mask[y0:min(y1, h), x0:min(x1, w)]
        sy, sx = np.nonzero(sub)
        out.append((int(sub.sum()), x0 + int(sx.min()), y0 + int(sy.min()), x0 + int(sx.max()), y0 + int(sy.max())))
    return sorted(out, reverse=True)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--steps", type=int, default=9)
    ap.add_argument("--backstop", action="store_true", help="hide the shell region: list what only it covers")
    ap.add_argument("--no-table", action="store_true", help="skip the table stage")
    ap.add_argument("--rest-only", action="store_true", help="only the rest position, no parallax corners")
    ap.add_argument("--out", default="")
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--extra", action="append", default=[])
    a = ap.parse_args()
    out = a.out or os.path.join(tempfile.gettempdir(), "darkdeco_holes", "station_hall_rail_backstop" if a.backstop else "station_hall_rail")
    os.makedirs(out, exist_ok=True)
    n = max(a.steps, 2)
    pars = PARS[:1] if a.rest_only else PARS
    # (name, game args)
    poses = []
    for i in range(n):
        s = i / (n - 1)
        for par in pars:
            poses.append(("s%03d_p%+d%+d" % (round(s * 100), par[0], par[1]), ["--rail=%g" % s, "--par=%d,%d" % par]))
    if not a.no_table:
        for b in STAGE_BLENDS:
            for par in pars:
                poses.append(("table%03d_p%+d%+d" % (round(b * 100), par[0], par[1]), ["--rail=1", "--stage-blend=%g" % b, "--par=%d,%d" % par]))

    def render(job):
        (name, args), col = job
        path = os.path.join(out, "%s_%s.png" % (name, col[1:3]))
        cmd = [sys.executable, os.path.join(ROOT, "tools", "shot.py"), path, "--scene", "station_hall", "--timeout", "60"]
        if a.backstop:
            cmd += ["--hide", "shell"]
        cmd += ["--extra=" + e for e in args + ["--gap-color=" + col] + a.extra]
        subprocess.run(cmd, capture_output=True, text=True, cwd=ROOT)
        return path

    with ThreadPoolExecutor(a.jobs) as ex:
        list(ex.map(render, [(p, c) for p in poses for c in ("#ff00ff", "#00ff00")]))
    what = "bare backstop" if a.backstop else "holes"
    total = 0
    for name, _args in poses:
        try:
            m_img = np.asarray(Image.open(os.path.join(out, name + "_ff.png")).convert("RGB")).astype(int)
            g_img = np.asarray(Image.open(os.path.join(out, name + "_00.png")).convert("RGB")).astype(int)
        except FileNotFoundError:
            print("%-18s RENDER FAILED" % name)
            total += 1
            continue
        d = np.abs(m_img - g_img).sum(2)
        holes = d > 6
        k = int(holes.sum())
        total += k
        if k:
            Image.fromarray(np.where(holes[..., None], [255, 0, 255], m_img // 2).astype(np.uint8)).save(
                os.path.join(out, name + "_holes.png"))
            print("%-18s %s %7d px (strong %d)" % (name, what, k, int((d > 120).sum())))
            for cnt, u0, v0, u1, v1 in areas(holes)[:8]:
                if cnt >= 12:
                    print("%-18s     %7d px  u %4d..%4d  v %3d..%3d" % ("", cnt, u0, u1, v0, v1))
        else:
            print("%-18s %s       0" % (name, what))
    print("TOTAL %d px of %s over %d poses (%d rail steps and %d table-stage steps, x %d parallax positions); images in %s" % (
        total, what, len(poses), n, 0 if a.no_table else len(STAGE_BLENDS), len(pars), out))
    return 1 if total else 0


if __name__ == "__main__":
    sys.exit(main())
