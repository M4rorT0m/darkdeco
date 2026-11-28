import sys
from PIL import Image, ImageDraw, ImageFont
# usage: gridcrop.py src out x0 y0 x1 y1 scale [grid]
src, out = sys.argv[1], sys.argv[2]
x0, y0, x1, y1 = map(int, sys.argv[3:7])
scale = float(sys.argv[7])
grid = int(sys.argv[8]) if len(sys.argv) > 8 else 20
im = Image.open(src).convert("RGB").crop((x0, y0, x1, y1))
W, H = int((x1 - x0) * scale), int((y1 - y0) * scale)
im = im.resize((W, H), Image.LANCZOS)
d = ImageDraw.Draw(im, "RGBA")
try:
    font = ImageFont.truetype("arial.ttf", 12)
except Exception:
    font = ImageFont.load_default()
for gx in range((x0 // grid + 1) * grid, x1, grid):
    X = (gx - x0) * scale
    major = gx % 100 == 0
    d.line([(X, 0), (X, H)], fill=(0, 255, 255, 110 if major else 45), width=1)
    if major:
        d.text((X + 2, 2), str(gx), fill=(0, 255, 255, 255), font=font)
for gy in range((y0 // grid + 1) * grid, y1, grid):
    Y = (gy - y0) * scale
    major = gy % 100 == 0
    d.line([(0, Y), (W, Y)], fill=(255, 255, 0, 110 if major else 45), width=1)
    if major:
        d.text((2, Y + 2), str(gy), fill=(255, 255, 0, 255), font=font)
im.save(out)
print(out, im.size)
