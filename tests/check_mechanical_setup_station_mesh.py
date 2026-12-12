"""Module: Mechanical setup-station printable solids and moving clearances.

Author: Karim Aziiev <karim.aziiev@gmail.com>
License: GPL-3.0-or-later
"""
import check_suspension_mesh as checks


def main() -> None:
    checks.FIXTURE = checks.ROOT / "tests/fixtures/mechanical_setup_station.scad"
    checks.OUT = checks.ROOT / "build/skill-previews/mechanical-station/mesh"
    checks.OUT.mkdir(parents=True, exist_ok=True)
    for part in ("base", "guide", "yoke_rotor", "yoke_bridge", "yoke_cheek",
                 "yoke_scale", "hub", "pointer", "carriage", "rail",
                 "rail_splice", "crossbar", "cross_splice", "zero_square"):
        mesh = checks.one_solid(part)
        assert abs(mesh.bounds[0, 2]) < 1e-6, f"{part}: print rests on Z=0"
        assert max(mesh.extents[:2]) <= 220, f"{part}: exceeds 220 mm bed"
    for corner in (2, 3):
        checks.one_solid("hub", name=f"hub-{corner}", corner=corner)
        checks.one_solid("yoke_rotor", name=f"yoke-rotor-{corner}", corner=corner)
    for h in (0.5, 1, 2, 4):
        checks.one_solid("spacer", name=f"spacer-{h}", spacer_h=h)
    for height in (31, 32.5, 40):
        for part in ("bearing_fit", "bearing_insertion", "joint_fit", "square_fit"):
            name = f"{part}-height-{height}"
            checks.assert_no_interference(checks.export(
                part, name=name, empty=True, pivot_h=height), name)
            print(f"PASS {name}", flush=True)
    for camber in (-15, -5, 0, 5, 15):
        name = f"minimum-height-hardware-{camber}"
        checks.assert_no_interference(checks.export(
            "hardware_fit", name=name, empty=True, camber=camber, pivot_h=31), name)
        print(f"PASS {name}", flush=True)
    for part, key, values in (
        ("gimbal_fit", "camber", (-15, 0, 15)),
        ("yaw_fit", "angle", (-75, 0, 75)),
        ("slide_fit", "angle", (-20, 0, 15)),
        ("hardware_fit", "camber", (-15, 0, 15)),
        ("reference_fit", "angle", (0, 25, -25)),
        ("robot_fit", "angle", (0, 25, -25)),
    ):
        for value in values:
            name = f"{part}-{value}"
            checks.assert_no_interference(
                checks.export(part, name=name, empty=True, **{key: value}), name)
            print(f"PASS {name}", flush=True)


if __name__ == "__main__":
    main()
