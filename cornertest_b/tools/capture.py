#!/usr/bin/env python3
"""Render Dark Deco on macOS without modifying the shared Windows-only tools.

GODOT=/path/to/Godot python3 cornertest_b/tools/capture.py out.png --scene city
The runner minimizes its non-focusing root and captures an always-rendered SubViewport.
Use --extra=--rail=0.5, --extra=--gap-color=#ff00ff, etc. for scene arguments.
"""
from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import time

PROJECT = Path(__file__).resolve().parents[2]


def find_godot(explicit: str | None = None) -> str:
    candidates = [explicit, os.environ.get("GODOT"), shutil.which("godot"),
                  "/Applications/Godot.app/Contents/MacOS/Godot"]
    # The existing runtime downloaded in the first Dark Deco chat is a local fallback.
    candidates.extend(str(p) for p in (Path.home() / "Documents/Codex").glob(
        "*/https-github-com-nte23-darkdeco-https/work/godot-*/Godot.app/Contents/MacOS/Godot"))
    for candidate in candidates:
        if candidate and Path(candidate).is_file():
            return str(Path(candidate).resolve())
    raise SystemExit("Godot not found. Set GODOT to the Godot 4.7.2 executable.")


def capture(out: Path, *, scene: str = "city", extra: list[str] | None = None,
            size: str = "1672x941", frames: int = 8, shot_time: float = 0,
            timeout: float = 180, godot: str | None = None) -> Path:
    out = out.resolve()
    out.parent.mkdir(parents=True, exist_ok=True)
    out.unlink(missing_ok=True)
    command = [find_godot(godot), "--path", str(PROJECT), "--audio-driver", "Dummy",
               "--rendering-driver", "metal", "--rendering-method", "forward_plus",
               "--resolution", "64x64", "--script", "res://cornertest_b/tools/capture.gd",
               "--log-file", str(out.with_suffix(".engine.log")), "--",
               f"--shot={out}", f"--shot-time={shot_time}", f"--shot-frames={frames}",
               f"--size={size}", f"--scene={scene}", *(extra or [])]
    start = time.monotonic()
    try:
        result = subprocess.run(command, cwd=PROJECT, capture_output=True, text=True,
                                encoding="utf-8", errors="replace", timeout=timeout)
    except subprocess.TimeoutExpired as exc:
        raise RuntimeError(f"Godot capture timed out after {timeout:g}s: {out}") from exc
    log = result.stdout + "\n" + result.stderr
    out.with_suffix(".log").write_text(log, encoding="utf-8")
    issues = [line for line in log.splitlines() if any(k in line for k in
              ("SCRIPT ERROR", "Parse Error", "ERROR:", "SHOT_SAVED", "[main]", "[corner]"))]
    print("\n".join(dict.fromkeys(issues)))
    print(f"render: {time.monotonic() - start:.1f}s exit={result.returncode}")
    if result.returncode or not out.exists() or any(k in log for k in ("SCRIPT ERROR", "Parse Error", "ERROR:")):
        raise RuntimeError(f"Capture failed; see {out.with_suffix('.log')}")
    return out


def capture_sweep(out: Path, *, scene: str = "cornertest_b", samples: int = 121,
                  extra: list[str] | None = None, size: str = "1672x941",
                  timeout: float = 600, godot: str | None = None) -> Path:
    """One scene instance, dense deterministic pose sweep, nine normal + all gap pairs."""
    out = out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    manifest = out / "sweep.json"
    manifest.unlink(missing_ok=True)
    command = [find_godot(godot), "--path", str(PROJECT), "--audio-driver", "Dummy",
               "--rendering-driver", "metal", "--rendering-method", "forward_plus",
               "--resolution", "64x64", "--script", "res://cornertest_b/tools/capture.gd",
               "--log-file", str(out / "sweep.engine.log"), "--",
               f"--shot={out / '_unused.png'}", "--shot-time=0", "--shot-frames=100000000",
               f"--size={size}", f"--scene={scene}", "--gap-color=#ff00ff",
               f"--sweep-out={out}", f"--sweep-samples={max(121, samples)}", *(extra or [])]
    start = time.monotonic()
    with (out / "sweep.log").open("w", encoding="utf-8") as log_file:
        result = subprocess.run(command, cwd=PROJECT, stdout=log_file, stderr=subprocess.STDOUT,
                                timeout=timeout)
    log = (out / "sweep.log").read_text(encoding="utf-8", errors="replace")
    print("\n".join(line for line in log.splitlines() if any(k in line for k in
          ("ERROR", "Parse Error", "[sweep]", "SWEEP_SAVED"))))
    print(f"sweep: {time.monotonic() - start:.1f}s exit={result.returncode}")
    if result.returncode or not manifest.exists() or any(k in log for k in ("SCRIPT ERROR", "Parse Error", "ERROR:")):
        raise RuntimeError(f"Sweep failed; see {out / 'sweep.log'}")
    if json.loads(manifest.read_text())["save_error"]:
        raise RuntimeError(f"Sweep image write failed; see {manifest}")
    return manifest


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("--scene", default="city")
    parser.add_argument("--size", default="1672x941")
    parser.add_argument("--frames", type=int, default=8)
    parser.add_argument("--time", type=float, default=0)
    parser.add_argument("--extra", action="append", default=[])
    parser.add_argument("--timeout", type=float, default=180)
    parser.add_argument("--godot")
    parser.add_argument("--sweep", type=int, metavar="SAMPLES",
                        help="capture a one-process rail sweep to OUT directory, minimum 121 samples")
    args = parser.parse_args()
    if args.sweep is not None:
        print(capture_sweep(args.out, scene=args.scene, samples=args.sweep, extra=args.extra,
                            size=args.size, timeout=args.timeout, godot=args.godot))
        return
    print(capture(args.out, scene=args.scene, size=args.size, frames=args.frames,
                  shot_time=args.time, extra=args.extra, timeout=args.timeout, godot=args.godot))


if __name__ == "__main__":
    main()
