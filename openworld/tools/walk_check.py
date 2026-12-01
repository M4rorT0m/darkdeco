#!/usr/bin/env python3
"""Walk test of the open world: the real walker, driven by synthetic input along waypoints.

usage:
  python openworld/tools/walk_check.py [--route FILE [--route FILE2 ...] | --builtin] [--shots DIR]
                                       [--walk] [--no-keys] [--nav] [--fall-test x,y,z --at x,y,z]
                                       [--timeout S] [--extra=--arg ...]

Starts the game (scene openworld, walk mode) on a hidden desktop (tools/hidden_run.py; Windows
only, like tools/shot.py) with --walk-selftest (openworld/walk/selftest.gd): first a key test
(F fly / walk, wheel, right-drag, Q, R, Tab, F3), then the walker follows the waypoints with the
same input actions, controller and collisions as manual play. Prints the [walk-test] lines and
any errors / warnings, exits 0 on "WALK PASS", 1 otherwise.

  --route FILE   waypoints, one "x d" pair per line (world plan coordinates); repeatable, the files
                 are joined in order; default: openworld/walk/guide.txt, the whole way (start ->
                 MERIDIAN -> THE COURIER's doorstep -> back to the plaza)
  --builtin      the built-in Kreuzung list (scene 6's route: walkway, stairs, landing, street)
  --shots DIR    a frame at every waypoint (DIR/wp_NN.png): the camera views along the way
  --walk         walk instead of run
  --no-keys      skip the key test
  --nav          add --dropin-nav=1 (the Kreuzung's colliders, while they are not built by default)
  --at x,y,z[,yaw]    start the walker there (--walk-at)
  --fall-test x,y,z   no walk: once he stands (use --at), move him to x,y,z (test only) and check the
                      fall guard puts him back at his last floor
"""
import argparse
import os
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools"))
from hidden_run import run_hidden  # noqa: E402
from shot import GODOT  # noqa: E402

KEYS = ("[walk-test]", "[walk]", "SCRIPT ERROR", "ERROR", "Parse Error", "WARNING", "   at:")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--route", action="append", default=[])
    ap.add_argument("--at", default="")
    ap.add_argument("--fall-test", default="")
    ap.add_argument("--builtin", action="store_true")
    ap.add_argument("--shots", default="")
    ap.add_argument("--walk", action="store_true")
    ap.add_argument("--no-keys", action="store_true")
    ap.add_argument("--nav", action="store_true")
    ap.add_argument("--size", default="1672x941")
    ap.add_argument("--timeout", type=float, default=600)
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--verbose", action="store_true")
    a = ap.parse_args()

    test = "--walk-selftest"
    if a.builtin:
        test += "=builtin"
    elif a.route:
        test += "=" + ",".join(os.path.abspath(r) for r in a.route)
    user = ["--scene=openworld", test]
    if a.shots:
        d = os.path.abspath(a.shots)
        os.makedirs(d, exist_ok=True)
        user.append("--walk-shots=" + d)
    if a.walk:
        user.append("--walk-run=0")
    if a.no_keys:
        user.append("--walk-keys=0")
    if a.nav:
        user.append("--dropin-nav=1")
    if a.at:
        user.append("--walk-at=" + a.at)
    if a.fall_test:
        user.append("--walk-fall-test=" + a.fall_test)
    user += a.extra
    cmd = [GODOT, "--path", ROOT, "--resolution", a.size, "--position", "60,60", "--"] + user
    t0 = time.time()
    code, log = run_hidden(cmd, a.timeout)
    lines = log.splitlines()
    shown = lines if a.verbose else [l for l in lines if any(k in l for k in KEYS)]
    for l in shown:
        print(l)
    passed = any("WALK PASS" in l for l in lines)
    errors = [l for l in lines if "SCRIPT ERROR" in l or "Parse Error" in l]
    print("walk_check: %.1f s, exit=%s, %s%s" % (time.time() - t0, code, "PASS" if passed else "FAIL",
                                                 ", %d script errors" % len(errors) if errors else ""))
    if not any("[walk-test]" in l for l in lines):
        print("no [walk-test] output. Last log lines:")
        print("\n".join(lines[-40:]))
    sys.exit(0 if passed and code == 0 and not errors else 1)


if __name__ == "__main__":
    main()
