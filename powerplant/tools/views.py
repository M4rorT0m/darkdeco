#!/usr/bin/env python3
"""Render a building scene's standard views and tile them into one contact sheet.

usage:
  python powerplant/tools/views.py [--only front_full,high] [--name run1] [--inside-check]
                              [--post "caption" [--agent NAME]] [--extra=--ow-layer_gap=90 ...]
                              [--layer-gap 80] [--depth 450] [--size 1672x941]

The template copy of press/tools/views.py. The scene name is the name of the folder this tools/
folder sits in (SCENE below), so a copied building folder works without edits as long as its
folder name is also its scene name in scripts/main.gd SCENES. Keep the size constants below in
step with that folder's plan.gd (they only aim the cameras).

Rendering: on Windows every view goes through tools/shot.py (hidden desktop), so nothing
appears on screen. Anywhere else (macOS, Linux) it runs Godot directly from the GODOT
environment variable (default /Applications/Godot.app/Contents/MacOS/Godot); a window opens
for each frame. That branch is UNTESTED (written on Windows).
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
SCENE = os.path.basename(os.path.dirname(HERE))   # "powerplant"
SHOT = os.path.join(ROOT, "tools", "shot.py")
POST = os.path.join(HERE, "post.py")

EYE = 1.7
LAYER_STEPS = [1.0, 0.8, 1.25, 0.9, 1.2, 0.85, 1.1]   # = openworld/plan.gd
W, F, U0 = 1672.0, 1000.0, 530.0                     # = scripts/builder.gd

# = powerplant/plan.gd (only used to aim the cameras)
PLANT_X = 420.0            # the plant's middle in x (towers west .. pylons east)
PLANT_D = 150.0
TOWER_A = (-430.0, 190.0)
TOWER_B = (-80.0, 600.0)
BOILER_X = (180.0, 520.0)
BOILER_D0 = -140.0
STACK_TOP = 220.0          # the tallest stack: L8 + this
PYLONS = [(1120.0, -470.0), (1440.0, -920.0), (1760.0, -1370.0)]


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


FAR_VIEWS = ["front_full", "corner_full", "corner_se", "east_full", "north_full", "west_full", "high", "haze"]


def views(gap, depth):
    """[(name, pose, label[, extra game args])]: pose = (x, y, z, yaw deg right of north, pitch deg down)."""
    ground = -depth
    top = layer_y(7, gap) + STACK_TOP
    mid = 0.5 * (ground + top)
    L3 = layer_y(2, gap) + EYE
    centre = (PLANT_X, mid, PLANT_D)
    far = 2500.0

    def at(pose, y, pitch=0.0):
        return (pose[0], y, pose[2], pose[3], pitch)

    hi = pose_for(centre, 20, 2600)
    bx = 0.5 * (BOILER_X[0] + BOILER_X[1])
    gx, gd = -200.0, -900.0            # the gap between tower A and the reactor
    py = PYLONS[1]
    return [
        ("front_full", at(pose_for(centre, 0, far), L3), "the whole plant from far south, L3 height"),
        ("corner_full", at(pose_for(centre, 40, far), L3), "from the south-west"),
        ("corner_se", at(pose_for(centre, -40, far), L3), "from the south-east (the pylon side)"),
        ("east_full", at(pose_for(centre, -90, far), L3), "from the east"),
        ("north_full", at(pose_for(centre, 180, far), L3), "from the north"),
        ("west_full", at(pose_for(centre, 90, far), L3), "from the west"),
        ("high", at(hi, top + 900.0, 27), "from high up in the south-south-west, looking down"),
        ("low", (PLANT_X - 300.0, ground + 40.0, 1500.0, 0, -24), "near the ground in the south, looking up"),
        ("between", (gx, ground + 120.0, -gd, -14, -20), "between the cooling towers, looking north"),
        ("hall_front", at(pose_for((bx + 60.0, ground + 150.0, BOILER_D0), 0, 650), ground + 120.0, -8),
         "the boiler house front and the furnace slits"),
        ("stack_tops", at(pose_for((370.0, top - 120.0, 270.0), 25, 700), top - 140.0, 0), "the stack tops"),
        ("pylons", at(pose_for((py[0] - 80.0, layer_y(0, gap) - 120.0, py[1]), 52, 1500), layer_y(0, gap)),
         "the pylon line from the south-west"),
        ("haze", at(pose_for(centre, 0, far), L3), "as front_full with the open world's city haze", ["--tw-fog=1"]),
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
        # macOS / Linux (untested): Godot directly, same game args as tools/shot.py passes
        godot = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
        cmd = [godot, "--path", ROOT, "--resolution", size, "--",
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
    done = []
    errors = 0
    for v in views(a.layer_gap, a.depth):
        name, pose, label = v[0], v[1], v[2]
        if only and name not in only:
            continue
        extra = list(a.extra) + (list(v[3]) if len(v) > 3 else []) + (["--inside-check"] if a.inside_check else [])
        out, bad = render(os.path.join(out_dir, "%s_%s.png" % (tag, name)), pose, extra, a.size, a.layer_gap, a.depth)
        errors += len(bad)
        print("%-12s %s%s" % (name, "ok" if out else "FAILED", "  " + bad[0] if bad else ""))
        if out:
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
