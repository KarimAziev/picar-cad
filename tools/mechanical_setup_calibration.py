#!/usr/bin/env python3
"""Module: Chassis-referenced steering measurements for Ackermann odometry.

Author: Karim Aziiev <karim.aziiev@gmail.com>
License: GPL-3.0-or-later
"""
from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
from statistics import mean
from typing import Any


def curvature(angle_deg: float, x_mm: float, y_mm: float) -> float:
    """Curvature in 1/mm; +X right, +Y forward, positive heading turns left."""
    if not all(math.isfinite(v) for v in (angle_deg, x_mm, y_mm)):
        raise ValueError("Angles and coordinates must be finite")
    if abs(angle_deg) >= 85 or y_mm <= 0:
        raise ValueError("Front heading must be within +/-85 degrees and Y positive")
    tangent = math.tan(math.radians(angle_deg))
    denominator = y_mm - x_mm * tangent
    if denominator <= 0:
        raise ValueError("Steering geometry crosses a curvature singularity")
    return tangent / denominator


def equivalent_steering(left_deg: float, right_deg: float,
                        wheelbase_mm: float, track_mm: float,
                        front_xy_mm: list[list[float]] | None = None) -> dict[str, float]:
    """Fit the two wheel curvatures equally; retain their disagreement."""
    if not (math.isfinite(wheelbase_mm) and math.isfinite(track_mm)
            and wheelbase_mm > 0 and track_mm > 0):
        raise ValueError("Measured wheelbase and front track must be positive")
    xy = front_xy_mm or [[-track_mm / 2, wheelbase_mm],
                        [track_mm / 2, wheelbase_mm]]
    if len(xy) != 2 or any(len(p) != 2 for p in xy):
        raise ValueError("front_xy_mm must contain [left [x,y], right [x,y]]")
    kl = curvature(left_deg, *xy[0])
    kr = curvature(right_deg, *xy[1])
    k = (kl + kr) / 2
    bicycle = math.degrees(math.atan(wheelbase_mm * k))
    disagreement = math.degrees(math.atan(wheelbase_mm * kl)) - math.degrees(
        math.atan(wheelbase_mm * kr))
    return {"left_curvature_per_m": kl * 1000,
            "right_curvature_per_m": kr * 1000,
            "curvature_per_m": k * 1000,
            "bicycle_deg": bicycle,
            "ackermann_disagreement_deg": disagreement}


def analyze(data: dict[str, Any]) -> dict[str, Any]:
    """Summarize each command/approach without merging hysteresis branches."""
    wheelbase = float(data["wheelbase_mm"])
    track = float(data["front_track_mm"])
    neutral = float(data["neutral_command"])
    rear = [float(v) for v in data["rear_heading_deg"]]
    if len(rear) != 2 or not all(math.isfinite(v) and abs(v) < 85 for v in rear):
        raise ValueError("rear_heading_deg must contain finite [left,right] readings")
    tolerance = float(data.get("reading_tolerance_deg", 0.5))
    if not math.isfinite(tolerance) or tolerance <= 0:
        raise ValueError("reading_tolerance_deg must be positive")
    rows: list[dict[str, Any]] = []
    for sample in data["samples"]:
        command = float(sample["command"])
        if not math.isfinite(command):
            raise ValueError("Commands must be finite")
        approach = sample["approach"]
        if approach not in ("increasing", "decreasing"):
            raise ValueError("approach must be increasing or decreasing command")
        left, right = float(sample["left_deg"]), float(sample["right_deg"])
        row = {"command": command, "approach": approach,
               "left_deg": left, "right_deg": right,
               **equivalent_steering(left, right, wheelbase, track,
                                     sample.get("front_xy_mm"))}
        rows.append(row)
    if not rows:
        raise ValueError("At least one physical measurement is required")
    groups: list[dict[str, Any]] = []
    hysteresis: list[dict[str, float]] = []
    for command in sorted({r["command"] for r in rows}):
        branches: dict[str, dict[str, Any]] = {}
        for approach in ("increasing", "decreasing"):
            readings = [r for r in rows if r["command"] == command
                        and r["approach"] == approach]
            if not readings:
                continue
            group: dict[str, Any] = {"command": command, "approach": approach,
                                     "count": len(readings)}
            for key in ("left_deg", "right_deg", "bicycle_deg"):
                values = [r[key] for r in readings]
                group[f"mean_{key}"] = mean(values)
                group[f"range_{key}"] = max(values) - min(values)
            branches[approach] = group
            groups.append(group)
        if len(branches) == 2:
            hysteresis.append({"command": command, **{
                key: branches["increasing"][f"mean_{key}"]
                     - branches["decreasing"][f"mean_{key}"]
                for key in ("left_deg", "right_deg", "bicycle_deg")}})
    center = [r for r in rows if r["command"] == neutral]
    warnings: list[str] = []
    if abs(mean(rear)) > tolerance:
        warnings.append("Rear thrust angle exceeds the reading tolerance; align the rear axle "
                        "before using a front-steered bicycle model.")
    if max(abs(r["ackermann_disagreement_deg"]) for r in rows) > tolerance:
        warnings.append("Front wheel curvatures disagree beyond the reading tolerance; "
                        "bicycle angles are equal-weight fits with tire scrub expected.")
    if not center:
        warnings.append("No neutral-command readings; return-to-center is unmeasured.")
    return {"sign_convention": "positive left; curvature is per meter",
            "rear_thrust_deg": mean(rear), "rear_total_toe_in_deg": rear[1] - rear[0],
            "warnings": warnings, "measurements": rows, "command_branches": groups,
            "hysteresis_increasing_minus_decreasing_deg": hysteresis,
            "return_to_center": {"count": len(center), **{
                f"range_{key}": max(r[key] for r in center) - min(r[key] for r in center)
                for key in ("left_deg", "right_deg", "bicycle_deg")}} if center else None}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, nargs="?")
    parser.add_argument("--output", type=Path)
    parser.add_argument("--template", action="store_true")
    args = parser.parse_args()
    if args.template:
        result = {"wheelbase_mm": None, "front_track_mm": None,
                  "neutral_command": None, "rear_heading_deg": [None, None],
                  "reading_tolerance_deg": 0.5, "samples": []}
    else:
        if args.input is None:
            parser.error("provide a measurement JSON file or --template")
        try:
            result = analyze(json.loads(args.input.read_text()))
        except (ValueError, TypeError, KeyError) as exc:
            parser.error(f"invalid measurements: {exc}")
    output = json.dumps(result, indent=2, allow_nan=False) + "\n"
    if args.output:
        args.output.write_text(output)
    else:
        print(output, end="")


if __name__ == "__main__":
    main()
