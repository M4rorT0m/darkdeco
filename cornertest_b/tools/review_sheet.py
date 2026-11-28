#!/usr/bin/env python3
"""Compose the nine real captures and pixel-exact city/start comparison for review."""
from pathlib import Path
import json
import math
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "cornertest_b/captures"
SWEEP = OUT / "sweep"


def font(size):
    for name in ["/System/Library/Fonts/Supplemental/Arial.ttf", "DejaVuSans.ttf"]:
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default(size=size)


def main():
    frames = [Image.open(SWEEP / f"frame_{i:02d}.png").convert("RGB") for i in range(1, 10)]
    city = Image.open(OUT / "city_reference.png").convert("RGB")
    delta = np.abs(np.asarray(city, dtype=np.int16) - np.asarray(frames[0], dtype=np.int16))
    changed = int((delta.max(axis=2) > 0).sum())
    start = {"size": list(city.size), "different_pixels": changed,
             "max_channel_difference": int(delta.max()), "mean_absolute_difference": float(delta.mean())}
    (OUT / "start_comparison.json").write_text(json.dumps(start, indent=2) + "\n")
    width, height = city.size
    comparison = Image.new("RGB", (width * 2 + 24, height + 74), "#0e151b")
    draw = ImageDraw.Draw(comparison)
    draw.text((24, 18), "CITY — unverändert", fill="#ddd4c3", font=font(28))
    draw.text((width + 48, 18), f"CORNERSPIKE B — Start · {changed} abweichende Pixel", fill="#ddd4c3", font=font(28))
    comparison.paste(city, (0, 74)); comparison.paste(frames[0], (width + 24, 74))
    comparison.save(OUT / "startvergleich.png")

    captions = ["Originaler Start", "Am Laufsteg", "Zur Treppenanlage", "Kamera beginnt zu drehen",
                "Am schmalen Treppenfuß", "Die hintere Ecke", "Hinter dem Gebäude",
                "Neues Stück Stadt", "Ende der Kamerafahrt"]
    tile_w, tile_h, label_h, gap = 836, 470, 62, 16
    sheet = Image.new("RGB", (tile_w * 3 + gap * 2, (tile_h + label_h) * 3 + gap * 2), "#0e151b")
    draw = ImageDraw.Draw(sheet)
    for i, frame in enumerate(frames):
        x = (i % 3) * (tile_w + gap)
        y = (i // 3) * (tile_h + label_h + gap)
        draw.text((x + 12, y + 8), f"{i+1:02d}  {captions[i]}", fill="#ddd4c3", font=font(24))
        draw.text((x + 12, y + 36), f"Wegfortschritt {i / 8:.1%}", fill="#7f9da6", font=font(17))
        sheet.paste(frame.resize((tile_w, tile_h), Image.Resampling.LANCZOS), (x, y + label_h))
    sheet.save(OUT / "bildfolge.png")

    checks = []
    for i in range(1, 10):
        result = subprocess.run([sys.executable, str(ROOT / "tools/style_check.py"),
                                 str(SWEEP / f"frame_{i:02d}.png"), "--scene", "city"],
                                text=True, capture_output=True)
        (SWEEP / f"frame_{i:02d}.style.txt").write_text(result.stdout + result.stderr)
        checks.append({"frame": i, "passed": result.returncode == 0,
                       "failures": [s for s in result.stdout.splitlines() if "FAIL" in s]})
    (OUT / "style_report.json").write_text(json.dumps(checks, indent=2) + "\n")
    print(json.dumps({"start": start, "style": checks}, indent=2))
    if changed:
        raise SystemExit("Start does not match city exactly")


if __name__ == "__main__":
    main()
