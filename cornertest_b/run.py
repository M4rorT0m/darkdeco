#!/usr/bin/env python3
"""Open the current solid junction model. Tab: overview; Q/E/right drag: orbit.

WASD/arrows walk, Shift runs, wheel changes camera distance, R restores automatic
corner following. No scene transition is involved when turning the corner.
"""
from pathlib import Path
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent / "tools"))
from capture import PROJECT, find_godot

if __name__ == "__main__":
    raise SystemExit(subprocess.call([
        find_godot(), "--path", str(PROJECT), "--", "--scene=cornertest_b", *sys.argv[1:]
    ], cwd=PROJECT))
