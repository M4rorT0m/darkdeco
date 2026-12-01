#!/usr/bin/env python3
"""Render THE COURIER's (scene "press") standard views and tile them into one contact sheet.

usage:
  python press/tools/views.py [--only front_full,top] [--name run1] [--inside-check]
                              [--post "caption" [--agent NAME]] [--extra=--ow-layer_gap=90 ...]
                              [--layer-gap 80] [--depth 450] [--size 1672x941]

The press counterpart of tower/tools/views.py (pose math imported from it, unchanged).
Every view goes through tools/shot.py (hidden desktop, Windows), so nothing appears on screen.
Frames land in screenshots/press_work/views/<name>_<view>.png, the sheet in <name>_sheet.png.
--inside-check renders every selected view with the back faces painted magenta (game arg
--inside-check, handled by tower/regions/env.gd, which press/regions/env.gd extends): any magenta
pixel is an open shell or an inside-out face; the magenta count per view is printed.
--post posts the sheet to screenshots/press/ through press/tools/post.py (agent name --agent).
Heights follow press/plan.gd and openworld/plan.gd (keep the constants below in step).
"""
import argparse
import importlib.util
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SHOT = os.path.join(ROOT, "tools", "shot.py")
POST = os.path.join(ROOT, "press", "tools", "post.py")

_spec = importlib.util.spec_from_file_location("tower_views", os.path.join(ROOT, "tower", "tools", "views.py"))
_tv = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_tv)
pose_for = _tv.pose_for
EYE = _tv.EYE
LAYER_STEPS = _tv.LAYER_STEPS

HALF_HALL = 58.0            # = press/plan.gd
HALF_BODY_A = 48.0
HALF_BODY_B = 42.0
DOORSTEP_OUT = 8.0
MARQUEE_Y = 7.0
DOCK_OUT = 10.0
TOP_SPAN = 70.0 + 52.0 + 26.0 + 110.0   # TOP_BLOCK_H + DRUM_H + CAP_H + MAST_H


def layer_y(i, gap):
    return sum(LAYER_STEPS[:i]) * gap


def views(gap, depth):
    ground = -depth
    entry = layer_y(3, gap)
    ticker = layer_y(4, gap)
    news = layer_y(5, gap)
    top0 = layer_y(6, gap)
    mast = top0 + TOP_SPAN
    mid = 0.5 * (ground + mast)
    far = (mast - ground) * 1.12
    tp = pose_for((0, top0 + 75, 0), 38, 430)
    tp = (tp[0], top0 + 30, tp[2], tp[3], -9)
    return [
        # name, pose (x, y, z, yaw deg right of north, pitch deg down), label
        ("front_full", pose_for((0, mid, 0), 0, far), "the whole building from far south"),
        ("corner_full", pose_for((0, mid, 0), 45, far), "from the south-west, 45 deg"),
        ("east_full", pose_for((0, mid, 0), -90, far), "from the east"),
        ("north_full", pose_for((0, mid, 0), 180, far), "from the north"),
        ("entry_front", pose_for((0, entry + 12, 0), 0, HALF_BODY_A + 150), "front, the entrance at L4, ~150 m"),
        ("entry_side", (-62.0, entry + EYE, HALF_BODY_A + DOORSTEP_OUT + 6.0, 74, -4),
         "close, west of the doorstep, looking east along the face under the marquee"),
        ("mid_front", pose_for((0, 0.5 * (ticker + news) + 12, 0), 0, HALF_BODY_B + 250), "ticker band and upper body, ~250 m"),
        ("top", tp, "roof sign, clock drum and mast from the south-west, slightly below"),
        ("hall_front", pose_for((0, 42, 0), 0, HALF_HALL + 150), "the printing hall windows, ~150 m"),
        ("dock_side", (HALF_HALL + DOCK_OUT + 34.0, 14.0, -62.0, 215, 6), "the loading dock on the east face, from the north-east"),
        ("down", (0.0, news + EYE, HALF_BODY_B + 110.0, 0, 38), "L6 height, lens down"),
        ("up", (0.0, layer_y(1, gap) + EYE, HALF_HALL + 45.0, 0, -42), "from L2 looking up the front"),
        # closure checks round the entrance (found by the front agent's inside check)
        ("under_step", (0.0, 225.0, 75.0, 0, -35), "under the doorstep, looking up"),
        ("pylon_top", (30.0, 247.0, 70.0, -60, -10), "east of the entrance, looking west along the front"),
    ]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--layer-gap", type=float, default=80.0)
    ap.add_argument("--depth", type=float, default=450.0)
    ap.add_argument("--name", default="views")
    ap.add_argument("--only", default="")
    ap.add_argument("--inside-check", action="store_true")
    ap.add_argument("--post", default="", help="caption: post the sheet to screenshots/press/")
    ap.add_argument("--agent", default="views")
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--size", default="1672x941")
    a = ap.parse_args()

    out_dir = os.path.join(ROOT, "screenshots", "press_work", "views")
    os.makedirs(out_dir, exist_ok=True)
    only = [s for s in a.only.split(",") if s]
    tag = a.name + ("_inside" if a.inside_check else "")
    done = []
    errors = 0
    for name, pose, label in views(a.layer_gap, a.depth):
        if only and name not in only:
            continue
        out = os.path.join(out_dir, "%s_%s.png" % (tag, name))
        if os.path.exists(out):
            os.remove(out)
        cmd = [sys.executable, SHOT, out, "--scene", "press", "--size", a.size,
               "--extra=--pose=%s" % ",".join("%.2f" % v for v in pose),
               "--extra=--ow-layer_gap=%g" % a.layer_gap, "--extra=--ow-depth=%g" % a.depth]
        if a.inside_check:
            cmd.append("--extra=--inside-check")
        cmd += ["--extra=" + e for e in a.extra]
        p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
        bad = [l for l in p.stdout.splitlines() if "ERROR" in l or "Parse Error" in l or "WARNING" in l]
        errors += len(bad)
        print("%-12s %s%s" % (name, "ok" if os.path.exists(out) else "FAILED", "  " + bad[0] if bad else ""))
        if os.path.exists(out):
            done.append((name, out, label))

    try:
        import numpy as np
        from PIL import Image, ImageDraw
    except ImportError:
        print("Pillow/NumPy missing: frames rendered, no sheet and no pixel counts")
        return

    if a.inside_check:
        total = 0
        for name, path, _ in done:
            rgb = np.asarray(Image.open(path).convert("RGB")).astype(int)
            r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
            n = int(((r > 200) & (g < 70) & (b > 200)).sum())
            total += n
            print("inside check %-12s %6d magenta pixels %s" % (name, n, "(ok)" if n == 0 else "(OPEN SHELL / BACK FACES)"))
        print("inside check total: %d magenta pixels" % total)
    print("log errors/warnings: %d" % errors)

    if not done:
        return
    tw, th, cols = 836, 470, 3
    rows = (len(done) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * tw, rows * (th + 26)), (14, 21, 27))
    draw = ImageDraw.Draw(sheet)
    for i, (name, path, label) in enumerate(done):
        x, y = (i % cols) * tw, (i // cols) * (th + 26)
        sheet.paste(Image.open(path).convert("RGB").resize((tw, th), Image.LANCZOS), (x, y + 26))
        draw.text((x + 8, y + 7), "%s: %s" % (name, label), fill=(198, 207, 207))
    out = os.path.join(out_dir, "%s_sheet.png" % tag)
    sheet.save(out)
    print(out)
    if a.post:
        subprocess.run([sys.executable, POST, out, a.agent, a.post])


if __name__ == "__main__":
    main()
