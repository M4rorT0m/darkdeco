#!/usr/bin/env python3
"""Render a screenshot of the Dark Deco Godot scene.

usage:
  python tools/shot.py OUT.png [--time T] [--frames N] [--only a,b] [--hide a,b]
                               [--size WxH] [--no-actors] [--extra=--foo=bar ...]

Godot runs on a hidden Windows desktop (tools/hidden_run.py), so no window ever appears on
the user's screen. Never launch Godot directly while the user may be using the machine.
Prints a short log (errors/warnings from Godot) and the output path.
Exit code 1 if no screenshot was produced.
"""
import argparse
import os
import subprocess
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hidden_run import run_hidden  # noqa: E402

GODOT =r"C:\Users\slein\Tools\Godot_v4.7.2\Godot_v4.7.2-stable_win64_console.exe"
PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

KEYS = ("ERROR", "SCRIPT ERROR", "Parse Error", "WARNING", "   at:", "SHOT_SAVED", "Invalid", "Failed", "[world]", "[actors]", "push_error", "USER")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--time", type=float, default=0.0)
    ap.add_argument("--frames", type=int, default=8)
    ap.add_argument("--only", default="")
    ap.add_argument("--hide", default="")
    ap.add_argument("--size", default="1672x941")
    ap.add_argument("--no-actors", action="store_true")
    ap.add_argument("--scene", default="", help="scene to render (city, rooftops); default city")
    # repeatable: --extra=--foo=1 --extra=--bar (each occurrence adds one game argument)
    ap.add_argument("--extra", action="append", default=[])
    ap.add_argument("--timeout", type=float, default=180)
    ap.add_argument("--verbose", action="store_true")
    ap.add_argument("--visible", action="store_true", help="debug only: show the Godot window (steals focus)")
    a = ap.parse_args()

    out = os.path.abspath(a.out)
    os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
    if os.path.exists(out):
        os.remove(out)
    user = [f"--shot={out}", f"--shot-time={a.time}", f"--shot-frames={a.frames}", f"--size={a.size}"]
    if a.only:
        user.append(f"--only={a.only}")
    if a.hide:
        user.append(f"--hide={a.hide}")
    if a.no_actors:
        user.append("--no-actors")
    if a.scene:
        user.append("--scene=" + a.scene)
    user += a.extra
    cmd = [GODOT, "--path", PROJECT, "--resolution", a.size, "--position", "60,60", "--"] + user
    t0 = time.time()
    if a.visible:
        # debugging only: a real window on the user's screen (it can steal focus)
        try:
            p = subprocess.run(cmd, capture_output=True, text=True, timeout=a.timeout, encoding="utf-8", errors="replace")
            log = (p.stdout or "") + "\n" + (p.stderr or "")
            code = p.returncode
        except subprocess.TimeoutExpired as e:
            log = (e.stdout or b"").decode("utf-8", "replace") if isinstance(e.stdout, bytes) else (e.stdout or "")
            code = "TIMEOUT"
    else:
        # default: render on a hidden desktop, nothing ever appears on the user's screen
        code, log = run_hidden(cmd, a.timeout)
    dt = time.time() - t0
    lines = log.splitlines()
    if a.verbose:
        shown = lines
    else:
        shown = [l for l in lines if any(k in l for k in KEYS)]
    # de-duplicate repeated lines
    seen = set()
    for l in shown:
        if l in seen:
            continue
        seen.add(l)
        print(l)
    print(f"render: {dt:.1f}s exit={code}")
    if not os.path.exists(out):
        print("NO SCREENSHOT PRODUCED. Last log lines:")
        print("\n".join(lines[-60:]))
        sys.exit(1)
    print(out)


if __name__ == "__main__":
    main()
