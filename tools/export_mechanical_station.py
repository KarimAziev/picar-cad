#!/usr/bin/env python3
"""Module: Export a mechanical setup-station print kit and exact quantity manifest.

Author: Karim Aziiev <karim.aziiev@gmail.com>
License: GPL-3.0-or-later
"""
from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import shutil
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]
ENTRY = ROOT / "scad/setup_station/mechanical/printable.scad"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--heights", type=float, nargs=4, metavar=("FL", "FR", "RL", "RR"),
                        help="measured loaded hub heights in mm; omit for CAD packaging heights")
    parser.add_argument("--output", type=Path, default=ROOT / "build/setup-station-mechanical/kit")
    parser.add_argument("--jobs", type=int, default=3)
    args = parser.parse_args()
    openscad = shutil.which("openscad")
    if openscad is None:
        parser.error("OpenSCAD nightly must be on PATH")
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=True)
    parts: list[tuple[str, str, int, list[str]]] = [
        ("base", "base", 4, []), ("guide", "guide", 4, []),
        ("yoke_bridge", "yoke_bridge", 4, []),
        ("yoke_cheek", "yoke_cheek", 4, []),
        ("yoke_scale", "yoke_scale", 4, []), ("pointer", "pointer", 4, []),
        ("carriage", "carriage", 4, []), ("zero_square", "zero_square", 1, []), ("hub_front", "hub", 2, ["corner=0"]),
        ("hub_rear", "hub", 2, ["corner=2"]), ("rail", "rail", 4, []),
        ("rail_splice", "rail_splice", 4, []), ("crossbar", "crossbar", 6, []),
        ("cross_splice", "cross_splice", 4, [])]
    for i, corner in enumerate(("FL", "FR", "RL", "RR")):
        definitions = [f"corner={i}"]
        if args.heights:
            definitions.append(f"pivot_h={args.heights[i]}")
        parts.append((f"yoke_rotor_{corner}", "yoke_rotor", 1, definitions))
    for h, count in ((0.5, 8), (1, 8), (2, 8), (4, 4)):
        parts.append((f"spacer_{h}mm", "spacer", count, [f"spacer_h={h}"]))

    def export(item: tuple[str, str, int, list[str]]) -> None:
        name, part, _, definitions = item
        command = [openscad, "--backend=Manifold", "--enable=textmetrics", "--enable=roof",
                   "--hardwarnings", "-o", str(out / f"{name}.stl"), "-D", f'part="{part}"']
        for definition in definitions:
            command += ["-D", definition]
        result = subprocess.run(command + [str(ENTRY)], capture_output=True, text=True)
        log = result.stdout + result.stderr
        (out / f"{name}.log").write_text(log)
        if result.returncode or "WARNING:" in log or "ERROR:" in log:
            raise RuntimeError(f"Export failed for {name}: {log}")
        print(f"Exported {name}", flush=True)

    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        list(pool.map(export, parts))
    manifest = {
        "loaded_h_mm": args.heights,
        "height_source": "measured" if args.heights else "nominal CAD packaging; verify before printing yaw rotors",
        "printed_parts": [{"file": f"{name}.stl", "quantity": count}
                          for name, _, count, _ in parts],
        "hardware": [{"part": "Flanged bearing: 8 OD x 3 ID x 3 total width; flange 9.16 OD x 0.56 included in width", "quantity": 16},
                     {"part": "M3 x 4 socket-head bolt", "quantity": 4},
                     {"part": "M3 x 8 socket-head bolt", "quantity": 16},
                     {"part": "M3 x 10 socket-head bolt", "quantity": 12},
                     {"part": "M3 x 12 socket-head bolt", "quantity": 16},
                     {"part": "M3 x 14 socket-head bolt", "quantity": 24},
                     {"part": "M3 x 20 socket-head bolt", "quantity": 12},
                     {"part": "M3 nut", "quantity": 84},
                     {"part": "M3 washer, nominal 0.5 mm thick", "quantity": 76},
                     {"part": "existing robot wheel nut, retained", "quantity": 4}]}
    (out / "BOM.json").write_text(json.dumps(manifest, indent=2) + "\n")
    guide = (ROOT / "docs/mechanical-setup-station.md").read_text()
    illustrations = [f"mechanical-station-{view}.png"
                     for view in ("neutral", "steering", "detail", "split")]
    for name in illustrations:
        shutil.copyfile(ROOT / "demo" / name, out / name)
        guide = guide.replace(f"../demo/{name}", name)
    (out / "GUIDE.md").write_text(guide)
    archive = out.parent / "mechanical-setup-station.zip"
    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as bundle:
        for name, _, _, _ in parts:
            bundle.write(out / f"{name}.stl", f"{name}.stl")
        for name in ["BOM.json", "GUIDE.md", *illustrations]:
            bundle.write(out / name, name)
    print(archive)


if __name__ == "__main__":
    main()
