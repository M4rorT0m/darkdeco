#!/usr/bin/env python3
"""Dense rail gap-color sweep, using exactly the shared tools/holes.py RGB threshold.

python3 cornertest_b/tools/verify.py --out cornertest_b/captures/sweep
python3 cornertest_b/tools/verify.py --existing --out cornertest_b/captures/sweep
Requires Pillow and NumPy. All generated images, logs, and metrics stay under --out.
This samples the path densely; it does not mathematically prove every intermediate view.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image

from capture import capture_sweep


def verify(out: Path) -> dict:
    manifest = json.loads((out / "sweep.json").read_text())
    records = []
    total = 0
    for record in manifest["samples"]:
        magenta = np.asarray(Image.open(out / record["magenta"]).convert("RGB")).astype(np.int16)
        green = np.asarray(Image.open(out / record["green"]).convert("RGB")).astype(np.int16)
        delta = np.abs(magenta - green).sum(axis=2)
        holes = delta > 6
        count = int(holes.sum())
        total += count
        stats = {"index": record["index"], "progress": record["progress"],
                 "hole_pixels": count, "strong_pixels": int((delta > 120).sum()),
                 "any_difference_pixels": int((delta > 0).sum()),
                 "max_rgb_sum_difference": int(delta.max()),
                 "camera_position": record["camera_position"],
                 "camera_rotation": record["camera_rotation"],
                 "player_position": record["player_position"]}
        if count:
            ys, xs = np.nonzero(holes)
            stats["bbox"] = [int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())]
            map_name = f"sample_{record['index']:03d}_holes.png"
            Image.fromarray(np.where(holes[..., None], [255, 0, 255], magenta // 2).astype(np.uint8)).save(out / map_name)
            stats["hole_map"] = map_name
        records.append(stats)
        print(f"s={record['progress']:.6f}: {count} hole pixels, max RGB delta {delta.max()}")
    instance_ids = {record["scene_instance_id"] for record in manifest["samples"]}
    result = {"scene": manifest["scene"], "sample_count": len(records),
              "image_size": manifest["image_size"], "total_hole_pixels": total,
              "max_hole_pixels_per_frame": max(r["hole_pixels"] for r in records),
              "threshold": "sum(abs(magenta_RGB - green_RGB)) > 6; strong > 120 (tools/holes.py)",
              "scene_builds": manifest["scene_builds"],
              "single_scene_instance": len(instance_ids) == 1,
              "frames_settled_per_color": manifest["frames_settled_per_color"],
              "continuous_path_proof": False,
              "scope": "Dense sampled camera path; no claim of exhaustive continuous coverage.",
              "samples": records}
    (out / "gap_report.json").write_text(json.dumps(result, indent=2) + "\n")
    print(f"TOTAL {total} hole pixels across {len(records)} poses; single scene instance={len(instance_ids) == 1}")
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=Path("cornertest_b/captures/sweep"))
    parser.add_argument("--scene", default="cornertest_b")
    parser.add_argument("--samples", type=int, default=121)
    parser.add_argument("--size", default="1672x941")
    parser.add_argument("--existing", action="store_true")
    parser.add_argument("--extra", action="append", default=[])
    parser.add_argument("--timeout", type=float, default=600)
    parser.add_argument("--godot")
    args = parser.parse_args()
    if not args.existing:
        capture_sweep(args.out, scene=args.scene, samples=args.samples, extra=args.extra,
                      size=args.size, timeout=args.timeout, godot=args.godot)
    report = verify(args.out)
    return 1 if report["total_hole_pixels"] or not report["single_scene_instance"] else 0


if __name__ == "__main__":
    sys.exit(main())
