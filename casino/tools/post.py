#!/usr/bin/env python3
"""Post a casino work-in-progress frame into the folder the user keeps open.

usage:
  python casino/tools/post.py RENDER.png AGENT "what changed, what is still missing"
                              [--region x0,y0,x1,y1] [--no-concept]

Writes screenshots/casino/<AGENT>_<NN>.png: the concept above, the render below (the same
crop of both when --region is given, zoomed to fill), with a caption bar. NN counts up per
agent. --no-concept posts the render alone (frames away from the entry pose have no concept
to compare with). Prints the path it wrote.
"""
import argparse
import glob
import os
import re

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CONCEPT = os.path.join(ROOT, "casino", "reference", "concept.png")
OUT = os.path.join(ROOT, "screenshots", "casino")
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
    ap.add_argument("--region", default="")
    ap.add_argument("--no-concept", action="store_true")
    a = ap.parse_args()

    agent = re.sub(r"[^a-z0-9_]", "", a.agent.lower())
    os.makedirs(OUT, exist_ok=True)
    nums = [int(m.group(1)) for f in glob.glob(os.path.join(OUT, agent + "_*.png"))
            for m in [re.match(re.escape(agent) + r"_(\d+)", os.path.basename(f))] if m]
    n = max(nums, default=0) + 1

    r = Image.open(a.render).convert("RGB")
    panels = []
    if not a.no_concept:
        c = Image.open(CONCEPT).convert("RGB")
        if r.size != c.size:
            r = r.resize(c.size, Image.LANCZOS)
        panels.append(("CONCEPT", c))
    panels.append(("GAME  (work in progress)", r))
    if a.region:
        x0, y0, x1, y1 = [int(v) for v in a.region.split(",")]
        w = 1672
        h = int(round(w * (y1 - y0) / float(x1 - x0)))
        panels = [(t, im.crop((x0, y0, x1, y1)).resize((w, h), Image.LANCZOS)) for t, im in panels]
    w = panels[0][1].width
    total_h = sum(im.height + BAR for _, im in panels)
    sheet = Image.new("RGB", (w, total_h), (10, 13, 16))
    d = ImageDraw.Draw(sheet)
    y = 0
    for i, (title, im) in enumerate(panels):
        text = title if i < len(panels) - 1 else "%s   |   %s #%02d: %s" % (title, agent, n, a.caption)
        d.text((10, y + 8), text, fill=(214, 168, 110), font=font(15))
        sheet.paste(im, (0, y + BAR))
        y += im.height + BAR
    path = os.path.join(OUT, "%s_%02d.png" % (agent, n))
    sheet.save(path)
    print(path)


if __name__ == "__main__":
    main()
