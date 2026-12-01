#!/usr/bin/env python3
"""Render the open world's standard views and tile them into one contact sheet.

usage:
  python openworld/tools/views.py [--gap 280] [--name run1] [--only overview,mid_up] [--extra=--ow-seed=3 ...]

Every view goes through tools/shot.py (hidden desktop, Windows), so nothing appears on screen.
Frames land in screenshots/openworld/<name>_<view>.png, the sheet in <name>_sheet.png.
Two check passes run as well:
  inside  back faces painted magenta (--inside-check): any magenta pixel is an open shell
  gap     straight down with a green background (--gap-color): any green pixel is a hole
Pose format is main.gd's --cam=x,y,z,yaw,pitch,vfov (yaw 0 looks north, positive pitch looks up).
"""
import argparse
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SHOT = os.path.join(ROOT, "tools", "shot.py")
EYE = 1.7


def views(gap):
    top, mid, ground = gap + EYE, EYE, -gap + EYE
    return [
        # name, pose, extra args, label
        ("overview", (0, 900, 1400, 0, -30, 55), [], "overview from the south"),
        ("top_down", (0, top, 60, 0, -35, 70), [], "top level, looking down"),
        ("top_level", (0, top, 0, -90, 0, 70), [], "top level, along the main canyon"),
        ("mid_up", (0, mid, 0, 0, 35, 70), [], "mid level, looking up"),
        ("mid_down", (0, mid, 0, 0, -35, 70), [], "mid level, looking down"),
        ("canyon", (-700, mid, 0, -90, 0, 55), [], "mid level, along the main canyon"),
        ("bottom_up", (0, ground, 0, 0, 50, 70), [], "ground, looking up"),
        ("bottom_level", (0, ground, 0, -90, 0, 70), [], "ground, along the main canyon"),
        ("cloud_sea", (560, top + 18, -100, -90, -9, 60), ["--no-figures", "--ow-labels=0"], "cloud sea from above the top level, east edge"),
        ("cloud_skim", (0, gap * 0.5 + 65, 0, -90, -3, 70), [], "skimming the upper cloud tops"),
        ("cloud_inside", (0, gap * 0.5 + 10, 0, -90, 0, 70), [], "inside the upper cloud deck"),
        ("sky", (0, top + 120, 0, 0, 25, 70), ["--ow-clouds=0"], "sky streaks"),
        ("inside", (0, 900, 1400, 0, -30, 55), ["--inside-check"], "inside check (magenta = open shell)"),
        ("gap", (0, 1200, 0, 0, -89, 60), ["--gap-color=#00ff00"], "hole check (green = hole)"),
    ]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--gap", type=float, default=280.0)
    ap.add_argument("--name", default="views")
    ap.add_argument("--only", default="")
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--size", default="1672x941")
    a = ap.parse_args()

    out_dir = os.path.join(ROOT, "screenshots", "openworld")
    os.makedirs(out_dir, exist_ok=True)
    only = [s for s in a.only.split(",") if s]
    done = []
    for name, pose, extra, label in views(a.gap):
        if only and name not in only:
            continue
        out = os.path.join(out_dir, "%s_%s.png" % (a.name, name))
        cmd = [sys.executable, SHOT, out, "--scene", "openworld", "--size", a.size,
               "--extra=--cam=" + ",".join("%g" % v for v in pose), "--extra=--ow-gap=%g" % a.gap]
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
