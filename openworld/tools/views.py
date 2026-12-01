#!/usr/bin/env python3
"""Render the open world's standard views and tile them into one contact sheet.

usage:
  python openworld/tools/views.py [--layer-gap 80] [--depth 450] [--name run1] [--only overview,spawn_up]
                                  [--extra=--ow-seed=3 ...]

Every view goes through tools/shot.py (hidden desktop, Windows), so nothing appears on screen.
Frames land in screenshots/openworld/<name>_<view>.png, the sheet in <name>_sheet.png.
Layer heights follow openworld/plan.gd (LAYER_STEPS x layer gap; layer 0 at y 0, the ground
depth below it). Two check passes run as well:
  inside  back faces painted magenta (--inside-check): any magenta pixel is an open shell
  gap     straight down with a green background (--gap-color): any green pixel is a hole
Pose kinds: "cam" = main.gd's --cam=x,y,z,yaw,pitch,vfov (free perspective debug camera; yaw 0
looks north, positive pitch looks up); "pose" = the fly camera's --pose=x,y,z,yaw,pitch in its
default style lens (yaw degrees to the right of north, pitch degrees DOWN, turned into a lens shift).
"""
import argparse
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SHOT = os.path.join(ROOT, "tools", "shot.py")
EYE = 1.7
LAYER_STEPS = [1.0, 0.8, 1.25, 0.9, 1.2, 0.85, 1.1]   # = plan.gd
SPAWN_LAYER = 3
SPAWN_X = -225.0   # the spawn bridge C3-C4 (plan.gd SPAWN_X); no longer the start pose (plan.gd START_*)


def layer_y(i, gap):
    return sum(LAYER_STEPS[:i]) * gap


def views(gap, depth):
    top = layer_y(len(LAYER_STEPS), gap)
    spawn = layer_y(SPAWN_LAYER, gap)
    low = layer_y(0, gap)
    ground = -depth
    return [
        # name, kind, pose, extra args, label
        ("overview", "cam", (0, top + 120, 1300, 0, -22, 55), [], "overview from the south"),
        ("spawn_style", "pose", (SPAWN_X, spawn + EYE, 0, 90, 0), [], "old spawn bridge C3-C4, style lens (the start until 2026-12-01)"),
        ("top_canyon", "cam", (-700, top + EYE, 0, -90, 0, 70), [], "top layer L8, along the main canyon"),
        ("top_down", "cam", (0, top + EYE, 60, 0, -35, 70), [], "top layer, looking down"),
        ("spawn_down", "cam", (SPAWN_X, spawn + EYE, 0, -90, -30, 70), [], "spawn layer L4, looking down the canyon"),
        ("spawn_up", "cam", (SPAWN_X, spawn + EYE, 0, -90, 35, 70), [], "spawn layer L4, looking up"),
        ("low_down", "cam", (0, low + EYE, 0, -90, -45, 70), [], "lowest layer L1, looking down (endless down)"),
        ("low_up", "cam", (0, low + EYE, 0, -90, 50, 70), [], "lowest layer L1, looking up"),
        ("stair", "pose", (-220, spawn + 3.0, -180, 52, 0), [], "stair door close-up, style lens (default gap / seed)"),
        ("ground_up", "cam", (0, ground + EYE, 0, 0, 50, 70), [], "the ground, looking up"),
        ("inside", "cam", (0, top + 120, 1300, 0, -22, 55), ["--inside-check"], "inside check (magenta = open shell)"),
        ("gap", "cam", (0, top + 700, 0, 0, -89, 60), ["--gap-color=#00ff00"], "hole check (green = hole)"),
    ]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--layer-gap", type=float, default=80.0)
    ap.add_argument("--depth", type=float, default=450.0)
    ap.add_argument("--name", default="views")
    ap.add_argument("--only", default="")
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--size", default="1672x941")
    a = ap.parse_args()

    out_dir = os.path.join(ROOT, "screenshots", "openworld")
    os.makedirs(out_dir, exist_ok=True)
    only = [s for s in a.only.split(",") if s]
    done = []
    for name, kind, pose, extra, label in views(a.layer_gap, a.depth):
        if only and name not in only:
            continue
        out = os.path.join(out_dir, "%s_%s.png" % (a.name, name))
        cmd = [sys.executable, SHOT, out, "--scene", "openworld", "--size", a.size,
               "--extra=--%s=%s" % (kind, ",".join("%g" % v for v in pose)),
               "--extra=--ow-layer_gap=%g" % a.layer_gap, "--extra=--ow-depth=%g" % a.depth]
        cmd += ["--extra=" + e for e in extra + a.extra]
        p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
        bad = [l for l in p.stdout.splitlines() if "ERROR" in l or "Parse Error" in l]
        print("%-13s %s%s" % (name, "ok" if os.path.exists(out) else "FAILED", "  " + bad[0] if bad else ""))
        if os.path.exists(out):
            done.append((name, out, label))

    try:
        import numpy as np
        from PIL import Image, ImageDraw
    except ImportError:
        print("Pillow/NumPy missing: frames rendered, no sheet and no pixel counts")
        return

    for name, path, _ in done:
        rgb = np.asarray(Image.open(path).convert("RGB")).astype(int)
        r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        if name == "inside":
            n = int(((r > 200) & (g < 70) & (b > 200)).sum())
            print("inside check: %d magenta pixels %s" % (n, "(ok)" if n == 0 else "(OPEN SHELLS)"))
        if name == "gap":
            n = int(((g > 200) & (r < 70) & (b < 70)).sum())
            print("hole check:   %d green pixels %s" % (n, "(ok)" if n == 0 else "(HOLES)"))

    if not done:
        return
    tw, th, cols = 836, 470, 2
    rows = (len(done) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * tw, rows * (th + 26)), (14, 21, 27))
    draw = ImageDraw.Draw(sheet)
    for i, (name, path, label) in enumerate(done):
        x, y = (i % cols) * tw, (i // cols) * (th + 26)
        sheet.paste(Image.open(path).convert("RGB").resize((tw, th), Image.LANCZOS), (x, y + 26))
        draw.text((x + 8, y + 7), "%s: %s" % (name, label), fill=(198, 207, 207))
    out = os.path.join(out_dir, "%s_sheet.png" % a.name)
    sheet.save(out)
    print(out)


if __name__ == "__main__":
    main()
