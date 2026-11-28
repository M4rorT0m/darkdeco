#!/usr/bin/env python3
"""Render the real root/current_scene, minimized and without focus; no shared-file edits.

python3 cornertest_b/camera_transfer/tools/capture.py OUT.png --scene cornertest
python3 cornertest_b/camera_transfer/tools/capture.py OUT_DIR --sweep=121
Use --extra=--rail=58 for GitHub's meter-based pose, --extra=--orbit=45 for the adapter.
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
    parser.add_argument("--scene", default="cornertest")
    parser.add_argument("--frames", type=int, default=8)
    parser.add_argument("--time", type=float, default=0)
    parser.add_argument("--size", default="1672x941")
    parser.add_argument("--extra", action="append", default=[])
    parser.add_argument("--sweep", type=int)
    parser.add_argument("--controls", action="store_true", help="check Q/E, right drag, wheel, Tab and R; OUT is a directory")
    parser.add_argument("--timeout", type=float, default=180)
    parser.add_argument("--godot")
    args = parser.parse_args()
    if args.sweep and args.controls:
        parser.error("--sweep and --controls are separate checks")
    out = args.out.resolve()
    runner = "res://cornertest_b/camera_transfer/tools/capture.gd"
    if args.controls:
        out.mkdir(parents=True, exist_ok=True)
        target = out / "controls.json"
        log = out / "controls.log"
        shot = out / "_unused.png"
        frames = 100000000
        user = [f"--controls-out={out}"]
        runner = "res://cornertest_b/camera_transfer/tools/control_check.gd"
    elif args.sweep:
        out.mkdir(parents=True, exist_ok=True)
        target = out / "sweep.json"
        log = out / "sweep.log"
        shot = out / "_unused.png"
        frames = 100000000
        user = [f"--sweep-out={out}", f"--sweep-samples={max(args.sweep, 121)}", "--gap-color=#ff00ff"]
    else:
        out.parent.mkdir(parents=True, exist_ok=True)
        target = shot = out
        log = out.with_suffix(".log")
        frames = args.frames
        user = []
    target.unlink(missing_ok=True)
    command = [find_godot(args.godot), "--path", str(PROJECT), "--audio-driver", "Dummy",
               "--rendering-driver", "metal", "--rendering-method", "forward_plus",
               "--resolution", args.size, "--minimized", "--script",
               runner,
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
    contents = log.read_text(encoding="utf-8", errors="replace")
    print("\n".join(line for line in contents.splitlines() if any(marker in line for marker in
          ("ERROR", "Parse Error", "[main]", "[rail]", "[transfer", "[sweep]", "SHOT_SAVED", "SWEEP_SAVED"))))
    print(f"render: {time.monotonic() - start:.1f}s exit={result.returncode}")
    failed = result.returncode != 0 or not target.exists() or any(marker in contents for marker in
          ("SCRIPT ERROR", "Parse Error", "ERROR:"))
    print(log if failed else target)
    return int(failed)


if __name__ == "__main__":
    raise SystemExit(main())
