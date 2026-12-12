/**
  * Module: Mechanical station clearance and print-solid checks.
  *
  * Author: Karim Aziiev <karim.aziiev@gmail.com>
  * License: GPL-3.0-or-later
  */
include <../../scad/setup_station/mechanical/parameters.scad>
use <../../scad/setup_station/mechanical/parts.scad>
use <../../scad/setup_station/mechanical/station.scad>
use <../../scad/setup_station/station.scad>
use <../../scad/lib/plist.scad>
use <../../scad/rc_robot_assembly.scad>
part = "base";
angle = 0;
camber = 0;
corner = 0;
spacer_h = 1;
pivot_h = undef;
needs_frames = part == "reference_fit" || part == "robot_fit" || corner >= 2;
ref = needs_frames ? setup_corner_frames() : [];
corner_g = needs_frames
    ? mechanical_corner_spec(corner, mechanical_station_spec, ref)
    : plist_get("gauges", mechanical_station_spec)[corner];
g = is_undef(pivot_h) ? corner_g : plist_merge(corner_g, ["pivot_h", pivot_h]);
t = plist_get("trunnion_y", g);
h = plist_get("pivot_h", g);
dx = -plist_get("yaw_offset", g);

// Independent measured envelope; travel sweeps the insertion path before the
// hub and spindle hardware are installed. The flange is within the 3 mm width.
module bearing_envelope(travel=0) {
  translate([0, 0, -travel]) {
    cylinder(d=8, h=3 + travel, $fn=64);
    cylinder(d=9.16, h=0.56 + travel, $fn=64);
  }
}

if (part == "base" || part == "guide" || part == "yoke_rotor"
    || part == "yoke_bridge" || part == "yoke_cheek" || part == "yoke_scale"
    || part == "hub" || part == "pointer" || part == "carriage"
    || part == "zero_square" || part == "spacer") {
  mechanical_print_part(part, g, spacer_h=spacer_h);
} else if (part == "gimbal_fit") {
  intersection() {
    mechanical_yoke(g);
    translate([dx, 0, h]) {
      rotate([0, camber, 0]) {
        mechanical_hub(g);
        translate([0, -t - 8, 0]) {
          rotate([90, 0, 0]) {
            mechanical_pointer(g);
          }
        }
      }
    }
  }
} else if (part == "yaw_fit") {
  intersection() {
    union() { mechanical_base(g); mechanical_guide(g); mechanical_joint_hardware(g); }
    rotate([0, 0, angle]) {
      mechanical_yoke(g);
    }
  }
} else if (part == "slide_fit") {
  intersection() {
    union() { mechanical_base(g); mechanical_guide(g); mechanical_joint_hardware(g); }
    translate([150 + angle, 0, 0]) {
      mechanical_carriage(g);
    }
  }
} else if (part == "hardware_fit") {
  intersection() {
    mechanical_corner(g, camber=camber, show_hardware=false);
    mechanical_corner(g, camber=camber, show_hardware=true,
                       show_base=false, show_gauge=false);
  }
} else if (part == "bearing_fit" || part == "bearing_insertion") {
  travel = part == "bearing_insertion" ? 8 : 0;
  intersection() {
    mechanical_yoke(g);
    union() {
      translate([0, 0, 4.5]) { bearing_envelope(travel); }
      translate([0, 0, 12.5]) {
        rotate([180, 0, 0]) { bearing_envelope(travel); }
      }
      for (side = [-1, 1]) {
        translate([dx, side * (t + 1), h]) {
          rotate([side > 0 ? -90 : 90, 0, 0]) {
            bearing_envelope(travel);
          }
        }
      }
    }
  }
} else if (part == "joint_fit") {
  intersection() { mechanical_base(g); mechanical_guide(g); }
  parts = ["rotor", "bridge", "cheek", "scale_cheek"];
  for (i = [0:2], j = [i + 1:3]) {
    intersection() {
      mechanical_yoke(g, part=parts[i]);
      mechanical_yoke(g, part=parts[j]);
    }
  }
} else if (part == "square_fit") {
  intersection() {
    mechanical_corner(g);
    translate([0, 6, 4]) { mechanical_zero_square(g); }
  }
} else if (part == "reference_fit") {
  intersection() {
    translate([0, 0, mechanical_table_z(mechanical_station_spec, ref)]) {
      mechanical_reference_frame(show_hardware=true);
    }
    mechanical_station(steering=angle, show_hardware=true, show_frame=false);
  }
} else if (part == "robot_fit") {
  intersection() {
    rc_robot_assembly(show_setup_station=false, solve_front_linkage=true,
                       front_lower_arm_angle=mechanical_arm_angles(steering=angle),
                       steering_servo_angle=angle,
                       show_front_wheels=false, show_rear_wheels_preview=false);
    mechanical_station(steering=angle, show_hardware=true, show_frame=false);
  }
} else {
  mechanical_frame_part(part);
}
