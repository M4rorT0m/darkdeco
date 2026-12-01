#!/usr/bin/env python3
"""Style views: a FIXED set of composed, gameplay-like open-world views, each run through the form
gate (openworld/tools/style_gate.py), printed as one table (view x metric, PASS/FAIL) and tiled into a
contact sheet with the painting in the first cell.

usage: python openworld/tools/style_views.py NN [--only dropin,spawn_east] [--skip-render]
                                             [--extra=--ow-seed=3 ...]
  NN   two-digit counter: frames screenshots/openworld/style_NN_<view>.png, sheet style_NN_sheet.png,
       table style_NN_table.txt

Every view uses the fly camera's default style lens (the game's shift lens, no pitch), no HUD, no
figures, no labels, no clouds. Renders only through tools/shot.py (hidden desktop). Never starts Godot
itself.

The views (camera eye 5.2 m above a walkable layer, like scene 1; layer heights at the default
tuning, layer gap 80: L1 0, L2 80, L3 144, L4 244, L5 316, L6 412, L7 480, L8 568). Poses are
--pose=x,y,z,yaw (world z = -d, yaw 0 = north, 90 = east). Grid: columns A..H x_min = -585 + 150 c,
lots 120 m, side canyons 30 m, main canyon d -45..45.
  dropin      scene 1's pose inside the hand-built place (lots D4 / E4), looking north up the D|E canyon
              (= the open world's default start since 2026-12-01, plan.gd START_*)
  spawn_east  L4, main canyon just west of the spawn bridge (C3-C4), looking east along the main canyon
  spawn_west  L4, main canyon at the C|D crossing, looking west across the spawn bridge
  side_mid    L5, side canyon B|C (x -300) in row 5, looking north along it across the main canyon
  low_side    L2, side canyon F|G (x 300) in row 2, looking south along it
  top_main    L8 (top), main canyon in column H, looking west along it
  mid_main_e  L6, main canyon in column A, looking east along it
Only `dropin` has hand-built content in frame.
"""
import argparse
import json
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(PROJECT, "screenshots", "openworld")
CONCEPT = os.path.join(PROJECT, "reference", "concept.jpg")
EYE = 5.2
L = [0.0, 80.0, 144.0, 244.0, 316.0, 412.0, 480.0, 568.0]

# name, (x, y, z, yaw), label
VIEWS = [
    ("dropin", (0.0, L[3] + EYE, 137.0, 0.0), "drop-in, scene 1 pose (L4, D|E canyon north)"),
    ("spawn_east", (-292.0, L[3] + EYE, -18.0, 90.0), "L4 main canyon west of spawn, east"),
    ("spawn_west", (-150.0, L[3] + EYE, 16.0, 270.0), "L4 main canyon at C|D, west over spawn bridge"),
    ("side_mid", (-304.0, L[4] + EYE, 255.0, 0.0), "L5 side canyon B|C, north"),
    ("low_side", (296.0, L[1] + EYE, -250.0, 180.0), "L2 side canyon F|G, south"),
    ("top_main", (560.0, L[7] + EYE, -16.0, 270.0), "L8 top, main canyon from H, west"),
    ("mid_main_e", (-560.0, L[5] + EYE, 14.0, 90.0), "L6 main canyon from A, east"),
]
BASE = ["--no-hud", "--no-figures", "--ow-labels=0", "--ow-clouds=0"]
SHOWN = ["near_black", "near_black_outer", "mid_grey", "p95", "layer_steps", "edges_per_row", "flat_tiles",
         "tilted_verticals", "vertical_fan", "light_floor", "outer_columns", "warm", "red_below_mid"]
SHORT = {"near_black": "nblk", "near_black_outer": "nbOut", "mid_grey": "midG", "p95": "p95", "layer_steps": "steps",
         "edges_per_row": "edges", "flat_tiles": "flat", "tilted_verticals": "tilt", "vertical_fan": "fan",
         "light_floor": "lfloor", "outer_columns": "outCol", "warm": "warm", "red_below_mid": "redLo"}


def shot(out, extra):
    cmd = [sys.executable, os.path.join(PROJECT, "tools", "shot.py"), out, "--scene", "openworld"]
    cmd += ["--extra=" + e for e in extra]
    p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    log = (p.stdout or "") + (p.stderr or "")
    for line in log.splitlines():
        if "ERROR" in line or "Parse Error" in line or "rebuild" in line:
            print("   ", line.strip()[:200])
    return os.path.exists(out)


def font(sz):
    for f in ("arial.ttf", "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(f, sz)
        except OSError:
            pass
    return ImageFont.load_default()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("nn")
    ap.add_argument("--only", default="")
    ap.add_argument("--skip-render", action="store_true")
    ap.add_argument("--extra", action="append", default=[])
    a = ap.parse_args()
    os.makedirs(OUT, exist_ok=True)
    only = [s for s in a.only.split(",") if s]
    frames = []
    for name, pose, label in VIEWS:
        if only and name not in only:
            continue
        out = os.path.join(OUT, "style_%s_%s.png" % (a.nn, name))
        if not a.skip_render:
            print("render", name)
            if os.path.exists(out):
                os.remove(out)
            shot(out, ["--pose=%g,%g,%g,%g" % pose] + BASE + a.extra)
        if os.path.exists(out):
            frames.append((name, out, label))
        else:
            print("  FAILED", name)
    if not frames:
        return 1
    p = subprocess.run([sys.executable, os.path.join(HERE, "style_gate.py"), "--json"] + [f[1] for f in frames],
                       capture_output=True, text=True, encoding="utf-8", errors="replace")
    data = json.loads(p.stdout)
    paint = data["painting"]
    lines = []
    hdr = "%-11s %-5s" % ("view", "gate") + "".join("%9s" % SHORT[k] for k in SHOWN)
    lines.append(hdr)
    lines.append("%-11s %-5s" % ("painting", "") + "".join("%9.2f" % paint[k] for k in SHOWN))
    results = {}
    for (name, _, _), res in zip(frames, data["images"]):
        ms = {m["key"]: m for m in res["metrics"]}
        results[name] = res
        row = "%-11s %-5s" % (name, res["result"])
        for k in SHOWN:
            m = ms[k]
            row += "%8.2f%s" % (m["value"], " " if m["pass"] else "*")
        lines.append(row)
    lines.append("(* = fails its limit; nblk, nbOut, outCol, lfloor are composition metrics)")
    txt = "\n".join(lines)
    print(txt)
    with open(os.path.join(OUT, "style_%s_table.txt" % a.nn), "w", encoding="utf-8") as fh:
        fh.write(txt + "\n")

    # contact sheet: painting first
    tw, th = 836, 470
    cells = [("painting", Image.open(CONCEPT).convert("RGB"), "")] + \
        [(n, Image.open(pth).convert("RGB"), results[n]["result"]) for n, pth, _ in frames]
    cols = 2
    rows = (len(cells) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * tw, rows * (th + 30)), (14, 18, 22))
    d = ImageDraw.Draw(sheet)
    f = font(18)
    labels = {n: lab for n, _, lab in frames}
    for i, (n, im, res) in enumerate(cells):
        x, y = (i % cols) * tw, (i // cols) * (th + 30)
        sheet.paste(im.resize((tw, th), Image.LANCZOS), (x, y + 30))
        d.text((x + 8, y + 6), "%s  %s  %s" % (n, labels.get(n, "reference/concept.jpg"), res),
               fill=(120, 220, 120) if res == "PASS" else ((240, 120, 100) if res else (220, 200, 160)), font=f)
    sp = os.path.join(OUT, "style_%s_sheet.png" % a.nn)
    sheet.save(sp)
    print("sheet:", sp)
    return 0


if __name__ == "__main__":
    sys.exit(main())
