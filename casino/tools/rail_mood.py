#!/usr/bin/env python3
"""Value check of the casino's table stage against the second concept.

Renders the table stage (casino/camera_rail.gd, --stage=table) without and with its mood
(--no-mood), and puts them next to casino/reference/concept_table.png. Every picture carries
its 8 x 5 grid of mean luma (0..1, Rec. 709 on display values) and its overall mean, median
and 95th percentile, so the value structure can be compared cell by cell.

usage (from the repo root):
  python casino/tools/rail_mood.py [--out PNG] [--extra=--foo ...] [--post "caption"]
Default output: screenshots/casino_work/camera/mood_sheet.png
"""
import argparse
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WORK = os.path.join(ROOT, "screenshots", "casino_work", "camera")
CONCEPT = os.path.join(ROOT, "casino", "reference", "concept_table.png")
NX, NY = 8, 5
CELL_W, CELL_H, BAR = 836, 470, 26
BG, INK = (10, 13, 16), (214, 168, 110)


def font(sz):
    try:
        return ImageFont.truetype("arial.ttf", sz)
    except Exception:
        return ImageFont.load_default()


def luma(im):
    a = np.asarray(im.convert("RGB")).astype(float) / 255.0
    return 0.2126 * a[..., 0] + 0.7152 * a[..., 1] + 0.0722 * a[..., 2]


def grid(l):
    h, w = l.shape
    return [[float(l[j * h // NY:(j + 1) * h // NY, i * w // NX:(i + 1) * w // NX].mean()) for i in range(NX)] for j in range(NY)]


def shot(out, extra):
    cmd = [sys.executable, os.path.join(ROOT, "tools", "shot.py"), out, "--scene", "casino", "--timeout", "60"] + ["--extra=" + e for e in extra]
    p = subprocess.run(cmd, capture_output=True, text=True, cwd=ROOT, encoding="utf-8", errors="replace")
    for l in (p.stdout or "").splitlines():
        if "SCRIPT ERROR" in l or "Parse Error" in l:
            print(l)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=os.path.join(WORK, "mood_sheet.png"))
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--post", default="")
    a = ap.parse_args()
    os.makedirs(WORK, exist_ok=True)
    plain = os.path.join(WORK, "mood_off.png")
    mood = os.path.join(WORK, "mood_on.png")
    shot(plain, ["--rail=1", "--stage=table", "--no-mood"] + a.extra)
    shot(mood, ["--rail=1", "--stage=table"] + a.extra)
    cells = [("CONCEPT 2", Image.open(CONCEPT)), ("GAME, table stage without the mood", Image.open(plain)), ("GAME, table stage with the mood (set_stage fades it in)", Image.open(mood))]
    sheet = Image.new("RGB", (2 * CELL_W, 2 * (CELL_H + BAR)), BG)
    d = ImageDraw.Draw(sheet)
    rows = []
    for i, (label, im) in enumerate(cells):
        im = im.convert("RGB").resize((1672, 941), Image.LANCZOS)
        l = luma(im)
        g = grid(l)
        rows.append((label, l, g))
        x, y = (i % 2) * CELL_W, (i // 2) * (CELL_H + BAR)
        sheet.paste(im.resize((CELL_W, CELL_H), Image.LANCZOS), (x, y + BAR))
        d.text((x + 8, y + 6), "%s    mean %.3f  median %.3f  p95 %.3f" % (label, l.mean(), np.median(l), np.percentile(l, 95)), fill=INK, font=font(13))
        cw, ch = CELL_W / NX, CELL_H / NY
        for gy in range(NY):
            for gx in range(NX):
                cx, cy = x + gx * cw, y + BAR + gy * ch
                d.rectangle([cx, cy, cx + cw, cy + ch], outline=(70, 70, 70))
                d.text((cx + 5, cy + 4), "%.2f" % g[gy][gx], fill=(255, 255, 255), font=font(13), stroke_width=2, stroke_fill=(0, 0, 0))
    # fourth cell: the grids as numbers, and the difference game (with mood) - concept
    x, y = CELL_W, CELL_H + BAR
    d.text((x + 8, y + 6), "mean luma, 8 x 5 cells: concept / game with the mood / difference", fill=INK, font=font(13))
    f = font(14)
    ty = y + BAR + 10
    for title, g in (("concept 2", rows[0][2]), ("game with the mood", rows[2][2]), ("game - concept", [[rows[2][2][j][i] - rows[0][2][j][i] for i in range(NX)] for j in range(NY)])):
        d.text((x + 16, ty), title, fill=INK, font=f)
        ty += 20
        for r in g:
            d.text((x + 28, ty), "   ".join(("%+.2f" if title.startswith("game -") else "%.2f") % v for v in r), fill=(210, 210, 210), font=f)
            ty += 19
        ty += 12
    sheet.save(a.out)
    for label, l, g in rows:
        print("%-52s mean %.3f median %.3f p95 %.3f" % (label, l.mean(), np.median(l), np.percentile(l, 95)))
        for r in g:
            print("    " + " ".join("%.2f" % v for v in r))
    print(a.out)
    if a.post:
        p = subprocess.run([sys.executable, os.path.join(ROOT, "casino", "tools", "post.py"), a.out, "camera", a.post, "--no-concept"],
                           capture_output=True, text=True, cwd=ROOT)
        print((p.stdout or "").strip() or (p.stderr or "").strip())
    return 0


if __name__ == "__main__":
    sys.exit(main())
