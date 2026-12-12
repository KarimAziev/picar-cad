"""Module: Steering calibration geometry and approach-dependent measurements.

Author: Karim Aziiev <karim.aziiev@gmail.com>
License: GPL-3.0-or-later
"""
import importlib.util
import math
from pathlib import Path
import unittest

_SPEC = importlib.util.spec_from_file_location(
    "mechanical_setup_calibration",
    Path(__file__).resolve().parents[1] / "tools/mechanical_setup_calibration.py")
assert _SPEC is not None and _SPEC.loader is not None
calibration = importlib.util.module_from_spec(_SPEC)
_SPEC.loader.exec_module(calibration)


class CalibrationTest(unittest.TestCase):
    def test_ackermann_both_turns_with_translating_hubs(self) -> None:
        for k in (-0.001, 0, 0.001):
            xy = [[-92, 256], [94, 259]]
            angles = [math.degrees(math.atan(y * k / (1 + x * k))) for x, y in xy]
            result = calibration.equivalent_steering(*angles, 258, 184, xy)
            self.assertAlmostEqual(result["curvature_per_m"], 1000 * k)
            self.assertAlmostEqual(result["bicycle_deg"], math.degrees(math.atan(258 * k)))
            self.assertAlmostEqual(result["ackermann_disagreement_deg"], 0)

    def test_toe_near_zero_stays_finite_and_is_reported(self) -> None:
        result = calibration.equivalent_steering(-0.5, 0.5, 258, 184)
        self.assertAlmostEqual(result["bicycle_deg"], 0)
        self.assertGreater(abs(result["ackermann_disagreement_deg"]), 0.9)

    def test_hysteresis_branches_and_center_repeats(self) -> None:
        data = {"wheelbase_mm": 258, "front_track_mm": 184,
                "neutral_command": 1500, "rear_heading_deg": [0, 0],
                "samples": [{"command": 1500, "approach": direction,
                             "left_deg": angle, "right_deg": angle}
                            for direction, angle in [("increasing", 0.5),
                                                     ("increasing", 1),
                                                     ("decreasing", -0.5)]]}
        result = calibration.analyze(data)
        self.assertEqual(result["return_to_center"]["count"], 3)
        self.assertEqual(result["return_to_center"]["range_left_deg"], 1.5)
        self.assertEqual(result["hysteresis_increasing_minus_decreasing_deg"][0]["left_deg"], 1.25)
        self.assertEqual(len(result["command_branches"]), 2)

    def test_invalid_geometry_and_nonfinite_readings(self) -> None:
        for angle in (float("nan"), 90):
            with self.assertRaises(ValueError):
                calibration.equivalent_steering(angle, 0, 258, 184)
        with self.assertRaises(ValueError):
            calibration.equivalent_steering(0, 0, 0, 184)


if __name__ == "__main__":
    unittest.main()
