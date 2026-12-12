/**
  * Module: Setup station mesh verification.
  *
  * Author: Karim Aziiev <karim.aziiev@gmail.com>
  * License: GPL-3.0-or-later
  */
include <../../scad/setup_station/parameters.scad>
use <../../scad/setup_station/fixtures.scad>
use <../../scad/lib/plist.scad>
include <../../scad/suspension/rear_axle/arm_hub_params.scad>
include <../../scad/suspension/rear_axle/structure_params.scad>
use <../../scad/suspension/rear_suspension_assembly.scad>
part = "target";
if (part == "target" || part == "rear_target") {
  translate([0, 0, plist_get("face_z", setup_target_spec)]) {
    rotate([0, 180, 0]) {
      setup_target(pl=part == "rear_target"
                      ? setup_rear_target_spec : setup_target_spec);
    }
  }
} else if (part == "platform") {
  setup_platform();
} else if (part == "jack") {
  setup_jack();
} else if (part == "pad") {
  setup_jack(pad=true);
} else if (part == "probe") {
  setup_probe_bridge();
} else if (part == "slots") {
  intersection() {
    setup_target();
    setup_target(slot_mode=true);
  }
} else if (part == "hex_fit") {
  intersection() {
    setup_target();
    translate([0, 0, -5]) {
      rotate([0, 0, 30]) {
        cylinder(d=12 / cos(30), h=5, $fn=6);
      }
    }
  }
} else if (part == "ball_fit") {
  intersection() {
    setup_target();
    for (x = [-25, 25]) {
      translate(setup_ball_center() + [x, 0, 0]) {
        sphere(d=6, $fn=64);
      }
    }
  }
}

if (part == "rear_fit") {
  p = rear_suspension_wheel_origin(rear_housing_spec, rear_lower_arm_spec,
                                    rear_hub_spec, rear_wheel_axle_spec,
                                    rc_wheel_plist)
      + [plist_get("mount_z", rc_wheel_plist), 0, 0];
  intersection() {
    rear_suspension_assembly();
    multmatrix([[0, 0, 1, p[0]], [1, 0, 0, p[1]],
                [0, 1, 0, p[2]], [0, 0, 0, 1]]) {
      setup_target(pl=setup_rear_target_spec);
    }
  }
}
