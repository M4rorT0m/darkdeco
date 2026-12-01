#!/usr/bin/env python3
"""Post a newspaper-house (scene "press") work-in-progress frame into the folder the user keeps open.

usage:
  python press/tools/post.py RENDER.png AGENT "what changed, what is still missing"

Writes screenshots/press/<AGENT>_<NN>.png (NN counts up per agent): the render with a caption
bar on top. There is no reference picture for this building, so there is no reference crop.
Prints the path written.
"""
import argparse
import glob
import os
import re

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "screenshots", "press")
BAR = 34


def font(sz):
    try:
        return ImageFont.truetype("arial.ttf", sz)
    except Exception:
        return ImageFont.load_default()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("render")
    ap.add_argument("agent")
    ap.add_argument("caption")
    a = ap.parse_args()

    agent = re.sub(r"[^a-z0-9_]", "", a.agent.lower()) or "agent"
    os.makedirs(OUT, exist_ok=True)
    nums = [int(m.group(1)) for f in glob.glob(os.path.join(OUT, agent + "_*.png"))
            for m in [re.match(re.escape(agent) + r"_(\d+)\.png$", os.path.basename(f))] if m]
    n = max(nums, default=0) + 1

    r = Image.open(a.render).convert("RGB")
    sheet = Image.new("RGB", (r.width, r.height + BAR), (10, 13, 16))
    d = ImageDraw.Draw(sheet)
    d.text((10, 8), "%s #%02d  (WIP)   |   %s" % (agent, n, a.caption), fill=(214, 168, 110), font=font(16))
    sheet.paste(r, (0, BAR))
    path = os.path.join(OUT, "%s_%02d.png" % (agent, n))
    sheet.save(path)
    print(path)


if __name__ == "__main__":
    main()
