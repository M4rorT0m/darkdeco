#!/usr/bin/env python3
"""Minimized offscreen captures of the static junction; explicitly pumps rendered frames.

python3 cornertest_b/junction/tools/capture.py OUT.png --extra=--junction-view=overview
python3 cornertest_b/junction/tools/capture.py OUT_DIR --sweep=121
After a sweep, use cornertest_b/tools/verify.py --existing --out OUT_DIR for gap metrics.
"""
from __future__ import annotations

import argparse
from pathlib import Path
import subprocess
import sys
import time

PROJECT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(PROJECT / "cornertest_b/tools"))
from capture import find_godot


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("--scene", default="cornertest_b")
    parser.add_argument("--frames", type=int, default=8)
    parser.add_argument("--time", type=float, default=0)
    parser.add_argument("--size", default="1672x941")
    parser.add_argument("--extra", action="append", default=[])
    parser.add_argument("--sweep", type=int)
    parser.add_argument("--walk-check", action="store_true", help="drive the original player along the camera route using input actions")
    parser.add_argument("--walk-timeout", type=float, default=45)
    parser.add_argument("--timeout", type=float, default=180)
    parser.add_argument("--godot")
    args = parser.parse_args()
    if args.sweep and args.walk_check:
        parser.error("--sweep and --walk-check are separate checks")
    out = args.out.resolve()
    if args.sweep:
        out.mkdir(parents=True, exist_ok=True)
        target = out / "sweep.json"
        target.unlink(missing_ok=True)
        log = out / "sweep.log"
        shot = out / "_unused.png"
        frames = 100000000
        user = [f"--sweep-out={out}", f"--sweep-samples={max(args.sweep, 121)}", "--gap-color=#ff00ff"]
    else:
        out.parent.mkdir(parents=True, exist_ok=True)
        target = shot = out
        target.unlink(missing_ok=True)
        log = out.with_suffix(".log")
        frames = args.frames
        user = []
    runner = "res://cornertest_b/junction/tools/capture.gd"
    if args.walk_check:
        runner = "res://cornertest_b/junction/tools/walk_check.gd"
        frames = 100000000
        report = out.with_suffix(".walk.json")
        report.unlink(missing_ok=True)
        user += [f"--walk-check-report={report}", f"--walk-check-timeout={args.walk_timeout}"]
    command = [find_godot(args.godot), "--path", str(PROJECT), "--audio-driver", "Dummy",
               "--rendering-driver", "metal", "--rendering-method", "forward_plus",
               "--resolution", "64x64", "--script", runner,
               "--log-file", str(log.with_suffix(".engine.log")), "--",
               f"--shot={shot}", f"--shot-time={args.time}", f"--shot-frames={frames}",
               f"--scene={args.scene}", f"--size={args.size}", *user, *args.extra]
    start = time.monotonic()
    with log.open("w", encoding="utf-8") as stream:
        try:
            result = subprocess.run(command, cwd=PROJECT, stdout=stream, stderr=subprocess.STDOUT, timeout=args.timeout)
        except subprocess.TimeoutExpired:
            print(f"Capture timed out after {args.timeout:g}s; see {log}")
            return 1
    text = log.read_text(encoding="utf-8", errors="replace")
    shown = [line for line in text.splitlines() if any(marker in line for marker in
             ("ERROR", "Parse Error", "[main]", "[junction]", "[junction_capture]", "[sweep]", "[walk_check]", "SHOT_SAVED", "SWEEP_SAVED"))]
    print("\n".join(shown))
    print(f"render: {time.monotonic() - start:.1f}s exit={result.returncode}")
    failed = result.returncode != 0 or not target.exists() or any(marker in text for marker in ("SCRIPT ERROR", "Parse Error", "ERROR:"))
    print(log if failed else target)
    return int(failed)


if __name__ == "__main__":
    raise SystemExit(main())
