#!/usr/bin/env python3
"""Render the Mail Yard blockout's standard frames (and the inside check), or one territory's set.

usage:
  python mailyard/tools/views.py [--only 01_overview_se,07_top] [--inside-check]
                                 [--layer-gap 80] [--depth 450] [--size 1672x941]
  python mailyard/tools/views.py --set hall [--only far,interior] [--solo] [--inside-check]
  python mailyard/tools/views.py --set all          (every territory's set, one after the other)

Territory sets (--set base | hall | airyard | sheds | hq | tubes): 3..5 frames each (far, mid, close
at eye height, interior where there is one) into screenshots/mailyard/<set>/<frame>.png, style lens
unless the subject cannot fit (then --free). --solo shows only the sky and that territory
(--only=env,<set>); without it the whole yard is built round it. With --set, --inside-check renders
every frame of the set again with the back faces magenta (<frame>_inside.png) and counts them.

Modelled on powerplant/tools/views.py. On Windows every frame goes through tools/shot.py (hidden
desktop); elsewhere Godot runs directly from the GODOT environment variable (untested).
Frames land in screenshots/mailyard/<name>.png. --inside-check renders 01_overview_se with the
back faces painted magenta into 08_inside_check.png and counts the magenta pixels.
"""
import argparse
import math
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SCENE = os.path.basename(os.path.dirname(HERE))   # "mailyard"
SHOT = os.path.join(ROOT, "tools", "shot.py")

EYE = 1.7
LAYER_STEPS = [1.0, 0.8, 1.25, 0.9, 1.2, 0.85, 1.1]   # = openworld/plan.gd
W, F, U0 = 1672.0, 1000.0, 530.0                     # = scripts/builder.gd

# = mailyard/plan.gd (only used to aim the cameras)
EAST_WALL_X = 585.0
PAD = (480.0, -20.0)
PAD_H = 0.5
HQ = (380.0, 230.0)
HALL = (-525.0, 95.0, -20.0, 180.0)
LANE_X = -185.0            # the crate lane in front of the hall door / pier at x -185
CRATE_D1 = -50.0


def layer_y(i, gap):
    return sum(LAYER_STEPS[:i]) * gap


def pose_for(target, yaw, dist, pitch=0.0, centre=True):
    """Camera pose looking at target (x, y, d) from dist metres along yaw (deg right of north);
    slides sideways so the target sits mid-frame (the style lens' principal point is at U0)."""
    tx, ty, td = target
    a = math.radians(yaw)
    fx, fz = math.sin(a), -math.cos(a)
    rx, rz = math.cos(a), math.sin(a)
    side = (W * 0.5 - U0) * dist / F if centre else 0.0
    x = tx - fx * dist - rx * side
    z = -td - fz * dist - rz * side
    return (x, ty, z, yaw, pitch)


def views(gap, depth):
    """[(name, pose, label, extra game args)]: pose = (x, y, z, yaw deg right of north, pitch deg down)."""
    L2 = layer_y(1, gap)
    L4 = layer_y(3, gap)
    ov = pose_for((100.0, 0.0, 30.0), -45, 1500)
    overview = (ov[0], L2 + 750.0, ov[2], -45, 24)
    yaw_hq = math.degrees(math.atan2(HQ[0] - PAD[0], HQ[1] - PAD[1]))
    far = pose_for((0.0, 0.0, 60.0), -90, EAST_WALL_X + 2500.0)
    return [
        ("01_overview_se", overview, "whole complex from high south-east", []),
        ("02_air_approach", (-255.0, L2 + 30.0, 1000.0, 0, -2), "from the south between the beacon pylons", []),
        ("03_gate_court", (PAD[0], L2 + PAD_H + 4.0, -PAD[1], yaw_hq, -27), "on the visitor pad, looking at the HQ (free lens, tilted up)", ["--free"]),
        ("04_inside_hall", (HALL[1] - 30.0, L2 + 20.0, -80.0, -90, -8), "inside the Great Depot Hall, looking west", []),
        ("05_crate_yard", (LANE_X, L2 + EYE, -(CRATE_D1 + 5.0), 180, -10), "in a crate lane looking at a pier and its crane", []),
        ("06_from_city_distance", (far[0], L4 + EYE, far[2], -90, 0), "2,500 m east of the east wall at L4, city haze on", ["--tw-fog=1"]),
        ("09_tube_exchange", (560.0, L2 + 650.0, 120.0, -18, 45), "from high above the gate court, looking north at the Tube Exchange (free lens)", ["--free"]),
        ("07_top", (150.0, L2 + 1100.0, -30.0, 0, 88), "from straight above (free lens)", ["--free"]),
    ]


def sets(gap, depth):
    """{territory: [(frame, pose, label, extra)]} (regions/<territory>.gd, plan.gd TERRITORIES)."""
    L2 = layer_y(1, gap)
    L3 = layer_y(2, gap)
    e = L2 + EYE

    def at(target, yaw, dist, y, pitch):
        p = pose_for(target, yaw, dist)
        return (p[0], y, p[2], yaw, pitch)

    return {
        "base": [
            ("far", at((0.0, 0.0, 160.0), 40, 2400.0, L2 + 60.0, 4), "the deck, plinth and wall ring from the south-west", []),
            ("mid", at((-585.0, 0.0, -180.0), 40, 650.0, L2 - 120.0, -12), "the SW corner pylon and the plinth steps from below the deck", []),
            ("close", (-530.0, e, -475.0, 90, -6), "on the deck along the inside of the north wall, looking east", []),
            ("gate", (500.0, e, 110.0, 90, -6), "at the rail gate in the east wall, looking out", []),
        ],
        "hall": [
            ("far", at((-215.0, 0.0, 80.0), -20, 1300.0, L2 + 60.0, 4), "the Great Depot Hall from the south over the air yard", []),
            ("mid", at((-215.0, 0.0, 80.0), 25, 520.0, L2 + 50.0, 4), "the south front with its doors", []),
            ("close", (-185.0, e, 45.0, 0, -14), "at eye height in front of the door at x -185", []),
            ("interior", (HALL[1] - 30.0, L2 + 20.0, -80.0, -90, -8), "inside, looking west (as 04)", []),
            ("interior_eye", (HALL[0] + 30.0, e, -80.0, 90, -10), "inside at eye height, looking east", []),
        ],
        "airyard": [
            ("far", (-185.0, L2 + 40.0, 1800.0, 0, 0), "the finger piers and beacons from far south", []),
            ("mid", at((-185.0, 0.0, -300.0), -40, 650.0, L2 + 80.0, 8), "piers, cranes and beacons from the south-east", []),
            ("close", (-325.0, e, 390.0, 0, -10), "on finger pier 2 at eye height, looking north at its crane", []),
            ("crates", (LANE_X, e, -(CRATE_D1 + 5.0), 180, -10), "in a crate lane looking at a pier and its crane (as 05)", []),
        ],
        "sheds": [
            ("far", at((-130.0, 0.0, 360.0), 180, 1500.0, L2 + 120.0, 6), "sheds, spine and roost from the north", []),
            ("mid", at((-200.0, 0.0, 300.0), 150, 600.0, L2 + 100.0, 8), "the spine over the sheds from the north-west", []),
            ("close", (-437.0, e, -475.0, 180, -12), "between sheds S1 and S2 at eye height, looking south at the spine", []),
            ("towers", (195.0, e, -40.0, 0, -20), "between the sorting towers at eye height, looking north", []),
        ],
        "hq": [
            ("far", at((430.0, 0.0, 120.0), -90, 1500.0, L2 + 150.0, 6), "HQ, gatehouse and customs from the east", []),
            ("mid", at((420.0, 0.0, 150.0), -45, 650.0, L2 + 100.0, 8), "the gate court and the HQ from the south-east", []),
            ("close", (PAD[0], L2 + PAD_H + 4.0, -PAD[1], math.degrees(math.atan2(HQ[0] - PAD[0], HQ[1] - PAD[1])), -27),
             "on the visitor pad, looking at the HQ (free lens, as 03)", ["--free"]),
            ("gate", (EAST_WALL_X + 200.0, e, -30.0, -90, -10), "on the gate bridge at eye height, looking west at the gatehouse", []),
        ],
        "tubes": [
            ("far", at((350.0, 0.0, 250.0), 210, 1600.0, L2 + 400.0, 15), "exchange and trunks from high north-north-east", []),
            ("mid", at((350.0, 0.0, 405.0), 200, 520.0, L3 + 60.0, 8), "the Tube Exchange and the trunks leaving it, from the north", []),
            ("close", (470.0, e, 40.0, 0, -22), "in the gate court under trunk A at eye height, looking north", []),
            ("rail", (135.0, L2 + 3.0, 124.0, 90, -3), "on the rail head looking east down the track to the gate", []),
        ],
    }


def magenta(path):
    import numpy as np
    from PIL import Image
    rgb = np.asarray(Image.open(path).convert("RGB")).astype(int)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return int(((r > 200) & (g < 70) & (b > 200)).sum())


def render(out, pose, extra=(), size="1672x941", gap=80.0, depth=450.0):
    if os.path.exists(out):
        os.remove(out)
    game = ["--pose=%s" % ",".join("%.2f" % v for v in pose),
            "--ow-layer_gap=%g" % gap, "--ow-depth=%g" % depth] + list(extra)
    if sys.platform == "win32":
        cmd = [sys.executable, SHOT, out, "--scene", SCENE, "--size", size] + ["--extra=" + g for g in game]
        p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
        log = p.stdout or ""
    else:
        godot = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
        cmd = [godot, "--path", ROOT, "--resolution", size, "--",
               "--shot=" + os.path.abspath(out), "--shot-time=0", "--shot-frames=8", "--size=" + size,
               "--scene=" + SCENE] + game
        try:
            p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=180)
            log = (p.stdout or "") + "\n" + (p.stderr or "")
        except subprocess.TimeoutExpired:
            log = "ERROR: Godot timed out"
    bad = [l for l in log.splitlines() if "ERROR" in l or "Parse Error" in l or "WARNING" in l]
    return (out if os.path.exists(out) else None), bad


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--layer-gap", type=float, default=80.0)
    ap.add_argument("--depth", type=float, default=450.0)
    ap.add_argument("--only", default="")
    ap.add_argument("--inside-check", action="store_true")
    ap.add_argument("--size", default="1672x941")
    ap.add_argument("--set", default="", help="a territory (base, hall, airyard, sheds, hq, tubes) or all")
    ap.add_argument("--solo", action="store_true", help="with --set: build only the sky and that territory")
    a = ap.parse_args()

    out_dir = os.path.join(ROOT, "screenshots", SCENE)
    os.makedirs(out_dir, exist_ok=True)
    only = [s for s in a.only.split(",") if s]
    errors = 0
    if a.set:
        all_sets = sets(a.layer_gap, a.depth)
        names = list(all_sets) if a.set == "all" else [a.set]
        for t in names:
            if t not in all_sets:
                sys.exit("unknown set %r (have: %s, all)" % (t, ", ".join(all_sets)))
            d = os.path.join(out_dir, t)
            os.makedirs(d, exist_ok=True)
            solo = ["--only=env,%s" % t] if a.solo else []
            pink = 0
            for name, pose, label, extra in all_sets[t]:
                if only and name not in only:
                    continue
                out, bad = render(os.path.join(d, name + ".png"), pose, extra + solo, a.size, a.layer_gap, a.depth)
                errors += len(bad)
                print("%-8s %-13s %s  %s%s" % (t, name, "ok" if out else "FAILED", label, ("  " + bad[0]) if bad else ""))
                for l in bad[1:]:
                    print("    " + l)
                if a.inside_check:
                    out, bad = render(os.path.join(d, name + "_inside.png"), pose, extra + solo + ["--inside-check"],
                                      a.size, a.layer_gap, a.depth)
                    errors += len(bad)
                    m = magenta(out) if out else -1
                    pink += max(m, 0)
                    print("%-8s %-13s inside check: %d magenta pixels" % (t, name + "_inside", m))
            if a.inside_check:
                print("%s: inside check total %d magenta pixels" % (t, pink))
        print("log errors/warnings: %d" % errors)
        return
    vs = views(a.layer_gap, a.depth)
    if a.inside_check:
        name, pose, _, extra = vs[0]
        out, bad = render(os.path.join(out_dir, "08_inside_check.png"), pose, extra + ["--inside-check"],
                          a.size, a.layer_gap, a.depth)
        errors += len(bad)
        print("08_inside_check %s%s" % ("ok" if out else "FAILED", "  " + bad[0] if bad else ""))
        if out:
            print("inside check: %d magenta pixels" % magenta(out))
    else:
        for name, pose, label, extra in vs:
            if only and name not in only:
                continue
            out, bad = render(os.path.join(out_dir, name + ".png"), pose, extra, a.size, a.layer_gap, a.depth)
            errors += len(bad)
            print("%-22s %s  %s%s" % (name, "ok" if out else "FAILED", label, ("  " + bad[0]) if bad else ""))
            for l in bad[1:]:
                print("    " + l)
    print("log errors/warnings: %d" % errors)


if __name__ == "__main__":
    main()
