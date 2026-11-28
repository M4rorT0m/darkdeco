#!/usr/bin/env python3
"""Check the guided real-physics traversal log; no engine or gameplay modifications.

python3 cornertest_b/tools/check_walk.py cornertest_b/captures/live_walk.log
The position continuity check concerns logged samples, not unlogged physics ticks.
"""
from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
import re


def vec(raw: str) -> list[float]:
    return [float(x.strip()) for x in raw.split(",")]


def inspect(log: str, endpoint: tuple[float, float, float]) -> dict:
    positions = []
    progresses = []
    for match in re.finditer(r"\[corner\] s=([\d.]+).*?player=\(([^)]+)\)", log):
        progresses.append(float(match.group(1)))
        positions.append(vec(match.group(2)))
    complete = re.search(r"\[corner\] WALK_COMPLETE player=\(([^)]+)\)", log)
    end = vec(complete.group(1)) if complete else None
    endpoint_distance = math.dist(end, endpoint) if end else None
    steps = [math.dist(a, b) for a, b in zip(positions, positions[1:])]
    floors = re.findall(r"\[corner\] walking .*?floor=(true|false)", log)
    errors = []
    if not complete:
        errors.append("WALK_COMPLETE missing")
    if endpoint_distance is not None and endpoint_distance > 0.3:
        errors.append("Completion more than 0.3 m from route endpoint")
    if not floors or "false" in floors:
        errors.append("Missing floor observations or player left floor")
    if any(b + 0.001 < a for a, b in zip(progresses, progresses[1:])):
        errors.append("Camera progress reset or reversed unexpectedly")
    if max(steps, default=0) > 3.0:
        errors.append("Observed player position jump exceeds 3 m between rail-log samples")
    scene_count = len(re.findall(r"\[main\] scene ", log))
    world_count = len(re.findall(r"\[corner\] one world;", log))
    if scene_count != 1 or world_count != 1:
        errors.append("Expected exactly one scene/world initialization")
    if re.search(r"SCRIPT ERROR|Parse Error|ERROR:", log):
        errors.append("Engine/script error in log")
    return {"passed": not errors, "errors": errors, "walk_complete": bool(complete),
            "scene_initializations": scene_count, "world_initializations": world_count,
            "floor_samples": len(floors), "floor_true_samples": floors.count("true"),
            "position_samples": len(positions), "max_observed_position_step_m": max(steps, default=0),
            "final_logged_camera_progress": progresses[-1] if progresses else None,
            "completion_position": end, "endpoint_distance_m": endpoint_distance,
            "continuity_scope": "Logged player/camera samples; guided walk uses existing player physics and input actions."}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log", type=Path)
    parser.add_argument("--endpoint", default="60,0,-104")
    args = parser.parse_args()
    result = inspect(args.log.read_text(), tuple(vec(args.endpoint)))
    output = args.log.with_suffix(".walk_report.json")
    output.write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result, indent=2))
    print(output)
    return 0 if result["passed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
