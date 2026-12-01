#!/usr/bin/env python3
"""Drop-in experiment: scene 1's place (cornertest regions, openworld/lots/handbuilt.gd) inside the
real open-world map, seen from the scene 1 camera pose, against cornertest's start frame (= scene 1)
and the painting.

usage: python openworld/tools/dropin_compare.py NN [--rerender-ref] [--variants ow,decor1,s1]
                                                 [--extra=--arg ...] [--skip-render]
  NN   two-digit counter for the output names (screenshots/openworld/dropin_NN_*.png)

Renders (hidden desktop, tools/shot.py only):
  dropin_ref_cornertest.png      cornertest start frame (cached; --rerender-ref renders it again)
  dropin_NN_<variant>.png        the open world from the matching pose, style lens, no HUD /
                                 figures / labels / clouds. Variants:
                                   ow      decoration shown (--ow-decor=0), fog compensation = open world
                                   decor1  decoration hidden (--ow-decor=1)
                                   s1      decoration shown, regions unfogged against scene 1's fog
Writes dropin_NN_sheet.png (painting | scene 1 | first drop-in variant, with a |diff| x3 row) and
dropin_NN_variants.png (scene 1 | every variant),
prints the mean absolute difference (0..255) per region against scene 1 and the painting, runs
tools/compare.py (drop-in vs painting, into screenshots/openworld/dropin_NN_compare/) and
openworld/tools/style_gate.py on the first variant.
Never starts Godot itself.
"""
import argparse
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(PROJECT, "screenshots", "openworld")
CONCEPT = os.path.join(PROJECT, "reference", "concept.jpg")
SCENE1 = os.path.join(PROJECT, "screenshots", "progress_02_render.png")
REF = os.path.join(OUT, "dropin_ref_cornertest.png")
SIZE = (1672, 941)

# must match openworld/lots/handbuilt.gd (DROP_X, DROP_D) and Plan.layer_y(SPAWN_LAYER) at default tuning
DROP_X = 0.0
CAM_Z = 137.0
LAYER_Y = 244.0
EYE = 5.2

BASE = ["--no-hud", "--no-figures", "--ow-labels=0", "--ow-clouds=0"]
VARIANTS = {
    "ow": ["--ow-decor=0"],
    "decor1": ["--ow-decor=1"],
    "s1": ["--ow-decor=0", "--dropin-fog=s1"],
    "chasmb": ["--ow-decor=0", "--dropin-chasm=b"],
}

# frame regions in concept pixels (x0, y0, x1, y1) of scene 1's composition
REGIONS = [
    ("left slab", (0, 0, 270, 941)),
    ("right slab", (1400, 0, 1672, 941)),
    ("walkway band", (790, 500, 1400, 760)),
    ("junction / stairs", (660, 300, 1000, 520)),
    ("canyon below bridge", (290, 560, 780, 941)),
    ("viaduct + train", (270, 250, 660, 360)),
    ("through viaduct arches", (290, 360, 650, 500)),
    ("sky notch / far towers", (270, 0, 650, 250)),
    ("right building", (650, 0, 1400, 300)),
]


def shot(out, extra, scene):
    cmd = [sys.executable, os.path.join(PROJECT, "tools", "shot.py"), out, "--scene", scene]
    cmd += ["--extra=" + e for e in extra]
    p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    log = (p.stdout or "") + (p.stderr or "")
    for line in log.splitlines():
        if "ERROR" in line or "Parse Error" in line or "SHOT_SAVED" in line:
            print("   ", line.strip()[:200])
    if not os.path.exists(out):
        print("render failed:", out)
        print(log[-3000:])
        return False
    return True


def load(path):
    im = Image.open(path).convert("RGB")
    if im.size != SIZE:
        im = im.resize(SIZE, Image.LANCZOS)
    return np.asarray(im).astype(np.float32)


def mad(a, b, box=None):
    if box:
        x0, y0, x1, y1 = box
        a = a[y0:y1, x0:x1]
        b = b[y0:y1, x0:x1]
    return float(np.abs(a - b).mean())


def mean_lum(a, box):
    x0, y0, x1, y1 = box
    c = a[y0:y1, x0:x1]
    return float((0.2126 * c[..., 0] + 0.7152 * c[..., 1] + 0.0722 * c[..., 2]).mean())


def font(sz):
    for f in ("arial.ttf", "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(f, sz)
        except OSError:
            pass
    return ImageFont.load_default()


def sheet(out, cols, ref):
    """cols: [(label, array)]; second row: |col - ref| * 3."""
    w, h = SIZE[0] // 2, SIZE[1] // 2
    n = len(cols)
    im = Image.new("RGB", (w * n, h * 2 + 60), (16, 18, 22))
    d = ImageDraw.Draw(im)
    f = font(18)
    for i, (label, a) in enumerate(cols):
        im.paste(Image.fromarray(a.astype(np.uint8)).resize((w, h), Image.LANCZOS), (i * w, 30))
        diff = np.clip(np.abs(a - ref) * 3.0, 0, 255).astype(np.uint8)
        im.paste(Image.fromarray(diff).resize((w, h), Image.LANCZOS), (i * w, h + 60))
        d.text((i * w + 8, 6), label, fill=(230, 230, 230), font=f)
        d.text((i * w + 8, h + 36), "|%s - scene 1| x3   MAD %.1f" % (label, mad(a, ref)), fill=(200, 200, 200), font=f)
    for _, box in REGIONS:
        x0, y0, x1, y1 = [v // 2 for v in box]
        d.rectangle((x0 + (n - 1) * w, y0 + 30, x1 + (n - 1) * w, y1 + 30), outline=(255, 200, 60))
    im.save(out)
    print("sheet:", out)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("nn")
    ap.add_argument("--variants", default="ow,decor1,s1")
    ap.add_argument("--rerender-ref", action="store_true")
    ap.add_argument("--skip-render", action="store_true")
    ap.add_argument("--extra", action="append", default=[])
    a = ap.parse_args()
    os.makedirs(OUT, exist_ok=True)
    pose = "--pose=%g,%g,%g,0" % (DROP_X, LAYER_Y + EYE, CAM_Z)

    if a.rerender_ref or not os.path.exists(REF):
        print("render cornertest start frame")
        shot(REF, [], "cornertest")
    names = [v for v in a.variants.split(",") if v]
    frames = {}
    for v in names:
        out = os.path.join(OUT, "dropin_%s_%s.png" % (a.nn, v))
        if not a.skip_render:
            print("render drop-in variant", v)
            if not shot(out, [pose] + BASE + VARIANTS[v] + a.extra, "openworld"):
                continue
        if os.path.exists(out):
            frames[v] = out

    concept = load(CONCEPT)
    ref = load(REF)
    cols = [("painting", concept), ("scene 1 (cornertest)", ref)]
    for v, p in frames.items():
        cols.append(("drop-in " + v, load(p)))

    print("\nmean |difference| 0..255 per region  (vs scene 1 / vs painting), mean luma x100 (scene 1 -> drop-in)")
    hdr = "%-26s" % "region" + "".join("%22s" % lab for lab, _ in cols[2:])
    print(hdr)
    for name, box in [("whole frame", (0, 0) + SIZE)] + REGIONS:
        row = "%-26s" % name
        for _, arr in cols[2:]:
            row += "   %5.1f / %5.1f %3.0f>%2.0f" % (mad(arr, ref, box), mad(arr, concept, box),
                                                   mean_lum(ref, box) / 2.55, mean_lum(arr, box) / 2.55)
        print(row)
    print("%-26s   scene 1 vs painting: %.1f" % ("(baseline)", mad(ref, concept)))

    sheet(os.path.join(OUT, "dropin_%s_sheet.png" % a.nn), cols[:3], ref)
    if len(cols) > 3:
        sheet(os.path.join(OUT, "dropin_%s_variants.png" % a.nn), cols[1:], ref)
    if frames:
        first = list(frames.values())[0]
        cdir = os.path.join(OUT, "dropin_%s_compare" % a.nn)
        subprocess.run([sys.executable, os.path.join(PROJECT, "tools", "compare.py"), first, "--out", cdir,
                        "--label", "dropin"], check=False)
        print("\nstyle gate on", os.path.basename(first))
        subprocess.run([sys.executable, os.path.join(HERE, "style_gate.py"), first, REF], check=False)


if __name__ == "__main__":
    main()
