#!/usr/bin/env python3
"""Render standard views of scene "backdrop" (five plain background buildings) and tile them.

usage:
  python backdrop/tools/views.py --b row                      the lineup of all five
  python backdrop/tools/views.py --b octagon                  one building ALONE (works, slab,
                                                              octagon, twin, ziggurat)
  options: [--only upper,top] [--name run1] [--inside-check] [--lit]
           [--post "caption" [--agent NAME]] [--extra=--tw-fog=1 ...] [--size 1672x941]

One building is rendered with --only=env,<name>, so another building's half-saved file never
breaks your frames. Every view goes through tools/shot.py (hidden desktop, Windows): nothing
appears on screen. Frames: screenshots/backdrop_work/views/<name>_<b>_<view>.png, the sheet
<name>_<b>_sheet.png (inside this checkout). --post posts the sheet with a caption through
post.py into the user's watch folder screenshots/backdrop/ of the main checkout.

--inside-check  back faces painted magenta (tower/regions/env.gd): any magenta pixel is an open
                shell or an inside-out face; counts are printed. Must be 0.
--lit           the share of warm lit pixels on the building(s) per view: each view is rendered
                again with only the sky, the building mask is every pixel that differs, a pixel
                is "warm lit" when bright and amber (R > 150, G > 95, R - B > 60).
                The buildings here must stay BELOW LIT_LIMIT percent in every view.
"""
import argparse
import math
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SCENE = "backdrop"
SHOT = os.path.join(ROOT, "tools", "shot.py")
POST = os.path.join(HERE, "post.py")

LAYER_STEPS = [1.0, 0.8, 1.25, 0.9, 1.2, 0.85, 1.1]   # = openworld/plan.gd
GAP, DEPTH = 80.0, 450.0
W, F, U0 = 1672.0, 1000.0, 530.0                     # = scripts/builder.gd

# = backdrop/plan.gd
SLOTS = ["works", "slab", "octagon", "twin", "ziggurat"]
SLOT_PITCH = 150.0
# roof layer index (0 = L1) and metres above it of the very top: only aims the cameras
TOPS = {"works": (2, 170.0), "slab": (5, 48.0), "octagon": (7, 62.0), "twin": (4, 12.0), "ziggurat": (3, -18.0)}

LIT_LIMIT = 0.6   # percent of the building's pixels (measured 2026-12-01: THE COURIER 2.1-3.2, the casino tower 1.3-2.7)


def layer_y(i):
    return sum(LAYER_STEPS[:i]) * GAP


def slot_x(name):
    return (SLOTS.index(name) - (len(SLOTS) - 1) * 0.5) * SLOT_PITCH


def pose_for(target, yaw, dist, pitch=0.0):
    """Camera pose looking at target (x, y, d) from dist metres along yaw (deg right of north).
    The camera keeps the target's height; pitch (deg down) is a lens shift. The camera slides
    sideways so the target sits mid-frame (the style lens' principal point is at U0)."""
    tx, ty, td = target
    a = math.radians(yaw)
    fx, fz = math.sin(a), -math.cos(a)
    rx, rz = math.cos(a), math.sin(a)
    side = (W * 0.5 - U0) * dist / F
    return (tx - fx * dist - rx * side, ty, -td - fz * dist - rz * side, yaw, pitch)


def views(b):
    """[(name, pose, label)] for b = "row" or one building."""
    if b == "row":
        return [
            ("upper", pose_for((0, 340, 0), 0, 960), "all five from the south, L1 up"),
            ("full", pose_for((0, 130, 0), 0, 1400), "all five, ground to top"),
            ("corner", pose_for((0, 340, 0), 35, 1100), "the row from the south-west"),
            ("haze", pose_for((0, 340, 0), 0, 960), "as 'upper' with the open world's city haze"),
        ]
    x = slot_x(b)
    li, up = TOPS[b]
    roof = layer_y(li)
    top = roof + up
    mid = 0.5 * (-DEPTH + top)
    far = (top + DEPTH) * 1.12
    return [
        ("upper", pose_for((x, top * 0.5 + 20, 0), 0, max(top, 380) * 1.2), "the front (south) from L1 up"),
        ("corner", pose_for((x, top * 0.5 + 20, 0), 40, max(top, 380) * 1.2), "from the south-west, L1 up"),
        ("back", pose_for((x, top * 0.5 + 20, 0), 205, max(top, 380) * 1.2), "from the north-north-east, L1 up"),
        ("full", pose_for((x, mid, 0), 25, far), "ground to top"),
        ("top", pose_for((x, roof - 10, 0), 30, 260, -8), "the roof and top from ~260 m"),
        ("mid", pose_for((x, layer_y(3) + 10, 0), 15, 190), "the wall at L4 from ~190 m (the detail scale)"),
        ("east", pose_for((x, top * 0.5 + 20, 0), -90, max(top, 380) * 1.2), "the east face, L1 up"),
    ]


def render(out, pose, extra=(), size="1672x941"):
    """One frame at pose. Returns (path or None, list of error / warning lines)."""
    if os.path.exists(out):
        os.remove(out)
    game = ["--pose=%s" % ",".join("%.2f" % v for v in pose)] + list(extra)
    cmd = [sys.executable, SHOT, out, "--scene", SCENE, "--size", size] + ["--extra=" + g for g in game]
    p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    log = p.stdout or ""
    bad = [l for l in log.splitlines() if "ERROR" in l or "Parse Error" in l or "WARNING" in l]
    return (out if os.path.exists(out) else None), bad


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--b", default="row", help="row | " + " | ".join(SLOTS))
    ap.add_argument("--name", default="views")
    ap.add_argument("--only", default="")
    ap.add_argument("--inside-check", action="store_true")
    ap.add_argument("--lit", action="store_true")
    ap.add_argument("--post", default="", help="caption: post the sheet to screenshots/backdrop/")
    ap.add_argument("--agent", default="")
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--size", default="1672x941")
    a = ap.parse_args()
    if a.b != "row" and a.b not in SLOTS:
        sys.exit("unknown --b %s" % a.b)

    out_dir = os.path.join(ROOT, "screenshots", SCENE + "_work", "views")
    os.makedirs(out_dir, exist_ok=True)
    only = [s for s in a.only.split(",") if s]
    tag = "%s%s_%s" % (a.name, "_inside" if a.inside_check else "", a.b)
    base = list(a.extra) + (["--inside-check"] if a.inside_check else [])
    if a.b != "row":
        base.append("--only=env," + a.b)
    done = []
    errors = 0
    for name, pose, label in views(a.b):
        if only and name not in only:
            continue
        extra = base + (["--tw-fog=1"] if name == "haze" else [])
        out, bad = render(os.path.join(out_dir, "%s_%s.png" % (tag, name)), pose, extra, a.size)
        errors += len(bad)
        print("%-8s %s%s" % (name, "ok" if out else "FAILED", "".join("\n    " + l for l in bad[:6])))
        if out:
            done.append((name, out, label, pose, extra))
    print("log errors/warnings: %d" % errors)

    try:
        import numpy as np
        from PIL import Image, ImageDraw
    except ImportError:
        print("Pillow/NumPy missing: frames rendered, no sheet and no pixel counts")
        return

    if a.inside_check:
        total = 0
        for name, path, _, _, _ in done:
            rgb = np.asarray(Image.open(path).convert("RGB")).astype(int)
            r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
            n = int(((r > 200) & (g < 70) & (b > 200)).sum())
            total += n
            print("inside check %-8s %6d magenta pixels %s" % (name, n, "(ok)" if n == 0 else "(OPEN SHELL / BACK FACES)"))
        print("inside check total: %d magenta pixels" % total)

    if a.lit:
        worst = 0.0
        for name, path, _, pose, extra in done:
            env_out = os.path.join(out_dir, "%s_%s_env.png" % (tag, name))
            env_extra = [e for e in extra if not e.startswith("--only=")] + ["--only=env"]
            env_path, _ = render(env_out, pose, env_extra, a.size)
            if not env_path:
                print("lit share %-8s env frame FAILED" % name)
                continue
            full = np.asarray(Image.open(path).convert("RGB")).astype(int)
            env = np.asarray(Image.open(env_path).convert("RGB")).astype(int)
            bld = np.abs(full - env).sum(axis=2) > 12
            r, g, b = full[..., 0], full[..., 1], full[..., 2]
            lit = bld & (r > 150) & (g > 95) & (r - b > 60)
            nb, nl = int(bld.sum()), int(lit.sum())
            share = 100.0 * nl / max(nb, 1)
            worst = max(worst, share)
            print("lit share %-8s building %8d px   warm lit %6d px   %.2f%%  %s" % (
                name, nb, nl, share, "(ok)" if share <= LIT_LIMIT else "(TOO MUCH LIGHT, limit %.1f%%)" % LIT_LIMIT))
        print("lit share worst view: %.2f%% (limit %.1f%%)" % (worst, LIT_LIMIT))

    if not done:
        return
    tw, th = 836, 470
    cols = 2 if len(done) <= 4 else 3
    rows = (len(done) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * tw, rows * (th + 26)), (14, 21, 27))
    draw = ImageDraw.Draw(sheet)
    for i, (name, path, label, _, _) in enumerate(done):
        x, y = (i % cols) * tw, (i // cols) * (th + 26)
        sheet.paste(Image.open(path).convert("RGB").resize((tw, th), Image.LANCZOS), (x, y + 26))
        draw.text((x + 8, y + 7), "%s %s: %s" % (a.b, name, label), fill=(198, 207, 207))
    out = os.path.join(out_dir, "%s_sheet.png" % tag)
    sheet.save(out)
    print(out)
    if a.post:
        subprocess.run([sys.executable, POST, out, a.agent or a.b, a.post])


if __name__ == "__main__":
    main()
