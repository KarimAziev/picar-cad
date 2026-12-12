/**
  * Module: Mechanical station angle and loaded-height assertions.
  *
  * Author: Karim Aziiev <karim.aziiev@gmail.com>
  * License: GPL-3.0-or-later
  */
include <../scad/setup_station/mechanical/parameters.scad>
use <../scad/setup_station/mechanical/station.scad>
use <../scad/setup_station/station.scad>
use <../scad/lib/plist.scad>
ref = setup_corner_frames();
for (steer = [-25, -12, 0, 12, 25]) {
  arms = mechanical_arm_angles(steering=steer);
  f = setup_corner_frames(arms, steer);
  for (i = [0:1]) {
    side = i == 0 ? -1 : 1;
    yaw = mechanical_yaw_center(f[i], side);
    frame = plist_get("frame", mechanical_station_spec);
    gap = plist_get("rail_x", frame) - side * yaw[0];
    along = abs(yaw[1] - plist_get("center_y", frame));
    assert(gap >= 130 && gap <= 165 && along >= 50 && along <= plist_get("rail_segment_l", frame) - 50,
           "Loaded steering must stay within both slide travel envelopes");
    assert(abs(mechanical_wheel_center(f[i])[2]
               - mechanical_wheel_center(ref[i])[2]) < 0.001,
           "Loaded hub height must stay constant through steering");
  }
}
for (side = [-1, 1], heading = [-65, 0, 65], camber = [-10, 0, 10]) {
  n = [side * cos(heading) * cos(camber),
       side * sin(heading) * cos(camber), -sin(camber)];
  a = mechanical_angles([[200, 13, 40], [0, 1, 0], [0, 0, 1], n], side);
  assert(norm(a - [heading, camber]) < 1e-8,
         "Heading excludes translation and camber coupling");
}
assert(plist_get("bearing_od", mechanical_gauge_spec) == 8);
assert(plist_get("bearing_id", mechanical_gauge_spec) == 3);
assert(plist_get("division", mechanical_gauge_spec) <= 0.5);
assert(plist_get("hex_af", mechanical_gauge_spec) == 12);
echo("Mechanical station assertions passed");
