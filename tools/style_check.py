#!/usr/bin/env python3
"""Does a render share the concept painting's style? Quantitative palette / value check.

Compares RENDER against reference/concept.jpg:
  * value structure: share of pixels per luma band, median, share brighter than 0.4
  * color families: slate/teal, red/maroon (sky), warm amber, neutral, other
  * off-palette pixels: Lab distance to the nearest allowed color > 10 (the concept's own
    palette, plus, with --scene rooftops, the agreed extensions: snow tones and the
    super-red sky family), with the worst offending colors
Prints PASS / FAIL lines per check. Exit code 1 if any check fails.

usage: python tools/style_check.py RENDER.png [--scene rooftops] [--region u0,v0,u1,v1]
"""
import argparse
import os
import sys

import numpy as np
from PIL import Image

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONCEPT = os.path.join(PROJECT, "reference", "concept.jpg")

# warm accents of the concept (tiny in coverage, so add them explicitly)
WARM = ["#47280b", "#5e3a1c", "#74563e", "#8f5c2d", "#a16f4d", "#c58557", "#d88d49", "#dc8f49", "#f0b070", "#ffd7a0"]
# agreed extensions for the rooftops scene (snow at night under a red sky; the super-red sky)
ROOFTOPS_EXT = [
    # snow: cool teal-grey family, pinkish where the red sky lights the tops, amber under lamps
    "#2f3e45", "#3d4f57", "#4a5c63", "#5b6d74", "#6b7f86", "#7d8f95", "#8c9ea3", "#9daeb2", "#aab8bb", "#b9c4c5", "#c6cfcf",
    "#6e5f66", "#7d6a72", "#8d7880", "#9c8890", "#8a6a52", "#a37a5a", "#b88a62",
    # super-red sky and its clouds
    "#2a0f13", "#3a1418", "#4a1a20", "#5a1e24", "#6a2a30", "#7a2328", "#8a282c", "#9a2c2e", "#a9322f", "#b83a34", "#c4483a", "#cf5a40",
]


def srgb_to_lab(rgb: np.ndarray) -> np.ndarray:
    c = rgb.astype(np.float64)
    lin = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    m = np.array([[0.4124564, 0.3575761, 0.1804375], [0.2126729, 0.7151522, 0.0721750], [0.0193339, 0.1191920, 0.9503041]])
    xyz = lin @ m.T / np.array([0.95047, 1.0, 1.08883])
    f = np.where(xyz > 216 / 24389, np.cbrt(xyz), (24389 / 27 * xyz + 16) / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def hexes_to_rgb(hs):
    return np.array([[int(h[i:i + 2], 16) / 255.0 for i in (1, 3, 5)] for h in hs])


def families(rgb: np.ndarray) -> dict:
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx, mn = rgb.max(-1), rgb.min(-1)
    sat = (mx - mn) / np.maximum(mx, 1e-6)
    neutral = (mx - mn) < 0.035
    teal = ~neutral & (b >= r) & (g >= r - 0.01)
    red = ~neutral & (r > g + 0.04) & (r > b) & ((r - g) > 1.4 * np.maximum(g - b, 0))
    warm = ~neutral & ~red & (r > b + 0.04) & (g > b)
    other = ~(neutral | teal | red | warm)
    n = rgb[..., 0].size
    return {k: 100.0 * v.sum() / n for k, v in (("slate/teal", teal), ("red/maroon", red), ("warm amber", warm), ("neutral", neutral), ("other", other))}


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("render")
    ap.add_argument("--scene", default="city")
    ap.add_argument("--region", default="", help="u0,v0,u1,v1 to check only part of the frame")
    a = ap.parse_args()
    ren = np.asarray(Image.open(a.render).convert("RGB").resize((1672, 941))).astype(np.float64) / 255.0
    con = np.asarray(Image.open(CONCEPT).convert("RGB")).astype(np.float64) / 255.0
    if a.region:
        u0, v0, u1, v1 = [int(x) for x in a.region.split(",")]
        ren = ren[v0:v1, u0:u1]
    lw = np.array([0.2126, 0.7152, 0.0722])
    lr, lc = ren @ lw, con @ lw
    ok = True
    print("VALUES (share of pixels by sRGB luma)       render   concept")
    for lo, hi in [(0, .08), (.08, .15), (.15, .25), (.25, .4), (.4, .6), (.6, 1.01)]:
        print("  %.2f-%.2f                               %5.1f%%   %5.1f%%" % (lo, hi, 100 * ((lr >= lo) & (lr < hi)).mean(), 100 * ((lc >= lo) & (lc < hi)).mean()))
    med, bright = float(np.median(lr)), float(100 * (lr >= 0.4).mean())
    print("  median luma %.3f (concept %.3f), brighter than 0.4: %.1f%% (concept %.1f%%)" % (med, np.median(lc), bright, 100 * (lc >= 0.4).mean()))
    lim_bright = 12.0 if a.scene == "rooftops" else 4.0
    for name, good in (("median luma 0.10..0.22", 0.10 <= med <= 0.22), ("bright share <= %.0f%%" % lim_bright, bright <= lim_bright)):
        print("  %s %s" % ("PASS" if good else "FAIL", name))
        ok &= good
    fr, fc = families(ren), families(con)
    print("COLOR FAMILIES                              render   concept")
    for k in fr:
        print("  %-38s %5.1f%%   %5.1f%%" % (k, fr[k], fc[k]))
    warm_lim = 12.0
    good = fr["warm amber"] <= warm_lim
    print("  %s warm amber <= %.0f%% (warm is an accent, not a wash)" % ("PASS" if good else "FAIL", warm_lim))
    ok &= good
    if not a.region:  # whole frame: the city's teal must carry the image, red belongs to the sky
        for name, good in (("slate/teal >= 30% (architecture, haze and snow stay in the city's teal family)", fr["slate/teal"] >= 30.0),
                           ("red/maroon <= 60% (red belongs to the sky, not the buildings)", fr["red/maroon"] <= 60.0)):
            print("  %s %s" % ("PASS" if good else "FAIL", name))
            ok &= good
    # palette: the concept's own 40-color palette + warm accents (+ rooftops extensions)
    q = Image.open(CONCEPT).convert("RGB").quantize(colors=40, method=Image.Quantize.MEDIANCUT)
    pal = np.array(q.getpalette()[:120]).reshape(-1, 3) / 255.0
    allowed = np.concatenate([pal, hexes_to_rgb(WARM)] + ([hexes_to_rgb(ROOFTOPS_EXT)] if a.scene == "rooftops" else []))
    lab_al = srgb_to_lab(allowed)
    small = ren[::2, ::2].reshape(-1, 3)
    lab = srgb_to_lab(small)
    d = np.sqrt(((lab[:, None, :] - lab_al[None, :, :]) ** 2).sum(-1)).min(1)
    off = d > 10.0
    share = 100.0 * off.mean()
    print("PALETTE: %.1f%% of pixels are off-palette (Lab distance > 10 from every allowed color)" % share)
    if off.any():
        cols = (small[off] * 255).round().astype(int) // 8 * 8
        keys, counts = np.unique(cols, axis=0, return_counts=True)
        top = np.argsort(-counts)[:8]
        print("  worst offenders: " + ", ".join("#%02x%02x%02x (%.1f%%)" % (*keys[i], 100.0 * counts[i] / len(small)) for i in top))
    good = share <= 10.0
    print("  %s off-palette <= 10%%" % ("PASS" if good else "FAIL"))
    ok &= good
    print("RESULT: %s" % ("PASS" if ok else "FAIL"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
