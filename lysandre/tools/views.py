#!/usr/bin/env python3
"""Render a building scene's standard views and tile them into one contact sheet.

usage:
  python lysandre/tools/views.py [--only front_full,top] [--name run1] [--inside-check]
                              [--post "caption" [--agent NAME]] [--extra=--ow-layer_gap=90 ...]
                              [--layer-gap 80] [--depth 450] [--size 1672x941]

On Windows each view goes through tools/shot.py (hidden desktop).
On macOS use GODOT to point to a 4.7.2 executable.
Frames land in screenshots/<scene>_work/views/<name>_<view>.png, the sheet in <name>_sheet.png.
--inside-check renders every selected view with the back faces painted magenta (game arg
--inside-check, handled by tower/regions/env.gd): any magenta pixel is an open shell or an
inside-out face; the magenta count per view is printed.
--post posts the sheet to screenshots/<scene>/ through post.py next to this file.
"""
import argparse
import math
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SCENE = os.path.basename(os.path.dirname(HERE))   # "lysandre"; change if the scene name differs
SHOT = os.path.join(ROOT, "tools", "shot.py")
POST = os.path.join(HERE, "post.py")

EYE = 1.7
LAYER_STEPS = [1.0, 0.8, 1.25, 0.9, 1.2, 0.85, 1.1]   # = openworld/plan.gd
W, F, U0 = 1672.0, 1000.0, 530.0                     # = scripts/builder.gd

# = <scene>/plan.gd (only used to aim the cameras)
HALF_FOOT = 56.0
HALF_A = 32.0
BODY_LAYER = 1
TOP_LAYER = 7
TOP_SPAN = 114.0


def layer_y(i, gap):
    return sum(LAYER_STEPS[:i]) * gap


def pose_for(target, yaw, dist, pitch=0.0, centre=True):
    """Camera pose looking at target (x, y, d) from dist metres along yaw (deg right of north).
    The camera keeps the target's height; the pitch (deg down) becomes a lens shift. The camera
    slides sideways so the target sits mid-frame (the style lens' principal point is at U0)."""
    tx, ty, td = target
    a = math.radians(yaw)
    fx, fz = math.sin(a), -math.cos(a)
    rx, rz = math.cos(a), math.sin(a)
    side = (W * 0.5 - U0) * dist / F if centre else 0.0
    x = tx - fx * dist - rx * side
    z = -td - fz * dist - rz * side
    return (x, ty, z, yaw, pitch)


def views(gap, depth):
    ground = -depth
    body0 = layer_y(BODY_LAYER, gap)
    top0 = layer_y(TOP_LAYER, gap)
    mast = top0 + TOP_SPAN
    mid = 0.5 * (ground + mast)
    far = (mast - ground) * 1.25
    entry, garden = layer_y(3, gap), layer_y(5, gap)
    tp = (25, top0 + 16, 242, -23, -2)
    return [
        # name, pose (x, y, z, yaw deg right of north, pitch deg down), label
        ("front_full", pose_for((0, mid, 0), 0, far), "the whole building from far south"),
        ("corner_full", pose_for((0, mid, 0), 45, far), "from the south-west, 45 deg"),
        ("east_full", pose_for((0, mid, 0), -90, far), "from the east"),
        ("north_full", pose_for((0, mid, 0), 180, far), "from the north"),
        ("mid_front", pose_for((0, layer_y(4, gap), 0), 0, HALF_A + 250), "the body's front from ~250 m at L5"),
        ("top", tp, "lanterns and dining room"),
        ("foot", pose_for((0, body0 + 10, 0), 30, HALF_FOOT + 220), "lower storeys at L2"),
        ("down", (0.0, layer_y(5, gap) + EYE, HALF_A + 110.0, 0, 38), "L6 height, lens down the front"),
        ("upper", (0, garden, 580, -17, -7), "residences and supper club"),
        ("salon", (-11, top0 - 9, 130, -12, -1), "the chandelier"),
        ("garden", (-2, garden+4.3, 29, -13, -3), "the mirror court at L6"),
        ("gate", (9, entry+8, 119, -23, -12), "residents' entrance at L4"),
        ("doors", (-5, entry+1.7, 54, -3, -6), "under the canopy"),
        ("valet", (-8, body0+4, 76, 0, -6), "service landing at L2"),
        ("up", (0.0, layer_y(1, gap) + EYE, HALF_FOOT + 45.0, 0, -42), "from L2 looking up the front"),
        ("plant", (-133, entry-98, 346, 7, 0), "air plant from below the arrival cornice"),
        ("vanes", (3, entry-48, 101, 15, -6), "ducts and swept vanes on the east pier"),
        ("hoses", (-27, body0-25, 108, -26, 1), "flexible returns on the west pier"),
        ("cornice", (-28, entry-22, 111, 7, 0), "folded outlet beneath the entrance"),
        ("plenum", (16, body0 * 0.41, 126, -29, -6), "central fan below the valet landing"),
        ("rear", pose_for((0, entry-62, 52), 148, 153), "north and west service ducts"),
        ("return", (-132, ground * 0.5, 103, 47, 0), "return elbows below L1"),
        ("base", (110, ground+73, -207, -166, 2), "foundation from the north-east"),
        ("side", (208, body0+36, 45, -90, 0), "intakes on the east face"),
        ("shaft", (-99, ground * 0.37, 594, -7, 0), "lower service shafts"),
    ]


def render(out, pose, extra=(), size="1672x941", gap=80.0, depth=450.0, scene=SCENE):
    """One frame of a scene (default SCENE) at pose. Returns (path or None, list of error / warning lines)."""
    if os.path.exists(out):
        os.remove(out)
    game = ["--pose=%s" % ",".join("%.2f" % v for v in pose),
            "--ow-layer_gap=%g" % gap, "--ow-depth=%g" % depth] + list(extra)
    if sys.platform == "win32":
        cmd = [sys.executable, SHOT, out, "--scene", scene, "--size", size] + ["--extra=" + g for g in game]
        p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
        log = p.stdout or ""
    else:
        # macOS / Linux: Godot directly, same game args as tools/shot.py passes
        godot = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
        cmd = [godot, "--path", ROOT, "--resolution", size, "--position", "-2500,-2500", "--",
               "--shot=" + os.path.abspath(out), "--shot-time=0", "--shot-frames=8", "--size=" + size,
               "--scene=" + scene] + game
        try:
            p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=180)
            log = (p.stdout or "") + "\n" + (p.stderr or "")
        except subprocess.TimeoutExpired:
            log = "ERROR: Godot timed out"
    bad = [l for l in log.splitlines() if "ERROR" in l or "Parse Error" in l or "WARNING" in l]
    return (out if os.path.exists(out) else None), bad


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--layer-gap", type=float, default=80.0)
    ap.add_argument("--depth", type=float, default=450.0)
    ap.add_argument("--name", default="views")
    ap.add_argument("--only", default="")
    ap.add_argument("--inside-check", action="store_true")
    ap.add_argument("--post", default="", help="caption: post the sheet to screenshots/<scene>/")
    ap.add_argument("--agent", default="views")
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--size", default="1672x941")
    a = ap.parse_args()

    out_dir = os.path.join(ROOT, "screenshots", SCENE + "_work", "views")
    os.makedirs(out_dir, exist_ok=True)
    only = [s for s in a.only.split(",") if s]
    tag = a.name + ("_inside" if a.inside_check else "")
    expected = len(only) if only else len(views(a.layer_gap, a.depth))
    done = []
    errors = 0
    for name, pose, label in views(a.layer_gap, a.depth):
        if only and name not in only:
            continue
        extra = list(a.extra) + (["--inside-check"] if a.inside_check else [])
        out, bad = render(os.path.join(out_dir, "%s_%s.png" % (tag, name)), pose, extra, a.size, a.layer_gap, a.depth)
        errors += len(bad)
        print("%-12s %s%s" % (name, "ok" if out else "FAILED", "  " + bad[0] if bad else ""))
        if out:
            done.append((name, out, label))

    try:
        import numpy as np
        from PIL import Image, ImageDraw
    except ImportError:
        raise SystemExit("Install Pillow and NumPy for the sheet and pixel checks")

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
        raise SystemExit(1)
    tw, th, cols = (640, 360, 5) if len(done) >= 20 else (836, 470, 3)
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
        subprocess.run([sys.executable, POST, out, a.agent, a.post], check=True)
    if errors or len(done) != expected or (a.inside_check and total):
        raise SystemExit(1)


if __name__ == "__main__":
    main()
