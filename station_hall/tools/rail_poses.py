#!/usr/bin/env python3
"""Candidate sheet for camera poses of the casino: renders a list of poses through
tools/shot.py and composes them into one labeled sheet, next to a reference image.

usage (from the repo root):
  python station_hall/tools/rail_poses.py --ref station_hall/reference/concept_table.png
         --pose "label|POSE|caption" [--pose ...] [--mock-foreground LABEL]
         [--out PNG] [--extra=--foo ...] [--post "caption"]

POSE is what --pose= of station_hall/camera_rail.gd takes: entry, mid, end, table or the 8 numbers
x,y,z,yaw,pitch,f,ppu,ppv. Every render gets --rail=1 (the walker at the dais).

--mock-foreground LABEL  adds a cell: the render of LABEL with a PAINT-OVER of the foreground
                         of the second concept (dark pillars on the left, a diagonal
                         balustrade low on the left). It is a 2D sketch on top of the render,
                         drawn here with PIL, NOT geometry in the game: a proposal to look at.
Default output: screenshots/station_hall_work/camera/pose_sheet.png
"""
import argparse
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WORK = os.path.join(ROOT, "screenshots", "station_hall_work", "camera")
CELL_W, CELL_H, BAR = 836, 470, 44
BG, INK, INK2 = (10, 13, 16), (214, 168, 110), (150, 150, 150)

# The proposed foreground in frame px (1672 x 941), read off station_hall/reference/concept_table.png:
# four dark piers (left edge, right edge) and a balustrade whose rail runs from the left edge
# at row 600 down to the bottom edge at column 1010.
MOCK_PIERS = [(0, 128), (232, 304), (398, 482), (560, 616)]
MOCK_RAIL = ((0, 600), (1010, 941))
MOCK_DARK = (17, 12, 11)
MOCK_FACE = (27, 18, 15)
MOCK_RIM = (88, 45, 28)


def font(sz):
    try:
        return ImageFont.truetype("arial.ttf", sz)
    except Exception:
        return ImageFont.load_default()


def mock_foreground(im):
    """Paint the proposed foreground over a 1672 x 941 render (a sketch, not geometry)."""
    im = im.copy()
    d = ImageDraw.Draw(im)
    (x0, y0), (x1, y1) = MOCK_RAIL
    slope = (y1 - y0) / float(x1 - x0)

    def rail_y(x):
        return y0 + (x - x0) * slope

    # piers: from the top of the frame down behind the balustrade, a warm rim on their right
    for a, b in MOCK_PIERS:
        d.polygon([(a, 0), (b, 0), (b, rail_y(b) + 40), (a, rail_y(a) + 40)], fill=MOCK_DARK)
        d.rectangle([a + (b - a) * 0.62, 0, b - 4, rail_y(a)], fill=MOCK_FACE)
        d.line([(b - 2, 0), (b - 2, rail_y(b))], fill=MOCK_RIM, width=3)
    # balustrade: the rail (a band along the diagonal), balusters under it, a closed base
    band = 46
    d.polygon([(x0, y0), (x1 + 80, rail_y(x1 + 80)), (x1 + 80, rail_y(x1 + 80) + band), (x0, y0 + band)], fill=MOCK_DARK)
    d.line([(x0, y0 + 2), (x1 + 80, rail_y(x1 + 80) + 2)], fill=MOCK_RIM, width=4)
    x = 26
    while x < x1:
        top = rail_y(x) + band - 2
        d.polygon([(x, top), (x + 34, top + 34 * slope), (x + 34, 941), (x, 941)], fill=MOCK_DARK)
        d.line([(x + 33, top + 34 * slope), (x + 33, 941)], fill=MOCK_FACE, width=2)
        x += 82
    d.polygon([(0, y0 + 250), (x1, 941 + 200), (0, 941 + 200)], fill=MOCK_DARK)
    return im


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ref", default="")
    ap.add_argument("--ref-label", default="CONCEPT")
    ap.add_argument("--pose", action="append", default=[], help='"label|POSE|caption"')
    ap.add_argument("--mock-foreground", default="")
    ap.add_argument("--out", default=os.path.join(WORK, "pose_sheet.png"))
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--jobs", type=int, default=3)
    ap.add_argument("--post", default="")
    a = ap.parse_args()
    os.makedirs(WORK, exist_ok=True)
    poses = []
    for item in a.pose:
        parts = item.split("|")
        poses.append((parts[0], parts[1], parts[2] if len(parts) > 2 else ""))

    def render(job):
        label, pose, _cap = job
        path = os.path.join(WORK, "pose_%s.png" % "".join(c if c.isalnum() else "_" for c in label))
        cmd = [sys.executable, os.path.join(ROOT, "tools", "shot.py"), path, "--scene", "station_hall", "--timeout", "60",
               "--extra=--rail=1", "--extra=--pose=" + pose] + ["--extra=" + e for e in a.extra]
        p = subprocess.run(cmd, capture_output=True, text=True, cwd=ROOT, encoding="utf-8", errors="replace")
        for l in (p.stdout or "").splitlines():
            if "SCRIPT ERROR" in l or "Parse Error" in l:
                print(l)
        return path

    with ThreadPoolExecutor(a.jobs) as ex:
        paths = list(ex.map(render, poses))
    cells = []
    if a.ref:
        cells.append((a.ref_label, "", Image.open(os.path.join(ROOT, a.ref)).convert("RGB")))
    for (label, pose, cap), path in zip(poses, paths):
        if not os.path.exists(path):
            print("render failed:", label)
            return 1
        im = Image.open(path).convert("RGB")
        cells.append((label, cap, im))
        if label == a.mock_foreground:
            cells.append((label + " + PAINT-OVER (a sketch on the render, not built)",
                          "the foreground of the concept as it would have to be added: piers and a balustrade close to the camera", mock_foreground(im)))
    cols = 2
    rows = (len(cells) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * CELL_W, rows * (CELL_H + BAR)), BG)
    d = ImageDraw.Draw(sheet)
    for i, (label, cap, im) in enumerate(cells):
        x, y = (i % cols) * CELL_W, (i // cols) * (CELL_H + BAR)
        sheet.paste(im.resize((CELL_W, CELL_H), Image.LANCZOS), (x, y + BAR))
        d.text((x + 8, y + 5), label, fill=INK, font=font(14))
        d.text((x + 8, y + 24), cap, fill=INK2, font=font(12))
    sheet.save(a.out)
    print(a.out)
    if a.post:
        p = subprocess.run([sys.executable, os.path.join(ROOT, "station_hall", "tools", "post.py"), a.out, "camera", a.post, "--no-concept"],
                           capture_output=True, text=True, cwd=ROOT)
        print((p.stdout or "").strip() or (p.stderr or "").strip())
    return 0


if __name__ == "__main__":
    sys.exit(main())
