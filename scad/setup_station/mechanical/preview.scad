/**
  * Module: Mechanical setup-station inspection views.
  *
  * Author: Karim Aziiev <karim.aziiev@gmail.com>
  * License: GPL-3.0-or-later
  */
include <parameters.scad>
use <station.scad>
use <parts.scad>
use <../../lib/plist.scad>
use <../../rc_robot_assembly.scad>
view = "complete"; // [complete,corner,split,frame]
steering = 0;
heading = 0;
camber = 0;
if (view == "corner") {
  mechanical_corner(heading=heading, camber=camber);
  color("#7098ad") {
    translate([150, 0, 0]) { mechanical_carriage(); }
  }
  color("#4b6377") {
    translate([132, -100, 0]) { mechanical_frame_part(); }
  }
} else if (view == "split") {
  mechanical_base(show_marks=true);
  translate([16, 0, 18]) { mechanical_guide(); }
  translate([0, 0, 12]) { mechanical_yoke(part="rotor"); }
  translate([0, 0, 42]) {
    mechanical_yoke(plist_merge(mechanical_gauge_spec, ["yoke_color", "#dc8a3e"]),
                    part="bridge");
  }
  translate([0, 24, 42]) { mechanical_yoke(part="cheek"); }
  translate([0, -24, 42]) { mechanical_yoke(part="scale_cheek", show_marks=true); }
  color("#398798") {
    translate([-12, 0, 74.5]) { mechanical_hub(); }
  }
  color("#c23528") {
    translate([-12, -70, 74.5]) {
      rotate([90, 0, 0]) { mechanical_pointer(); }
    }
  }
} else if (view == "frame") {
  mechanical_station(steering=steering);
} else {
  rc_robot_assembly(show_setup_station=true, setup_station_design="mechanical",
                     steering_servo_angle=steering);
}
