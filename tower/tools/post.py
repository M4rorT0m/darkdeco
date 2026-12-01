#!/usr/bin/env python3
"""Post a casino-tower work-in-progress frame into the folder the user keeps open.

usage:
  python tower/tools/post.py RENDER.png AGENT "what changed, what is still missing"
                             [--ref x0,y0,x1,y1]

Writes screenshots/tower/<AGENT>_<NN>.png (NN counts up per agent): the render with a caption
bar on top. With --ref the given crop of tower/reference/concept_exterior.png (pixel box in
the 1672x941 picture) is placed beside the render at the same height. Prints the path written.
"""
import argparse
import glob
import os
import re

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
REF = os.path.join(ROOT, "tower", "reference", "concept_exterior.png")
OUT = os.path.join(ROOT, "screenshots", "tower")
BAR = 34
GAP = 8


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
    ap.add_argument("--ref", default="", help="x0,y0,x1,y1 crop of the reference to show beside")
    a = ap.parse_args()

    agent = re.sub(r"[^a-z0-9_]", "", a.agent.lower()) or "agent"
    os.makedirs(OUT, exist_ok=True)
    nums = [int(m.group(1)) for f in glob.glob(os.path.join(OUT, agent + "_*.png"))
            for m in [re.match(re.escape(agent) + r"_(\d+)\.png$", os.path.basename(f))] if m]
    n = max(nums, default=0) + 1

    r = Image.open(a.render).convert("RGB")
    panels = [r]
    if a.ref:
        x0, y0, x1, y1 = [int(round(float(v))) for v in a.ref.split(",")]
        c = Image.open(REF).convert("RGB").crop((x0, y0, x1, y1))
        h = r.height
        w = max(1, int(round(c.width * h / float(c.height))))
        panels.append(c.resize((w, h), Image.LANCZOS))
    total_w = sum(p.width for p in panels) + GAP * (len(panels) - 1)
    sheet = Image.new("RGB", (total_w, r.height + BAR), (10, 13, 16))
    d = ImageDraw.Draw(sheet)
    text = "%s #%02d  (WIP)   |   %s" % (agent, n, a.caption)
    if a.ref:
        text += "      [right: reference crop]"
    d.text((10, 8), text, fill=(214, 168, 110), font=font(16))
    x = 0
    for p in panels:
        sheet.paste(p, (x, BAR))
        x += p.width + GAP
    path = os.path.join(OUT, "%s_%02d.png" % (agent, n))
    sheet.save(path)
    print(path)


if __name__ == "__main__":
    main()
