#!/usr/bin/env python3
"""Contact sheet of the station hall's rail camera (station_hall/camera_rail.gd).

Renders the frame at walker progress s = 0, 0.25, 0.5, 0.75, 1 (game arg --rail=S: the walker
stands at that point of his walk, the camera where the rail then puts it) through
tools/shot.py, and composes one labeled sheet. The sixth cell is a plan of the hall with the
camera path, the view direction at each stop and the walker's line.

usage (from the repo root):
  python station_hall/tools/rail_sheet.py [--stage] [--out PNG] [--steps 0,0.25,0.5,0.75,1] [--only a,b]
                                    [--no-actors] [--extra=--foo ...] [--post "caption"]
                                    [--gif PATH --gif-frames 60]

--stage         the sheet of the SECOND move instead: the glide from the rail's end into the
                table stage (game arg --stage-blend=B at --rail=1), B = the steps. Add
                --extra=--sit-at=99 to have the detective seated, as he is when it happens.

--post CAPTION  also posts the sheet for the user (station_hall/tools/post.py, owner "camera").
--gif PATH      also renders the whole move as an animation (equal steps of s = the walker at
                constant speed), half size.
Default output: screenshots/station_hall_work/camera/rail_sheet.png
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
WORK = os.path.join(ROOT, "screenshots", "station_hall_work", "camera")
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
    cmd = [sys.executable, os.path.join(ROOT, "tools", "shot.py"), out, "--scene", "station_hall", "--timeout", "60"]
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
    """The camera envelope of station_hall/DESIGN.md (lens and rail), checked on the dumped poses."""
    lim = (("x", 0, 0.0, 36.0), ("y", 1, 4.0, 5.0), ("z", 2, 20.0, 34.0), ("yaw right", 3, -100.0, -60.0), ("pitch down", 4, 0.0, 5.0))
    ok = True
    for name, i, lo, hi in lim:
        vals = [p[2][i] for p in dump]
        good = min(vals) >= lo - 1e-3 and max(vals) <= hi + 1e-3
        ok = ok and good
        print("  %-10s %8.2f .. %8.2f   allowed %g .. %g   %s" % (name, min(vals), max(vals), lo, hi, "ok" if good else "OUTSIDE THE ENVELOPE"))
    yaw = [p[2][3] for p in dump]
    turns_back = any(b > a + 1e-3 for a, b in zip(yaw, yaw[1:]))
    print("  the view only ever turns left: %s" % ("NO, it swings back" if turns_back else "ok"))
    return ok and not turns_back


def plan(dump, stops, size=(CELL_W, CELL_H)):
    """Top view: x (east) to the right, north up the page (world z = -d)."""
    im = Image.new("RGB", size, (14, 19, 24))
    d = ImageDraw.Draw(im)
    z_near, z_far = 56.0, -26.0
    sc = (size[1] - 8) / (z_near - z_far)
    x_mid = -6.0
    x0, x1 = x_mid - size[0] * 0.5 / sc, x_mid + size[0] * 0.5 / sc

    def q(x, z):
        return (size[0] * 0.5 + (x - x_mid) * sc, size[1] - 4 - (z_near - z) * sc)

    def rect(xa, xb, da, db, col, w=1):
        d.rectangle([q(xa, -da)[0], q(0, -db)[1], q(xb, -da)[0], q(0, -da)[1]], outline=col, width=w)

    line = (70, 86, 98)
    rect(-36, 36, -51.5, -6.2, line)
    rect(-36, 36, 6.2, 22, line)
    d.text((q(-34, 0)[0], q(0, 46)[1]), "south platform", fill=line, font=font(11))
    d.text((q(-34, 0)[0], q(0, -16)[1]), "north platform", fill=line, font=font(11))
    for td in (-4, 4):
        d.line([q(x0, -td), q(x1, -td)], fill=(40, 52, 60))
    d.line([q(-36, -22), q(36, -22)], fill=(186, 110, 54), width=3)
    d.text((q(-2, 0)[0], q(0, -23)[1] - 14), "glass wall", fill=(186, 110, 54), font=font(11))
    d.line([q(-36, 51.5), q(36, 51.5)], fill=(160, 76, 61), width=2)
    d.text((q(-2, 0)[0], q(0, 52)[1] + 2), "colonnade", fill=(160, 76, 61), font=font(11))
    rect(-2, 1.6, -11.6, 11.6, (110, 120, 128))
    rect(1.6, 15, -11.6, -8, (110, 120, 128))
    rect(1.6, 15, 8, 11.6, (110, 120, 128))
    d.text((q(2, 0)[0], q(0, 0)[1] - 6), "footbridge", fill=(110, 120, 128), font=font(11))
    rect(-47, -21, -32, -20, (110, 120, 128))
    d.text((q(-46, 0)[0], q(0, 33)[1]), "MERIDIAN stair", fill=(110, 120, 128), font=font(11))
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
        for u in (0.0, W):
            a = yaw + math.atan((u - ppu) / f)
            d.line([c, (c[0] + math.sin(a) * 30 * sc, c[1] - math.cos(a) * 30 * sc)], fill=(60, 150, 160))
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
            print("no [rail] line in the log for s = %g (is station_hall/camera_rail.gd the rig?)" % s)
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
    d.text((x + 8, y + 6), "the rail from above (s = the walker's progress from his start to the MERIDIAN stair)", fill=INK, font=font(13))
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
        p = subprocess.run([sys.executable, os.path.join(ROOT, "station_hall", "tools", "post.py"), a.out, "camera", a.post, "--no-concept"],
                           capture_output=True, text=True, cwd=ROOT)
        print((p.stdout or "").strip() or (p.stderr or "").strip())
    return 0


if __name__ == "__main__":
    sys.exit(main())
