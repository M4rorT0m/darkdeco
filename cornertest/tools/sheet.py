#!/usr/bin/env python3
"""Corner test: render stills along the rail and lay them out as one contact sheet.

usage:
  python cornertest/tools/sheet.py [--out screenshots/cornertest] [--name sheet] [--gap]
                                   [--s 0,14,27,38,48,53,58,63,67,80,92,104] [--extra=--foo ...]
Each still puts the walker S meters along his route (--rail=S) with the camera where the
rail then puts it. --gap paints holes magenta. Renders on the hidden desktop (tools/shot.py).
"""
import argparse
import os
import subprocess
import sys

from PIL import Image, ImageDraw

PROJECT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="screenshots/cornertest")
    ap.add_argument("--name", default="sheet")
    ap.add_argument("--s", default="0,14,27,38,48,53,58,63,67,80,92,104")
    ap.add_argument("--gap", action="store_true")
    ap.add_argument("--cols", type=int, default=3)
    ap.add_argument("--extra", action="append", default=[])
    a = ap.parse_args()
    out = os.path.join(PROJECT, a.out)
    os.makedirs(out, exist_ok=True)
    stops = [x.strip() for x in a.s.split(",") if x.strip()]
    frames = []
    for s in stops:
        path = os.path.join(out, "%s_s%s.png" % (a.name, s.replace(".", "_")))
        cmd = [sys.executable, os.path.join(PROJECT, "tools", "shot.py"), path, "--scene", "cornertest", "--verbose", "--extra=--rail=" + s]
        if a.gap:
            cmd.append("--extra=--gap-color")
        cmd += ["--extra=" + e for e in a.extra]
        p = subprocess.run(cmd, capture_output=True, text=True)
        for line in p.stdout.splitlines():
            if "ERROR" in line or "[rail]" in line or "NO SCREENSHOT" in line or "   at:" in line:
                print("s=%s  %s" % (s, line))
        if os.path.exists(path):
            frames.append((s, Image.open(path).convert("RGB")))
    if not frames:
        sys.exit(1)
    tw = 836
    th = int(tw * frames[0][1].height / frames[0][1].width)
    cols = a.cols
    rows = (len(frames) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * tw, rows * th), (10, 12, 14))
    d = ImageDraw.Draw(sheet)
    for i, (s, im) in enumerate(frames):
        x, y = (i % cols) * tw, (i // cols) * th
        sheet.paste(im.resize((tw, th), Image.LANCZOS), (x, y))
        d.rectangle([x + 6, y + 6, x + 96, y + 26], fill=(0, 0, 0))
        d.text((x + 10, y + 9), "s = %s m" % s, fill=(240, 230, 200))
    dst = os.path.join(out, a.name + ".png")
    sheet.save(dst)
    print(dst)


if __name__ == "__main__":
    main()
