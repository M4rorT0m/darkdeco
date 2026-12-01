#!/usr/bin/env python3
"""Form gate: does a frame read as flat, layered art deco, or as a 3D render?

tools/style_check.py checks palette and value bands; it passes frames the user rejects as "3D".
This gate measures form on one screenshot against reference/concept.jpg (measured at run time):
value structure, layer steps, density, vertical edges, light top faces, the thumbnail value map
and colour. Thresholds were tuned on the calibration set (GOOD: the painting, the Godot city
renders, concepts/rooftops_c.png; BAD: rejected rooftops v1/v2/v3 frames and the open-world
frames the user called "weird 3D"). Pure Python (Pillow + NumPy). Never starts Godot.

usage: python openworld/tools/style_gate.py IMAGE [IMAGE ...] [--json] [--sheet OUT.png] [--overview]
  --overview   the frame is a debug overview, not a composed gameplay view: the composition
               metrics [C] are reported but do not gate.
exit code: 0 all pass, 1 any image fails or cannot be read.
"""
import argparse
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import style_metrics as sm  # noqa: E402

PROJECT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CONCEPT = os.path.join(PROJECT, "reference", "concept.jpg")

# ---- thresholds (GOOD range / BAD range on the calibration set in brackets) -----------------
NEAR_BLACK_MIN = 6.0          # % luma<0.09; near slabs must be nearly black [GOOD 9-23 / open world 0-0.1]
NEAR_BLACK_OUTER_MIN = 8.0    # % of the darker outer quarter; the dark proscenium [GOOD 14-39 / caught 0-1.9]
MID_GREY_MAX = 50.0           # % in luma 0.15-0.25; one fog value everywhere [GOOD 32-35 / open world 60-81]
P95_MAX = 0.40                # luma; low key, light only as accents [GOOD 0.32-0.34 / caught 0.47-0.76]
LAYER_STEPS_MIN = 9.5         # flat value levels per row; the 5-7 layer stack [GOOD 11.3-13.2 / open world 3.5-7.9]
EDGES_MIN = 22.0              # edges/row in the middle half; packed flats [GOOD 31-67 / caught 0-11]
FLAT_TILES_MAX = 28.0         # % empty 48 px tiles; no big blank areas [GOOD 6-17 / caught 36-97]
TILTED_MAX = 35.0             # % near-vertical edges leaning >1.5 deg; level camera [GOOD 9-17 / caught 72-100]
FAN_MAX = 1.0                 # deg of lean per std of x; converging verticals [GOOD 0.03-0.18 / caught 3.4-9.7]
LIGHT_FLOOR_MAX = 5.0         # % frame, largest light blob in the lower half; top faces [GOOD 0-2.8 / caught 7.6-49]
OUTER_COLUMNS_MAX = 15.0      # luma x100 of the outer thumbnail columns; dark edges [GOOD 10.6-13.6 / caught 16-33]
WARM_MAX = 5.0                # % warm amber; painted accents, not washes [GOOD 2.2-3.3 / caught 5.9-11.9]
RED_LOW_MAX = 4.0             # % red/maroon in the lower half; red only in the sky [GOOD 0.3-2.1 / caught 6.2-89]
# advisory (reported, never gating): no margin on the calibration set
EDGE_CELL_MAX = 30.0          # luma x100, brightest outer/bottom value cell [GOOD up to 28.9 / BAD from 26]
SOFT_RAMPS_RANGE = (15.0, 50.0)   # % pixels in soft ramps; GOOD 18-45, BAD 13-51: does not separate
FLAT_LAPLACIAN_MAX = 2.0      # /255 mean Laplacian of flat areas; GOOD 0.4-1.5, BAD 0.3-1.6: does not separate
IQR_MIN = 0.07                # luma interquartile range [GOOD 0.12-0.14 / fog 0.02-0.04]; redundant with mid_grey
MEDIAN_RANGE = (0.10, 0.22)   # luma; style_check's band, kept for reference

# key, label, rule ("min" | "max" | "range"), limit, gating, composition, format, reason
METRICS = [
    ("near_black", "near-black share %", "min", NEAR_BLACK_MIN, True, True, "%.1f",
     "near masses are not dark enough: only {v:.0f} % of the frame is near-black (luma < 0.09), the painting has {p:.0f} %. "
     "Make the nearest slabs nearly black (#0e151b-#10171d)."),
    ("near_black_outer", "near-black, darker outer quarter %", "min", NEAR_BLACK_OUTER_MIN, True, True, "%.1f",
     "no dark proscenium: the outer quarters are only {v:.0f} % near-black, the painting's {p:.0f} %. "
     "Frame both edges with cropped, nearly black slabs."),
    ("mid_grey", "mid-grey 0.15-0.25 share %", "max", MID_GREY_MAX, True, False, "%.1f",
     "mid-grey everywhere: {v:.0f} % of the frame sits at luma 0.15-0.25, the painting {p:.0f} %. "
     "Separate near-black fronts from lighter, hazier far layers instead of one fog value."),
    ("p95", "p95 luma", "max", P95_MAX, True, False, "%.3f",
     "too bright: the brightest 5 % starts at luma {v:.2f}, the painting's at {p:.2f}. Keep light to small accents."),
    ("layer_steps", "flat value levels per row", "min", LAYER_STEPS_MIN, True, False, "%.1f",
     "no layer stack: a row through the middle crosses {v:.1f} flat value levels, the painting {p:.1f}. "
     "Build 5-7 flats at depths, each 5-10/255 lighter than the one in front."),
    ("edges_per_row", "edges per row (middle half)", "min", EDGES_MIN, True, False, "%.1f",
     "too sparse: {v:.0f} shape edges per row in the middle half, the painting {p:.0f}. "
     "Fill the canyon with overlapping tower flats, pilasters and slit windows."),
    ("flat_tiles", "flat 48 px tiles %", "max", FLAT_TILES_MAX, True, False, "%.1f",
     "large empty areas: {v:.0f} % of 48 px tiles are flat, the painting {p:.0f} %."),
    ("tilted_verticals", "leaning verticals %", "max", TILTED_MAX, True, False, "%.1f",
     "verticals are not vertical: {v:.0f} % of near-vertical edges lean more than 1.5 deg, the painting {p:.0f} %. "
     "Keep the camera level (no pitch); look down with a lens shift, not a tilt."),
    ("vertical_fan", "vertical fan (deg)", "max", FAN_MAX, True, False, "%.2f",
     "converging verticals: the edge lean changes by {v:.1f} deg across the frame (painting {p:.1f}), "
     "the mark of a pitched perspective camera."),
    ("light_floor", "light floor blob %", "max", LIGHT_FLOOR_MAX, True, True, "%.1f",
     "a light top face fills the lower half: the biggest light region (luma >= 0.28) is {v:.0f} % of the frame, "
     "the painting {p:.0f} %. No top faces except thin deck bands; decks 25-60 m away."),
    ("outer_columns", "outer value columns (x100)", "max", OUTER_COLUMNS_MAX, True, True, "%.1f",
     "the frame edges are too light: the outer thumbnail columns average luma {v:.2f}, the painting {p:.2f}."),
    ("warm", "warm amber %", "max", WARM_MAX, True, False, "%.1f",
     "too much warm light: {v:.1f} % of the frame is warm amber, the painting {p:.1f} %. "
     "Painted light: one focal point, small window strips, no pools or washes."),
    ("red_below_mid", "red in lower half %", "max", RED_LOW_MAX, True, False, "%.1f",
     "red below the horizon: {v:.0f} % of the lower half is red/maroon, the painting {p:.0f} %. Red belongs to the sky."),
    ("edge_cell_max", "brightest edge/bottom cell (x100)", "max", EDGE_CELL_MAX, False, True, "%.1f", ""),
    ("iqr", "luma IQR", "min", IQR_MIN, False, False, "%.3f", ""),
    ("median", "median luma", "range", MEDIAN_RANGE, False, False, "%.3f", ""),
    ("light_share", "light share (>=0.28) %", "range", (0.0, 100.0), False, False, "%.1f", ""),
    ("soft_ramps", "soft ramp pixels %", "range", SOFT_RAMPS_RANGE, False, False, "%.1f", ""),
    ("flat_laplacian", "flat-area Laplacian /255", "max", FLAT_LAPLACIAN_MAX, False, False, "%.2f", ""),
]


def load(path):
    im = Image.open(path).convert("RGB")
    if im.size != (sm.W, sm.H):
        im = im.resize((sm.W, sm.H), Image.LANCZOS)
    return im, np.asarray(im).astype(np.float64) / 255.0


def rule_text(rule, lim, fmt):
    if rule == "min":
        return ">= " + fmt % lim
    if rule == "max":
        return "<= " + fmt % lim
    return (fmt % lim[0]) + ".." + (fmt % lim[1])


def passes(rule, lim, v):
    if rule == "min":
        return v >= lim
    if rule == "max":
        return v <= lim
    return lim[0] <= v <= lim[1]


def severity(rule, lim, v, p):
    """How far past the limit, relative to the limit itself (ranks the reasons, worst first)."""
    if rule == "range":
        return 0.0
    return abs(v - lim) / max(abs(lim), 1e-6)


def evaluate(path, ref, overview):
    im, rgb = load(path)
    m, grid = sm.measure(rgb)
    rows, reasons, ok = [], [], True
    for key, label, rule, lim, gating, comp, fmt, why in METRICS:
        v, p = m[key], ref[key]
        good = passes(rule, lim, v)
        gates = gating and not (comp and overview)
        rows.append({"key": key, "label": label, "value": v, "painting": p, "rule": rule_text(rule, lim, fmt),
                     "pass": bool(good), "gating": gates, "composition": comp, "fmt": fmt})
        if not good and gates:
            ok = False
            reasons.append((severity(rule, lim, v, p), why.format(v=v / 100 if key == "outer_columns" else v,
                                                                     p=p / 100 if key == "outer_columns" else p)))
    reasons.sort(key=lambda t: -t[0])
    return {"path": path, "result": "PASS" if ok else "FAIL", "metrics": rows,
            "reasons": [r for _, r in reasons], "grid": grid.tolist()}, im


def print_report(res, overview):
    print("=" * 96)
    print(res["path"])
    print("  %-38s %10s %10s %12s  %s" % ("metric", "image", "painting", "allowed", "check"))
    for r in res["metrics"]:
        tag = ("PASS" if r["pass"] else "FAIL") if r["gating"] else ("advisory " + ("ok" if r["pass"] else "off"))
        label = r["label"] + (" [C]" if r["composition"] else "")
        print("  %-38s %10s %10s %12s  %s" % (label, r["fmt"] % r["value"], r["fmt"] % r["painting"], r["rule"], tag))
    print("  value map (mean luma x100, 8 x 5):")
    for row in res["grid"]:
        print("     " + " ".join("%3d" % round(100 * c) for c in row))
    print("  [C] composition metric: only meaningful for a composed gameplay view%s." %
          (" (--overview: reported, not gating)" if overview else "; pass --overview for debug overview frames"))
    print("RESULT: %s" % res["result"])
    if res["reasons"]:
        print("  what to change:")
        for r in res["reasons"]:
            print("   - " + r)


def font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def write_sheet(out, items, painting):
    tw, th = 836, 470
    f_big, f = font(22), font(16)
    blocks = []
    for res, im in items:
        lines = ["%s   %s" % (res["result"], os.path.basename(res["path"]))]
        fails = [r for r in res["metrics"] if r["gating"] and not r["pass"]]
        for r in fails:
            lines.append(("FAIL  " + r["label"], "%s   (painting %s, allowed %s)" % (
                r["fmt"] % r["value"], r["fmt"] % r["painting"], r["rule"])))
        for txt in res["reasons"][:4]:
            lines.append("  - " + (txt if len(txt) < 190 else txt[:187] + "..."))
        h = 40 + th + 14 + 22 * len(lines) + 16
        b = Image.new("RGB", (tw * 2 + 30, h), (12, 14, 16))
        d = ImageDraw.Draw(b)
        d.text((10, 8), "IMAGE", fill=(220, 200, 160), font=f)
        d.text((tw + 20, 8), "PAINTING  reference/concept.jpg", fill=(220, 200, 160), font=f)
        b.paste(im.resize((tw, th), Image.LANCZOS), (10, 34))
        b.paste(painting.resize((tw, th), Image.LANCZOS), (tw + 20, 34))
        y = 34 + th + 12
        for i, ln in enumerate(lines):
            col = (120, 220, 120) if res["result"] == "PASS" else (240, 110, 100)
            if isinstance(ln, tuple):
                d.text((10, y), ln[0], fill=(215, 215, 215), font=f)
                d.text((400, y), ln[1], fill=(215, 215, 215), font=f)
            else:
                d.text((10, y), ln, fill=col if i == 0 else (215, 215, 215), font=f_big if i == 0 else f)
            y += 26 if i == 0 else 22
        blocks.append(b)
    sheet = Image.new("RGB", (blocks[0].width, sum(b.height for b in blocks)), (12, 14, 16))
    y = 0
    for b in blocks:
        sheet.paste(b, (0, y))
        y += b.height
    sheet.save(out)


def main():
    ap = argparse.ArgumentParser(description="Form gate: flat layered art deco vs 3D render.")
    ap.add_argument("images", nargs="+")
    ap.add_argument("--json", action="store_true", help="print JSON instead of the tables")
    ap.add_argument("--sheet", help="write a side-by-side review sheet (PNG)")
    ap.add_argument("--overview", action="store_true", help="debug overview frame: composition metrics do not gate")
    a = ap.parse_args()
    if not os.path.exists(CONCEPT):
        print("ERROR: painting not found: %s" % CONCEPT, file=sys.stderr)
        return 1
    painting, prgb = load(CONCEPT)
    ref, _ = sm.measure(prgb)
    results, items, bad = [], [], False
    for path in a.images:
        try:
            res, im = evaluate(path, ref, a.overview)
        except (OSError, ValueError) as e:
            print("ERROR: cannot read %s: %s" % (path, e), file=sys.stderr)
            results.append({"path": path, "result": "ERROR", "error": str(e)})
            bad = True
            continue
        bad |= res["result"] != "PASS"
        results.append(res)
        items.append((res, im))
        if not a.json:
            print_report(res, a.overview)
    if a.sheet and items:
        write_sheet(a.sheet, items, painting)
        if not a.json:
            print("sheet: %s" % a.sheet)
    if a.json:
        for r in results:
            for m in r.get("metrics", []):
                m.pop("fmt", None)
        print(json.dumps({"painting": ref, "overview": a.overview, "images": results}, indent=1))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
