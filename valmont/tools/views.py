#!/usr/bin/env python3
"""Render a building scene's standard views and tile them into one contact sheet.

usage:
  python blank/tools/views.py [--only front_full,top] [--name run1] [--inside-check]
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
SCENE = os.path.basename(os.path.dirname(HERE))   # "blank"; change if the scene name differs
SHOT = os.path.join(ROOT, "tools", "shot.py")
POST = os.path.join(HERE, "post.py")

EYE = 1.7
LAYER_STEPS = [1.0, 0.8, 1.25, 0.9, 1.2, 0.85, 1.1]   # = openworld/plan.gd
W, F, U0 = 1672.0, 1000.0, 530.0                     # = scripts/builder.gd

# = <scene>/plan.gd (only used to aim the cameras)
HALF_FOOT = 56.0                   # FP_ROOT
HALF_A = 54.0                      # the podium's south reach
BODY_LAYER = 1                     # L2: the entrance
TOP_LAYER = 6                      # L7: the gargoyle ledge (seam body | top)
TOP_SPAN = 88.0 + 30.0 + 5.0 + 28.0   # L7 .. L8, PENT_H, PENT_ROOF_H, STATUE_H: ledge_y() .. top_y()
B_SOUTH, C_SOUTH, PENT_SOUTH = 20.0, 8.0, -10.0   # world z of the south faces of blocks B, C, penthouse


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
    far = (mast - ground) * 1.22      # the lens centre sits a little above mid-frame: leave air above the top
    tp = pose_for((0, top0 + 60, 0), 38, 380)
    tp = (tp[0], top0 + 20, tp[2], tp[3], -9)
    return [
        # name, pose (x, y, z, yaw deg right of north, pitch deg down), label
        ("front_full", pose_for((0, mid, 0), 0, far), "the whole building from far south"),
        ("corner_full", pose_for((0, mid, 0), 45, far), "from the south-west, 45 deg"),
        ("east_full", pose_for((0, mid, 0), -90, far), "from the east"),
        ("north_full", pose_for((0, mid, 0), 180, far), "from the north"),
        ("mid_front", pose_for((0, layer_y(4, gap), 0), 0, HALF_A + 250), "the body's front from ~250 m at L5"),
        ("top", tp, "the top part from the south-west, slightly below"),
        ("foot", pose_for((0, body0 + 10, 0), 30, HALF_FOOT + 220), "the foot | body seam at L2, ~220 m"),
        ("down", (0.0, layer_y(5, gap) + EYE, HALF_A + 110.0, 0, 38), "L6 height, lens down the front"),
        ("up", (0.0, layer_y(1, gap) + EYE, HALF_FOOT + 45.0, 0, -42), "from L2 looking up the front"),
        # the human-scale places (x, y, z, yaw, pitch)
        ("entry", pose_for((0, layer_y(1, gap) + 16, -HALF_A), 0, 120), "the entrance on L2, ~120 m"),
        ("grand", pose_for((0, layer_y(3, gap) + 30, -B_SOUTH), 0, 150), "the grand terrace on L4, ~150 m"),
        ("grand_near", pose_for((0, layer_y(3, gap) + 5, -B_SOUTH), 20, 60), "grand terrace, the crowd, ~60 m"),
        ("upper", pose_for((0, layer_y(5, gap) + 16, -C_SOUTH), 0, 110), "the upper terrace on L6, ~110 m"),
        ("crown", pose_for((0, layer_y(7, gap) + 20, 19), 25, 230), "ledge, gargoyles, pavilion and statue"),
        ("gargoyle", pose_for((29, layer_y(6, gap) - 2, -8), -30, 70), "the south-east gargoyle, ~70 m"),
        ("entry_near", pose_for((0, layer_y(1, gap) + 9, -HALF_A - 4), 22, 62), "base: doorstep, pylons, glass from the south-west, ~62 m"),  # base
        ("podium", pose_for((0, layer_y(1, gap) + 95, -HALF_A), 28, 250), "base: the podium's south and west faces, frieze, ~250 m"),  # base
        ("podium_ne", pose_for((0, layer_y(1, gap) + 95, 0), 225, 330), "base: the podium's north and east faces, windows, ~330 m"),  # base
        ("life_group", (-22.0, layer_y(3, gap) + 2.0, 27.0, 90, 3), "grand terrace along the glass, the dancers"),  # life
        ("life_crowd", (-4.0, layer_y(3, gap) + 12.0, 84.0, 0, 12), "grand terrace crowd from 30 m south"),  # life
        ("life_host", (0.0, layer_y(7, gap) + 5.0, 13.0, 0, 14), "the host at the roof parapet, ~14 m"),  # life
        ("life_entry", (0.0, layer_y(1, gap) + 9.0, 94.0, 0, 8), "the arrivals at the entrance, ~35 m"),  # life
        ("garg_side", pose_for((33.2, layer_y(6, gap) - 3, -12.2), 45, 55), "SE gargoyle in profile, ~55 m"),  # top
        ("garg_low", pose_for((33.2, layer_y(6, gap) - 3, -12.2), -60, 60, -14), "SE gargoyle from below-east"),  # top
        ("pent_front", pose_for((0, layer_y(7, gap) + 22, 7), 0, 120), "the pavilion's front and the roof terrace"),  # top
        ("crown_east", pose_for((0, layer_y(7, gap) + 30, 19), -90, 200), "the crown from the east, ~200 m"),  # top
        ("statue_s", pose_for((0, layer_y(7, gap) + 49, 19), 0, 70), "the statue from the south, ~70 m"),  # top
        ("statue_45", pose_for((0, layer_y(7, gap) + 49, 19), 45, 70), "the statue from the south-west, ~70 m"),  # top
        ("north_sign", pose_for((0, layer_y(3, gap) + 110, 50), 180, 190), "body: the north cliff with the VALMONT blade, ~190 m"),  # body
        ("ballroom_sw", pose_for((0, layer_y(3, gap) + 40, -20), 35, 120), "body: the ballroom arch and grand terrace from the south-west, ~120 m"),  # body
        ("side_east", pose_for((38, layer_y(4, gap) + 14, 15), -90, 220), "body: block B's east face, its niche and balcony, ~220 m"),  # body
        ("side_north", pose_for((0, layer_y(4, gap) + 14, 50), 180, 220), "body: block B's north face, the blade, niches and balconies, ~220 m"),  # body
        ("roof_ne", pose_for((45, layer_y(3, gap) + 55, 30), -135, 200, 14), "body: the tilted roofs beside and behind block B from the north-east, ~200 m"),  # body
        ("balc_near", pose_for((40, layer_y(4, gap) + 4, 15), -60, 60), "body: the east balcony from the south-east, ~60 m"),  # body
        ("court_col", pose_for((-45, layer_y(3, gap) + 11, -37), -68, 40), "court: the west colonnade from inside the court, ~40 m"),  # court
        ("court_hall", (-44.65, layer_y(3, gap) + 1.7, 17.0, 180, -12), "court: inside the west colonnade's hall, looking south"),  # court
        ("court_fountain", pose_for((0, layer_y(3, gap) + 5, -41), 18, 30), "court: the fountain, ~30 m"),  # court
        ("works_s", pose_for((0, layer_y(1, gap) - 120, 0), 0, 356), "works: the root's south face, ~300 m"),  # works
        ("works_e", pose_for((0, layer_y(1, gap) - 120, 0), -90, 356), "works: the root's east face, ~300 m"),  # works
        ("works_n", pose_for((0, layer_y(1, gap) - 120, 0), 180, 356), "works: the root's north face, ~300 m"),  # works
        ("works_w", pose_for((0, layer_y(1, gap) - 120, 0), 90, 356), "works: the root's west face, ~300 m"),  # works
        ("works_3q", pose_for((0, layer_y(1, gap) - 125, 0), -40, 420), "works: the root's top 250 m from the south-east"),  # works
        ("works_dock", pose_for((60, layer_y(0, gap) + 4, 0), -62, 42), "works: the service dock on L1, ~42 m"),  # works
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
