#!/usr/bin/env python3
"""Assemble real junction renders; keep the reference and current camera clearly labelled."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

PROJECT = Path(__file__).resolve().parents[3]
OUT = PROJECT / "cornertest_b/captures/junction"


def font(size):
    return ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial.ttf", size)


def main():
    sweep = OUT / "sweep"
    frames = [Image.open(sweep / f"frame_{i:02d}.png").convert("RGB") for i in range(1, 10)]
    width, height, bar, gap = 668, 376, 46, 12
    sheet = Image.new("RGB", (width * 3 + gap * 2, (height + bar) * 3 + gap * 2), "#0e151b")
    draw = ImageDraw.Draw(sheet)
    for i, frame in enumerate(frames):
        x, y = (i % 3) * (width + gap), (i // 3) * (height + bar + gap)
        draw.text((x + 10, y + 10), f"{i + 1:02d}   Kamerastrecke {i / 8:.0%}", font=font(22), fill="#c8d1ce")
        sheet.paste(frame.resize((width, height), Image.Resampling.LANCZOS), (x, y + bar))
    sheet.save(OUT / "bildfolge.png")

    original = Image.open(PROJECT / "cornertest_b/captures/city_reference.png").convert("RGB")
    width, height = original.size
    comparison = Image.new("RGB", (width * 2 + 20, height + 84), "#0e151b")
    draw = ImageDraw.Draw(comparison)
    draw.text((20, 12), "Szene 1 — unveränderte Vorlage", font=font(28), fill="#c8d1ce")
    draw.text((width + 40, 12), "3D-Kreuzung — aktuelle Gehansicht", font=font(28), fill="#c8d1ce")
    draw.text((width + 40, 48), "Andere Kameraposition; Originaltreppe und Nahfassaden wiederverwendet", font=font(20), fill="#87a1ad")
    comparison.paste(original, (0, 84))
    comparison.paste(frames[0], (width + 20, 84))
    comparison.save(OUT / "vorlage_und_modell.png")
    print(OUT / "bildfolge.png")
    print(OUT / "vorlage_und_modell.png")


if __name__ == "__main__":
    main()
