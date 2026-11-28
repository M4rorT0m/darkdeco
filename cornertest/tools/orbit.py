#!/usr/bin/env python3
"""Corner test: look at the city from all round, to prove it is built of closed solids.

Renders fixed inspection views (not on the rail) twice: plain, and with --inside-check, which
paints every back face magenta. From outside, a closed solid never shows a back face, so
magenta = a missing face (or the inspection camera stands inside a solid). Green is the bare
background: nothing is built there at all. Writes the contact sheets <out>/<name>.png and
<name>_check.png and prints the magenta and green pixel counts per view.

usage: python cornertest/tools/orbit.py [--name orbit] [--out screenshots/cornertest] [--views a,b]
                                         [--only region,region] [--view name=x,y,z,yaw,pitch ...]
--only builds just those regions (then green is simply the empty surroundings; magenta counts).
--view adds an inspection view of your own (repeatable); with --views, list its name there too.
"""
import argparse
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw

PROJECT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
# name: x, y, z, yaw to the right (deg), pitch down (deg)
VIEWS = {
    "start": (0.0, 5.2, 0.0, 0, 0),
    "bridge_east": (-6.0, 2.0, -60.0, 90, 0),        # on the left bridge, looking at the east bank
    "bridge_west": (6.0, 2.0, -60.0, 270, 0),        # on the left bridge, looking at the left building
    "plaza_south": (17.5, 2.0, -72.0, 180, 0),       # on the plaza, looking back down the walkway
    "plaza_west": (16.0, 2.0, -70.0, 270, 0),        # on the plaza, looking across the canyon
    "walkway_north": (18.5, 2.0, -22.0, 0, 0),       # on the walkway near the shop, looking north
    "canyon_south": (0.0, 9.0, -90.0, 180, 0),       # over the canyon in front of the viaduct, looking south
    "canyon_up": (0.0, -30.0, -40.0, 0, -35),        # deep in the canyon, looking up north
    "landing_west": (33.0, 7.6, -83.0, 270, 0),      # on the landing, looking back west
    "street_west": (66.0, 7.6, -83.0, 270, 0),       # down the street, looking back at the corner
    "street_north": (50.0, 7.6, -80.0, 0, 0),        # on the street, looking north
    "street_south": (50.0, 7.6, -86.0, 180, 0),      # on the street, looking at the back of the right building
    "high_ne": (-30.0, 70.0, 30.0, 35, 22),          # high above the south-west, looking down north-east
    "high_sw": (70.0, 80.0, -170.0, 215, 22),        # high above the north-east, looking down south-west
}


def shot(path, pose, extra):
    cmd = [sys.executable, os.path.join(PROJECT, "tools", "shot.py"), path, "--scene", "cornertest",
           "--extra=--pose=%s" % ",".join(str(v) for v in pose), "--extra=--gap-color=#00ff00"] + extra
    subprocess.run(cmd, capture_output=True, text=True)
    return Image.open(path).convert("RGB") if os.path.exists(path) else None


def sheet(frames, dst):
    tw, cols = 836, 3
    th = int(tw * 941 / 1672)
    rows = (len(frames) + cols - 1) // cols
    im = Image.new("RGB", (cols * tw, rows * th), (10, 12, 14))
    dr = ImageDraw.Draw(im)
    for i, (name, f) in enumerate(frames):
        x, y = (i % cols) * tw, (i // cols) * th
        if f is not None:
            im.paste(f.resize((tw, th), Image.LANCZOS), (x, y))
        dr.rectangle([x + 6, y + 6, x + 150, y + 26], fill=(0, 0, 0))
        dr.text((x + 10, y + 9), name, fill=(240, 230, 200))
    im.save(dst)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--name", default="orbit")
    ap.add_argument("--out", default="screenshots/cornertest")
    ap.add_argument("--views", default="")
    ap.add_argument("--only", default="")
    ap.add_argument("--view", action="append", default=[])
    a = ap.parse_args()
    for v in a.view:
        name, pose = v.split("=", 1)
        VIEWS[name] = tuple(float(x) for x in pose.split(","))
    common = ["--only", a.only, "--no-actors"] if a.only else []
    out = os.path.join(PROJECT, a.out)
    os.makedirs(out, exist_ok=True)
    names = [v for v in a.views.split(",") if v] or list(VIEWS)
    plain, check = [], []
    total = 0
    for n in names:
        p = shot(os.path.join(out, "_%s_%s.png" % (a.name, n)), VIEWS[n], common)
        c = shot(os.path.join(out, "_%s_%s_c.png" % (a.name, n)), VIEWS[n], ["--extra=--inside-check", "--no-actors"] + (["--only", a.only] if a.only else []))
        plain.append((n, p))
        check.append((n, c))
        if c is None:
            print("%-14s RENDER FAILED" % n)
            continue
        arr = np.asarray(c).astype(int)
        mag = int(((arr[..., 0] > 235) & (arr[..., 1] < 40) & (arr[..., 2] > 235)).sum())
        grn = int(((arr[..., 0] < 40) & (arr[..., 1] > 235) & (arr[..., 2] < 40)).sum())
        total += mag + grn
        print("%-14s inside faces %7d px   bare background %7d px" % (n, mag, grn))
    sheet(plain, os.path.join(out, a.name + ".png"))
    sheet(check, os.path.join(out, a.name + "_check.png"))
    for f in os.listdir(out):
        if f.startswith("_%s_" % a.name):
            os.remove(os.path.join(out, f))
    print(os.path.join(out, a.name + ".png"))
    print("TOTAL %d" % total)


if __name__ == "__main__":
    main()
