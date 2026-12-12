"""Module: Setup station printable solids and hub interface clearances.

Author: Karim Aziiev <karim.aziiev@gmail.com>
License: GPL-3.0-or-later
"""
import check_suspension_mesh as checks


def main() -> None:
    checks.FIXTURE = checks.ROOT / "tests/fixtures/setup_station.scad"
    checks.OUT = checks.ROOT / "build/skill-previews/setup-station/mesh"
    checks.OUT.mkdir(parents=True, exist_ok=True)
    for part in ("target", "rear_target", "platform", "jack", "pad", "probe"):
        mesh = checks.one_solid(part)
        assert abs(mesh.bounds[0, 2]) < 1e-6, "Print must rest on Z=0"
    for part in ("slots", "hex_fit", "ball_fit", "rear_fit"):
        checks.assert_no_interference(checks.export(part, empty=True), part)
        print(f"PASS {part}")


if __name__ == "__main__":
    main()
