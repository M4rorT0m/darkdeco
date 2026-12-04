#!/usr/bin/env python3
"""Render the casino tower's standard views and tile them into one contact sheet.

usage:
  python tower/tools/views.py [--only front_full,crown] [--name run1] [--inside-check]
                              [--post "caption" [--agent NAME]] [--extra=--ow-layer_gap=90 ...]
                              [--layer-gap 80] [--depth 450] [--size 1672x941]

Every view goes through tools/shot.py (hidden desktop, Windows), so nothing appears on screen.
Frames land in screenshots/tower_work/views/<name>_<view>.png, the sheet in <name>_sheet.png.
--inside-check renders every selected view with the back faces painted magenta
(main.gd game arg --inside-check, handled by tower/regions/env.gd): any magenta pixel is an
open shell or an inside-out face; the magenta count per view is printed.
--post posts the sheet to screenshots/tower/ through tower/tools/post.py (agent name --agent).

All views use the fly camera's style lens (--pose=x,y,z,yaw,pitch: yaw degrees to the right of
north, pitch degrees DOWN, turned into a lens shift; verticals stay vertical). A view is given
as a target point, a yaw and a distance; the camera is slid sideways so the target sits in the
middle of the frame (the style lens' principal point is left of centre, builder U0 = 530 px).
Heights follow tower/plan.gd and openworld/plan.gd (keep the constants below in step).
"""
import argparse
import math
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SHOT = os.path.join(ROOT, "tools", "shot.py")
POST = os.path.join(ROOT, "tower", "tools", "post.py")
EYE = 1.7
LAYER_STEPS = [1.0, 0.8, 1.25, 0.9, 1.2, 0.85, 1.1]   # = openworld/plan.gd
W, F, U0 = 1672.0, 1000.0, 530.0                     # = scripts/builder.gd
HALF_CASINO = 36.0                                  # = tower/plan.gd
HALF_SHAFT_A = 60.0
DOCK_D = 0.0                                        # dock centre along the east face (d)
TERRACE_BELOW = 40.0


def layer_y(i, gap):
    return sum(LAYER_STEPS[:i]) * gap


def pose_for(target, yaw, dist, pitch=0.0, centre=True):
    """Camera pose looking at target (x, y, d) from dist metres along yaw (deg right of north).
    The camera keeps the target's height; the pitch (deg down) becomes a lens shift."""
    tx, ty, td = target
    a = math.radians(yaw)
    fx, fz = math.sin(a), -math.cos(a)        # forward in world x, z
    rx, rz = math.cos(a), math.sin(a)         # right
    side = (W * 0.5 - U0) * dist / F if centre else 0.0
    x = tx - fx * dist - rx * side
    z = -td - fz * dist - rz * side
    return (x, ty, z, yaw, pitch)


def views(gap, depth):
    terrace = layer_y(6, gap)
    crown0 = layer_y(7, gap)
    portal0 = terrace - TERRACE_BELOW
    mid = 0.5 * (-150.0 + crown0 + 260.0)
    return [
        # name, pose, label
        ("front_full", pose_for((0, mid, 0), 0, 1150), "the whole tower from far south"),
        ("corner_full", pose_for((0, mid, 0), 45, 1150), "from the south-west, 45 deg"),
        ("east_full", pose_for((0, mid, 0), -90, 1150), "from the east"),
        ("north_full", pose_for((0, mid, 0), 180, 1150), "from the north"),
        ("casino_front", pose_for((0, terrace + 12, 0), 0, HALF_CASINO + 170), "front face, casino tier, ~170 m"),
        # the portal agent's hero pose (absolute, at the default layer gap)
        ("terrace_side", (-17.6, 483.2, 42.8, 72, -3), "close, west of the terrace, looking east along the face (ref left half)"),
        ("mid_front", pose_for((0, 250, 0), 0, 250), "the front face from ~250 m at y 250: upper shaft, niche, lit slots"),
        ("crown", pose_for((0, crown0 + 40, 0), -12, 640), "the crown (ref right half)"),
        # the dock agent's hero pose (absolute, at the default layer gap)
        ("dock_side", (82.0, 82.6, -10.0, 213, 10),
         "north of the service dock, east of the face, looking south along it (dock ref right half)"),
        ("down", (0.0, terrace + EYE, HALF_CASINO + 110.0, 0, 38), "terrace height near the shaft, lens down into the cloud"),
        ("up", (0.0, layer_y(1, gap) + EYE, HALF_SHAFT_A + 45.0, 0, -42), "from L2 looking up the shaft"),
        # the east grand entry (tower/regions/entry_east.gd), floor at L4; the open world's plaza
        # lies east of it across the D|E canyon (local x 90 .. 210)
        ("entry_east", pose_for((60, layer_y(3, gap) + 30, 0), -90, 420), "east face: the grand entry at L4 (entry_east)"),
        ("entry_plaza", pose_for((60, layer_y(3, gap) + EYE, 0), -90, 150, -17), "the entry from ~150 m east at L4, the plaza's place (entry_east)"),
        ("entry_close", (65.5, layer_y(3, gap) + EYE, 0.0, -90, -8), "eye height at the stub's open end, looking at the doors (entry_east)"),
        ("entry_below", (88.0, layer_y(3, gap) - 30, 100.0, -16, -24), "from below in the D|E canyon, looking up at the entry (entry_east)"),
    ]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--layer-gap", type=float, default=80.0)
    ap.add_argument("--depth", type=float, default=450.0)
    ap.add_argument("--name", default="views")
    ap.add_argument("--only", default="")
    ap.add_argument("--inside-check", action="store_true")
    ap.add_argument("--post", default="", help="caption: post the sheet to screenshots/tower/")
    ap.add_argument("--agent", default="views")
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--size", default="1672x941")
    a = ap.parse_args()

    out_dir = os.path.join(ROOT, "screenshots", "tower_work", "views")
    os.makedirs(out_dir, exist_ok=True)
    only = [s for s in a.only.split(",") if s]
    tag = a.name + ("_inside" if a.inside_check else "")
    done = []
    errors = 0
    for name, pose, label in views(a.layer_gap, a.depth):
        if only and name not in only:
            continue
        out = os.path.join(out_dir, "%s_%s.png" % (tag, name))
        cmd = [sys.executable, SHOT, out, "--scene", "tower", "--size", a.size,
               "--extra=--pose=%s" % ",".join("%.2f" % v for v in pose),
               "--extra=--ow-layer_gap=%g" % a.layer_gap, "--extra=--ow-depth=%g" % a.depth]
        if a.inside_check:
            cmd.append("--extra=--inside-check")
        cmd += ["--extra=" + e for e in a.extra]
        p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
        bad = [l for l in p.stdout.splitlines() if "ERROR" in l or "Parse Error" in l or "WARNING" in l]
        errors += len(bad)
        print("%-13s %s%s" % (name, "ok" if os.path.exists(out) else "FAILED", "  " + bad[0] if bad else ""))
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
            print("inside check %-13s %6d magenta pixels %s" % (name, n, "(ok)" if n == 0 else "(OPEN SHELL / BACK FACES)"))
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
