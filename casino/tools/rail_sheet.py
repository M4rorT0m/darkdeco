#!/usr/bin/env python3
"""Contact sheet of the casino's rail camera (casino/camera_rail.gd).

Renders the frame at walker progress s = 0, 0.25, 0.5, 0.75, 1 (game arg --rail=S: the walker
stands at that point of his walk, the camera where the rail then puts it) through
tools/shot.py, and composes one labeled sheet. The sixth cell is a plan of the hall with the
camera path, the view direction at each stop and the walker's line.

usage (from the repo root):
  python casino/tools/rail_sheet.py [--stage] [--out PNG] [--steps 0,0.25,0.5,0.75,1] [--only a,b]
                                    [--no-actors] [--extra=--foo ...] [--post "caption"]
                                    [--gif PATH --gif-frames 60]

--stage         the sheet of the SECOND move instead: the glide from the rail's end into the
                table stage (game arg --stage-blend=B at --rail=1), B = the steps. Add
                --extra=--sit-at=99 to have the detective seated, as he is when it happens.

--post CAPTION  also posts the sheet for the user (casino/tools/post.py, owner "camera").
--gif PATH      also renders the whole move as an animation (equal steps of s = the walker at
                constant speed), half size.
Default output: screenshots/casino_work/camera/rail_sheet.png
"""
import argparse
import math
import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WORK = os.path.join(ROOT, "screenshots", "casino_work", "camera")
W, H = 1672, 941
CELL_W, CELL_H = 836, 470
BAR = 26
BG = (10, 13, 16)
INK = (214, 168, 110)


def font(sz):
    try:
        return ImageFont.truetype("arial.ttf", sz)
    except Exception:
        return ImageFont.load_default()


def shot(out, extra, only="", no_actors=False, verbose=True):
    """Run tools/shot.py; returns its log."""
    cmd = [sys.executable, os.path.join(ROOT, "tools", "shot.py"), out, "--scene", "casino", "--timeout", "60"]
    if verbose:
        cmd.append("--verbose")
    if only:
        cmd += ["--only", only]
    if no_actors:
        cmd.append("--no-actors")
    cmd += ["--extra=" + e for e in extra]
    p = subprocess.run(cmd, capture_output=True, text=True, cwd=ROOT, encoding="utf-8", errors="replace")
    return (p.stdout or "") + (p.stderr or "")


def parse_pose(log, tag="[rail]"):
    """-> list of (s, e, [8 pose numbers], walker xyz or None) for every line with the tag."""
    out = []
    for line in log.splitlines():
        if not line.startswith(tag + " "):
            continue
        m = re.search(r"s=([-\d.]+) e=([-\d.]+)(?: stage=[-\d.]+)? pose=([-\d.,]+)(?: walker=([-\d.,]+))?", line)
        if m:
            w = [float(v) for v in m.group(4).split(",")] if m.group(4) else None
            out.append((float(m.group(1)), float(m.group(2)), [float(v) for v in m.group(3).split(",")], w))
    return out


def check_envelope(dump):
    """The camera envelope of casino/DESIGN.md section 4, checked on the dumped poses."""
    lim = (("x", 0, -8.0, 1.0), ("y", 1, 3.0, 5.2), ("z", 2, -41.0, 0.0), ("yaw right", 3, 0.0, 40.0), ("pitch down", 4, 0.0, 15.0))
    ok = True
    for name, i, lo, hi in lim:
        vals = [p[2][i] for p in dump]
        good = min(vals) >= lo - 1e-3 and max(vals) <= hi + 1e-3
        ok = ok and good
        print("  %-10s %8.2f .. %8.2f   allowed %g .. %g   %s" % (name, min(vals), max(vals), lo, hi, "ok" if good else "OUTSIDE THE ENVELOPE"))
    yaw = [p[2][3] for p in dump]
    turns_back = any(b < a - 1e-3 for a, b in zip(yaw, yaw[1:]))
    print("  the view only ever turns right: %s" % ("NO, it swings back" if turns_back else "ok"))
    return ok and not turns_back


def plan(dump, stops, size=(CELL_W, CELL_H)):
    """Top view: x to the right, depth up the page (the entry camera at the bottom)."""
    im = Image.new("RGB", size, (14, 19, 24))
    d = ImageDraw.Draw(im)
    z_near, z_far = 3.0, -68.0      # world z shown (bottom .. top of the cell)
    sc = (size[1] - 8) / (z_near - z_far)
    x_mid = -4.0                    # world x at the cell's center
    x0, x1 = x_mid - size[0] * 0.5 / sc, x_mid + size[0] * 0.5 / sc

    def q(x, z):
        return (size[0] * 0.5 + (x - x_mid) * sc, size[1] - 4 - (z_near - z) * sc)

    grid = (30, 40, 48)
    for z in range(0, -71, -10):
        d.line([q(x0, z), q(x1, z)], fill=grid)
        d.text((4, q(0, z)[1] - 12), "d %d" % -z, fill=(70, 86, 98), font=font(10))
    d.line([q(0, z_near), q(0, z_far)], fill=(44, 60, 70))
    # the hall's anchors (casino/regions/kit.gd)
    for r in (5.9, 5.45, 5.0):
        cx, cy = q(0, -48.8)
        d.ellipse([cx - r * sc, cy - r * sc, cx + r * sc, cy + r * sc], outline=(120, 86, 52))
    cx, cy = q(0, -48.8)
    d.ellipse([cx - 2.06 * sc, cy - 1.1 * sc, cx + 2.06 * sc, cy + 1.1 * sc], fill=(186, 110, 54))
    d.line([q(-12, -63.5), q(-6.74, -63.5)], fill=(90, 110, 124), width=3)
    d.line([q(6.89, -63.5), q(12, -63.5)], fill=(90, 110, 124), width=3)
    d.text((q(-6.5, -63.5)[0], q(0, -63.5)[1] - 14), "great arch", fill=(90, 110, 124), font=font(11))
    d.rectangle([q(-18, -58)[0], q(0, -58)[1], q(-9.6, -41)[0], q(0, -41)[1]], outline=(70, 86, 98))
    d.text((q(-17.5, -52)[0], q(0, -52)[1]), "stairs", fill=(70, 86, 98), font=font(11))
    d.rectangle([q(6, -38.8)[0], q(0, -38.8)[1], q(8.5, -37.8)[0], q(0, -37.8)[1]], outline=(70, 86, 98))
    d.text((q(9, -39.3)[0], q(0, -39.3)[1]), "slots", fill=(70, 86, 98), font=font(11))
    # walker line and camera path
    wl = [q(p[3][0], p[3][2]) for p in dump if p[3]]
    if len(wl) > 1:
        d.line(wl, fill=(150, 150, 150), width=1)
    cam = [q(p[2][0], p[2][2]) for p in dump]
    if len(cam) > 1:
        d.line(cam, fill=(240, 160, 80), width=3)
    for s, _e, pose, w in stops:
        c = q(pose[0], pose[2])
        yaw = math.radians(pose[3])
        f, ppu = pose[5], pose[6]
        # the frame's left and right edges on the ground
        for u, col in ((0.0, (60, 150, 160)), (W, (60, 150, 160))):
            a = yaw + math.atan((u - ppu) / f)
            d.line([c, (c[0] + math.sin(a) * 30 * sc, c[1] - math.cos(a) * 30 * sc)], fill=col)
        d.line([c, (c[0] + math.sin(yaw) * 9 * sc, c[1] - math.cos(yaw) * 9 * sc)], fill=(255, 220, 150), width=2)
        d.ellipse([c[0] - 4, c[1] - 4, c[0] + 4, c[1] + 4], fill=(255, 200, 110))
        d.text((c[0] + 7, c[1] - 6), "%.2f" % s, fill=(255, 220, 150), font=font(11))
        if w:
            p = q(w[0], w[2])
            d.ellipse([p[0] - 3, p[1] - 3, p[0] + 3, p[1] + 3], fill=(230, 230, 230))
    d.text((size[0] - 300, 6), "camera path (amber), its view axis and frame", fill=INK, font=font(11))
    d.text((size[0] - 300, 20), "edges at each stop; the walker (white)", fill=INK, font=font(11))
    return im


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=os.path.join(WORK, "rail_sheet.png"))
    ap.add_argument("--steps", default="0,0.25,0.5,0.75,1")
    ap.add_argument("--stage", action="store_true", help="the glide into the table stage instead of the rail")
    ap.add_argument("--only", default="")
    ap.add_argument("--no-actors", action="store_true")
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--jobs", type=int, default=3)
    ap.add_argument("--post", default="", help="caption: also post the sheet for the user")
    ap.add_argument("--gif", default="")
    ap.add_argument("--gif-frames", type=int, default=60)
    a = ap.parse_args()
    os.makedirs(WORK, exist_ok=True)
    steps = [float(v) for v in a.steps.split(",")]

    def render(job):
        i, s, dump = job
        path = os.path.join(WORK, ("stage_b%03d.png" if a.stage else "rail_s%03d.png") % round(s * 100))
        extra = (["--rail=1", "--stage-blend=%g" % s] if a.stage else ["--rail=%g" % s]) + (["--rail-dump=48"] if dump else []) + a.extra
        return path, shot(path, extra, a.only, a.no_actors)

    with ThreadPoolExecutor(a.jobs) as ex:
        res = list(ex.map(render, [(i, s, i == 0) for i, s in enumerate(steps)]))
    stops, dump, cells = [], [], []
    for (path, log), s in zip(res, steps):
        for l in log.splitlines():
            if "SCRIPT ERROR" in l or "Parse Error" in l:
                print(l)
        if not os.path.exists(path):
            print("render failed for s = %g:\n%s" % (s, "\n".join(log.splitlines()[-20:])))
            return 1
        pp = parse_pose(log)
        if not pp:
            print("no [rail] line in the log for s = %g (is casino/camera_rail.gd the rig?)" % s)
            return 1
        dump = dump or parse_pose(log, "[rail-dump]")
        walker = None
        for ds, _e, _p, w in dump:
            if abs(ds - s) < 1e-6:
                walker = w
        stops.append((s, pp[0][1], pp[0][2], walker))
        cells.append((path, s, pp[0][2]))

    n = len(cells) + 1
    cols = 2
    rows = (n + cols - 1) // cols
    sheet = Image.new("RGB", (cols * CELL_W, rows * (CELL_H + BAR)), BG)
    d = ImageDraw.Draw(sheet)
    for i, (path, s, pose) in enumerate(cells):
        x, y = (i % cols) * CELL_W, (i // cols) * (CELL_H + BAR)
        im = Image.open(path).convert("RGB").resize((CELL_W, CELL_H), Image.LANCZOS)
        sheet.paste(im, (x, y + BAR))
        d.text((x + 8, y + 6), "%s = %.2f    cam (%.1f, %.1f, %.1f)   yaw %.1f   pitch %.1f   f %d   pp (%d, %d)" % (
            "table stage" if a.stage else "s", s, pose[0], pose[1], pose[2], pose[3], pose[4], round(pose[5]), round(pose[6]), round(pose[7])), fill=INK, font=font(13))
    i = len(cells)
    x, y = (i % cols) * CELL_W, (i // cols) * (CELL_H + BAR)
    sheet.paste(plan(dump, stops), (x, y + BAR))
    d.text((x + 8, y + 6), "the rail from above (s = the walker's progress from his start to the dais)", fill=INK, font=font(13))
    if a.out == os.path.join(WORK, "rail_sheet.png") and a.stage:
        a.out = os.path.join(WORK, "stage_sheet.png")
    sheet.save(a.out)
    print("camera envelope along the rail (%d samples):" % len(dump))
    check_envelope(dump)
    print(a.out)

    if a.gif:
        n_f = max(a.gif_frames, 2)

        def frame(k):
            s = k / (n_f - 1)
            path = os.path.join(WORK, "gif", "f%03d.png" % k)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            shot(path, ["--rail=%g" % s] + a.extra, a.only, a.no_actors, verbose=False)
            return path
        with ThreadPoolExecutor(a.jobs) as ex:
            paths = list(ex.map(frame, range(n_f)))
        frames = [Image.open(p).convert("RGB").resize((CELL_W, CELL_H), Image.LANCZOS) for p in paths if os.path.exists(p)]
        if frames:
            # hold the first and the last frame for a moment
            seq = [frames[0]] * 6 + frames + [frames[-1]] * 10
            seq[0].save(a.gif, save_all=True, append_images=seq[1:], duration=110, loop=0)
            print(a.gif)

    if a.post:
        p = subprocess.run([sys.executable, os.path.join(ROOT, "casino", "tools", "post.py"), a.out, "camera", a.post, "--no-concept"],
                           capture_output=True, text=True, cwd=ROOT)
        print((p.stdout or "").strip() or (p.stderr or "").strip())
    return 0


if __name__ == "__main__":
    sys.exit(main())
