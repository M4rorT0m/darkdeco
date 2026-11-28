#!/usr/bin/env python3
"""Compare a render with the concept art.

usage:
  python tools/compare.py SHOT.png --out DIR [--region x0,y0,x1,y1] [--zoom Z]
                                   [--cell 100] [--worst 12] [--label NAME]

Writes into DIR:
  sbs.png          concept (left) | render (right), full frame at half scale
  diff.png         |concept - render| * 3 at half scale (bright = mismatch)
  edges.png        render with the concept's edges drawn on top in cyan (alignment check)
  region_sbs.png   (with --region) zoomed concept crop above, render crop below, px grid
  region_edges.png (with --region) zoomed render crop with concept edges in cyan
Prints mean absolute error (0..255) overall / in region and the worst grid cells with
their mean colors (concept vs render) so you can see if an area is too dark/bright/hued.
"""
import argparse
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# another scene's concept: set DECO_CONCEPT (e.g. casino/reference/concept.png)
CONCEPT = os.environ.get("DECO_CONCEPT") or os.path.join(ROOT, "reference", "concept.jpg")


def font(sz=12):
    try:
        return ImageFont.truetype("arial.ttf", sz)
    except Exception:
        return ImageFont.load_default()


def hexc(m):
    return "#%02x%02x%02x" % tuple(int(round(max(0, min(255, c)))) for c in m)


def grid(im, x0, y0, scale, step=50):
    d = ImageDraw.Draw(im, "RGBA")
    W, H = im.size
    f = font(11)
    gx = (x0 // step + 1) * step
    while (gx - x0) * scale < W:
        X = (gx - x0) * scale
        major = gx % 100 == 0
        d.line([(X, 0), (X, H)], fill=(0, 255, 255, 90 if major else 35))
        if major:
            d.text((X + 2, 2), str(gx), fill=(0, 255, 255, 230), font=f)
        gx += step
    gy = (y0 // step + 1) * step
    while (gy - y0) * scale < H:
        Y = (gy - y0) * scale
        major = gy % 100 == 0
        d.line([(0, Y), (W, Y)], fill=(255, 255, 0, 90 if major else 35))
        if major:
            d.text((2, Y + 2), str(gy), fill=(255, 255, 0, 230), font=f)
        gy += step
    return im


def edges_of(img):
    e = img.convert("L").filter(ImageFilter.FIND_EDGES)
    a = np.asarray(e).astype(np.float32)
    return a


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("shot")
    ap.add_argument("--out", required=True)
    ap.add_argument("--region", default="")
    ap.add_argument("--zoom", type=float, default=2.0)
    ap.add_argument("--cell", type=int, default=100)
    ap.add_argument("--worst", type=int, default=12)
    ap.add_argument("--label", default="")
    a = ap.parse_args()

    os.makedirs(a.out, exist_ok=True)
    cim = Image.open(CONCEPT).convert("RGB")
    rim = Image.open(a.shot).convert("RGB")
    if rim.size != cim.size:
        rim = rim.resize(cim.size, Image.LANCZOS)
    W, H = cim.size
    c = np.asarray(cim).astype(np.float32)
    r = np.asarray(rim).astype(np.float32)
    diff = np.abs(c - r)
    mae = diff.mean()

    # full-frame products (half scale)
    hw, hh = W // 2, H // 2
    sbs = Image.new("RGB", (hw * 2 + 6, hh), (255, 255, 255))
    sbs.paste(cim.resize((hw, hh), Image.LANCZOS), (0, 0))
    sbs.paste(rim.resize((hw, hh), Image.LANCZOS), (hw + 6, 0))
    d = ImageDraw.Draw(sbs)
    d.text((6, 4), "CONCEPT", fill=(255, 255, 0), font=font(14))
    d.text((hw + 12, 4), "RENDER " + a.label, fill=(255, 255, 0), font=font(14))
    sbs.save(os.path.join(a.out, "sbs.png"))

    dimg = Image.fromarray(np.clip(diff * 3.0, 0, 255).astype(np.uint8)).resize((hw, hh), Image.LANCZOS)
    grid(dimg, 0, 0, 0.5, 100)
    dimg.save(os.path.join(a.out, "diff.png"))

    ce = edges_of(cim)
    mask = ce > 18
    over = np.asarray(rim).copy()
    over[mask] = (0.35 * over[mask] + 0.65 * np.array([0, 255, 255])).astype(np.uint8)
    Image.fromarray(over).save(os.path.join(a.out, "edges.png"))

    print(f"MAE full frame: {mae:.2f}  (0=identical, per channel 0..255)")
    print(f"mean color concept {hexc(c.reshape(-1,3).mean(0))}  render {hexc(r.reshape(-1,3).mean(0))}")

    # grid cells
    cell = a.cell
    rows = []
    for y0 in range(0, H, cell):
        for x0 in range(0, W, cell):
            x1, y1 = min(W, x0 + cell), min(H, y0 + cell)
            cd = diff[y0:y1, x0:x1].mean()
            cm = c[y0:y1, x0:x1].reshape(-1, 3).mean(0)
            rm = r[y0:y1, x0:x1].reshape(-1, 3).mean(0)
            rows.append((cd, x0, y0, x1, y1, cm, rm))

    if a.region:
        x0, y0, x1, y1 = [int(v) for v in a.region.split(",")]
        x0, y0 = max(0, x0), max(0, y0)
        x1, y1 = min(W, x1), min(H, y1)
        rd = diff[y0:y1, x0:x1].mean()
        cm = c[y0:y1, x0:x1].reshape(-1, 3).mean(0)
        rm = r[y0:y1, x0:x1].reshape(-1, 3).mean(0)
        print(f"MAE region {x0},{y0},{x1},{y1}: {rd:.2f}   mean concept {hexc(cm)} render {hexc(rm)}")
        z = a.zoom
        cw, chh = int((x1 - x0) * z), int((y1 - y0) * z)
        cc = grid(cim.crop((x0, y0, x1, y1)).resize((cw, chh), Image.LANCZOS), x0, y0, z)
        rc = grid(rim.crop((x0, y0, x1, y1)).resize((cw, chh), Image.LANCZOS), x0, y0, z)
        vertical = cw >= chh
        if vertical:
            out = Image.new("RGB", (cw, chh * 2 + 6), (255, 255, 255))
            out.paste(cc, (0, 0))
            out.paste(rc, (0, chh + 6))
        else:
            out = Image.new("RGB", (cw * 2 + 6, chh), (255, 255, 255))
            out.paste(cc, (0, 0))
            out.paste(rc, (cw + 6, 0))
        dd = ImageDraw.Draw(out)
        dd.text((4, 14), "CONCEPT", fill=(255, 80, 80), font=font(13))
        dd.text((4 if vertical else cw + 10, (chh + 20) if vertical else 14), "RENDER", fill=(255, 80, 80), font=font(13))
        out.save(os.path.join(a.out, "region_sbs.png"))
        ro = np.asarray(rim.crop((x0, y0, x1, y1))).copy()
        m2 = mask[y0:y1, x0:x1]
        ro[m2] = (0.35 * ro[m2] + 0.65 * np.array([0, 255, 255])).astype(np.uint8)
        Image.fromarray(ro).resize((cw, chh), Image.NEAREST).save(os.path.join(a.out, "region_edges.png"))
        rows = [row for row in rows if row[1] < x1 and row[3] > x0 and row[2] < y1 and row[4] > y0]

    rows.sort(key=lambda t: -t[0])
    print(f"worst {cell}px cells (mae, rect, concept mean -> render mean):")
    for cd, x0, y0, x1, y1, cm, rm in rows[: a.worst]:
        lum_c = cm.mean()
        lum_r = rm.mean()
        hint = "too bright" if lum_r > lum_c + 6 else ("too dark" if lum_r < lum_c - 6 else "hue/detail")
        print(f"  {cd:6.2f}  [{x0:4d},{y0:3d},{x1:4d},{y1:3d}]  {hexc(cm)} -> {hexc(rm)}  ({hint})")
    print("outputs:", os.path.abspath(a.out))


if __name__ == "__main__":
    main()
