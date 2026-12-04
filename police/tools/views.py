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
HALF_FOOT = 58.0
HALF_A = 56.0       # WING_OUT
HALF_C = 30.0       # HALF_CORE
HALF_TOP = 55.0     # HALF_HEAD
BODY_LAYER = 2      # PODIUM_LAYER
TOP_LAYER = 7
TOP_SPAN = 96.0 + 44.0 + 165.0     # NECK_H + HEAD_H + TOP_MAST_H (the main aerial, top agent)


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
    far = (mast - ground) * 1.22
    tp = pose_for((0, top0 + 80, 0), 38, 420)
    tp = (tp[0], top0 + 10, tp[2], tp[3], -10)
    return [
        # name, pose (x, y, z, yaw deg right of north, pitch deg down), label
        ("front_full", pose_for((0, mid, 0), 0, far), "the whole building from far south"),
        ("corner_full", pose_for((0, mid, 0), 45, far), "from the south-west, 45 deg"),
        ("east_full", pose_for((0, mid, 0), -90, far), "from the east"),
        ("north_full", pose_for((0, mid, 0), 180, far), "from the north"),
        ("mid_front", pose_for((0, layer_y(4, gap), 0), 0, HALF_A + 250), "the body's front from ~250 m at L5"),
        ("top", tp, "the top part from the south-west, slightly below"),
        ("foot", pose_for((0, body0 + 10, 0), 30, HALF_FOOT + 220), "the foot | body seam at L3, ~220 m"),
        ("down", (0.0, layer_y(5, gap) + EYE, HALF_A + 110.0, 0, 38), "L6 height, lens down the front"),
        ("up", (0.0, layer_y(1, gap) + EYE, HALF_FOOT + 45.0, 0, -42), "from L2 looking up the front"),
        # the top part (THE WATCH), added by the top agent
        ("top_front", pose_for((0, top0 + 170, 0), 0, 520), "THE WATCH and its masts from the south, ~520 m"),
        ("top_north", pose_for((0, top0 + 170, 0), 180, 520), "THE WATCH and its masts from the north, ~520 m"),
        ("top_east", pose_for((0, top0 + 170, 0), -90, 520), "THE WATCH and its masts from the east, ~520 m"),
        ("top_roof", pose_for((0, top0 + 150, 0), 35, 230)[:1] + (top0 + 205,) + pose_for((0, top0 + 150, 0), 35, 230)[2:4] + (14,), "THE WATCH's radio roof from the south-west, above"),
        ("top_under", (0.0, layer_y(6, gap) + 20.0, 190.0, 0, -56), "from deck 1's height (L7 + 20), 190 m south, looking up"),
        # the body (the cruciform shaft), added by the body agent
        ("body_front", pose_for((0, layer_y(4, gap) + 40, 0), 0, HALF_A + 460), "body: the shaft from the south, ~460 m at L5 + 40"),
        ("body_corner", pose_for((0, layer_y(4, gap) + 40, 0), -45, 600), "body: from the south-east, 45 deg, ~600 m"),
        ("body_north", pose_for((0, layer_y(4, gap) + 40, 0), 180, HALF_A + 460), "body: the shaft from the north, ~460 m at L5 + 40"),
        ("body_post", pose_for((HALF_A, layer_y(4, gap) + 4.0, 0), -90, 55), "body: the east wing's layer post at L5, ~55 m"),
        # THE DOOR on L4 (front.gd), on the front wing's end face at d = -HALF_A; added by the front agent
        ("front_door", pose_for((0, layer_y(3, gap) + 6.0, -HALF_A), 0, 90), "front: the door from the south, ~90 m, L4 + 6"),
        ("front_door_side", pose_for((0, layer_y(3, gap) + 8.0, -HALF_A), 45, 110), "front: the door from the south-west, ~110 m"),
        ("front_door_far", pose_for((0, layer_y(3, gap) + EYE, -HALF_A), 0, 300, -14), "front: the door and the slot above, 300 m, L4"),
        ("front_step", (-(W * 0.5 - U0) * 45.0 / F, layer_y(3, gap) + 14.0, HALF_A + 12.0 + 33.0, 0, 15), "front: the doorstep from above the parapet, 45 m south, L4 + 14, lens down"),
        # the foot (foot.gd), added by the foot agent
        ("foot_north", pose_for((0, layer_y(0, gap) + 62, 0), 180, HALF_FOOT + 200), "foot: sally port + autopsy window, ~200 m north"),
        ("foot_west", pose_for((-72, layer_y(0, gap) + 50, 0), 8, 110, centre=False), "foot: the west canyon from its south portal (coroner's dock, cell slits; the motor pool on the left)"),
        ("foot_east", pose_for((72, layer_y(0, gap) + 70, 0), -8, 110, centre=False), "foot: the east canyon from its south portal (prisoner bridge, cell slits; the holding house on the right)"),
        ("foot_yards", pose_for((0, body0 + 30, 0), 225, 330)[:1] + (body0 + 190,) + pose_for((0, body0 + 30, 0), 225, 330)[2:4] + (28,), "foot: podium roof and corner yards from the north-east, above"),
        ("foot_root_s", pose_for((0, layer_y(0, gap) - 110, 0), 0, HALF_FOOT + 280), "foot: the root's south face (plant), ~280 m"),
        ("foot_root_e", pose_for((0, layer_y(0, gap) - 110, 0), -60, HALF_FOOT + 280), "foot: the root's south and east faces, ~280 m"),
        ("foot_root_nw", pose_for((0, layer_y(0, gap) - 110, 0), 135, HALF_FOOT + 280), "foot: the root's north and west faces, ~280 m"),
        ("foot_apron", pose_for((6, layer_y(0, gap) + 4, HALF_FOOT + 4), 205, 45), "foot: the sally port apron close, ~70 m"),
        ("foot_dock", pose_for((-74, layer_y(0, gap) + 8, 0), 12, 50, centre=False), "foot: the coroner's dock from inside the covered street, ~50 m"),
        # the depot's west flank, THE MOTOR POOL (depot_w.gd), added by the depot_w agent
        ("depot_w_south", pose_for((-150, layer_y(2, gap) - 20, 0), 0, 420), "depot_w: the motor pool from the south, ~420 m"),
        ("depot_w_corner", pose_for((-150, layer_y(2, gap) - 20, 0), 45, 460), "depot_w: from the south-west, 45 deg"),
        ("depot_w_west", pose_for((-150, layer_y(2, gap) - 20, 0), 90, 420), "depot_w: the outer west face"),
        ("depot_w_north", pose_for((-150, layer_y(2, gap) - 20, 0), 180, 420), "depot_w: from the north"),
        ("depot_w_mouth", pose_for((-150, layer_y(1, gap) + 6, -58), 8, 95), "depot_w: the lit launch mouth (L2), ~95 m"),
        ("depot_w_hall", pose_for((-112, layer_y(2, gap) + 22, -58), 20, 150), "depot_w: the repair hall's door, ~150 m"),
        ("depot_w_terrace", pose_for((-70, layer_y(3, gap) + 3, 0), 62, 80)[:1] + (layer_y(3, gap) + 22,) + pose_for((-70, layer_y(3, gap) + 3, 0), 62, 80)[2:4] + (14,), "depot_w: the L4 terrace at the police door, from the south-west above"),
        ("depot_w_roof", pose_for((-140, layer_y(2, gap) + 40, 0), 40, 330)[:1] + (layer_y(3, gap) + 170,) + pose_for((-140, layer_y(2, gap) + 40, 0), 40, 330)[2:4] + (30,), "depot_w: roofs, pad and fuel yard from the south-west, above"),
    ] + decks_views(gap)


def decks_views(gap):
    """The decks agent's views: each deck's hangar mouth from ~120 m outside, at deck + 15 m, lens a
    little down; and one from the south-east above L8 looking down on three decks."""
    out = []
    for no, yaw, layer, tx, td, label in [
            (1, 0, 6, 0, -HALF_C, "deck 1 (command, L7) from the south"),
            (2, -90, 5, HALF_C, 0, "deck 2 (patrol, L6) from the east"),
            (3, 180, 4, 0, HALF_C, "deck 3 (transport, L5) from the north"),
            (4, 90, 5, -HALF_C, 0, "deck 4 (patrol, L6) from the west")]:
        y = layer_y(layer, gap) + 15.0
        p = pose_for((tx, y, td), yaw, 90.0 + (HALF_A - HALF_C))
        out.append(("decks_%d" % no, (p[0], p[1], p[2], p[3], 6), label))
    p = pose_for((0, layer_y(5, gap), 0), -45, 240, centre=False)
    p = (p[0] - 26.0, p[1], p[2] + 26.0, p[3])     # half the usual centring shift (the lens looks down)
    out.append(("decks_above", (p[0], layer_y(7, gap) + 52.0, p[2], p[3], 32), "from the south-east above L8, down on decks 1 and 2"))
    return out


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


# ---- depot_e: THE HOLDING HOUSE (the east flank), added by the depot_e agent ----
def depot_e_views(gap):
    y1 = layer_y(0, gap)
    y3 = layer_y(2, gap)
    y4 = layer_y(3, gap)
    yard = pose_for((190, y3 + 10, 0), -30, 210)
    terr = pose_for((64, y4 + 2, 0), -62, 75)
    return [
        ("depot_e_south", pose_for((140, y1 + 95, 0), 0, 540), "depot_e: the east flank from the south, ~540 m"),
        ("depot_e_corner", pose_for((130, y1 + 90, 0), -40, 560), "depot_e: from the south-east, 40 deg, ~560 m"),
        ("depot_e_east", pose_for((150, y1 + 60, 0), -90, 470), "depot_e: from the east, ~470 m"),
        ("depot_e_north", pose_for((140, y1 + 60, 0), 180, 470), "depot_e: from the north, ~470 m"),
        ("depot_e_dock", pose_for((150, y1 + 13, -50), 0, 95, 2), "depot_e: the intake dock at L1, ~80 m"),
        ("depot_e_terrace", (terr[0], y4 + 26, terr[2], terr[3], 20), "depot_e: the L4 terrace by the police door"),
        ("depot_e_yard", (yard[0], y3 + 130, yard[2], yard[3], 30), "depot_e: the yard and the stores from above, south-east"),
        ("depot_e_canyon", pose_for((76, y1 + 108, -20), 0, 140), "depot_e: the covered canyon, the bridge and the intake"),
    ]


_views_before_depot_e = views


def views(gap, depth):   # noqa: F811 (appends the depot_e views)
    return _views_before_depot_e(gap, depth) + depot_e_views(gap)


if __name__ == "__main__":
    main()
