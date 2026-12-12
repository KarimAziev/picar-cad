/**
  * Module: Setup station geometry and measurement assertions.
  *
  * Author: Karim Aziiev <karim.aziiev@gmail.com>
  * License: GPL-3.0-or-later
  */
include <../scad/setup_station/parameters.scad>
include <../scad/suspension/rear_axle/structure_params.scad>
use <../scad/setup_station/station.scad>
use <../scad/setup_station/fixtures.scad>
use <../scad/suspension/front_linkage.scad>
use <../scad/suspension/rc_wheels.scad>
use <../scad/lib/plist.scad>

f = setup_corner_frames();
r = setup_target_radius();
offset = plist_get("width", rc_wheel_plist) / 2
         - plist_get("mount_z", rc_wheel_plist);
assert(norm(setup_frame_point(f[1], [0, 0, offset])
            - (rc_front_wheel_reference_center()
               + [0, 0, suspension_chassis_mount_h])) < 1e-6,
       "Front target shares the wheel center and hex datum");
for (i = [0:3]) {
  assert(abs(f[i][1][2]) < 1e-6, "Both feet share the contact plane");
  assert(abs(norm(f[i][1]) - 1) < 1e-6);
  assert(abs(f[i][1] * f[i][2]) < 1e-6);
  assert(abs(f[i][2] * f[i][3]) < 1e-6);
}
assert(f[0][0][0] == -f[1][0][0]);
assert(f[2][0][0] == -f[3][0][0]);
assert(f[0][0][1] > f[2][0][1], "Front is vehicle +Y");
assert(setup_ball_center()[2] == offset, "Load path shares wheel offset");
custom = plist_merge(setup_target_spec, ["loaded_radius", 30]);
assert(setup_ball_center(custom)[1] - setup_ball_center()[1] == r - 30);
assert(norm(setup_corner_frames(10)[1][0] - f[1][0]) > 1,
       "Fixture follows suspension travel");
assert(norm(setup_corner_frames(0, 10)[1][3] - f[1][3]) > 0.01,
       "Fixture follows steering");
for (heading = [-35, -5, 0, 15, 35], camber = [-6, 0, 4], side = [-1, 1]) {
  a = -tan(heading);
  b = side * tan(camber) * sqrt(1 + a * a);
  angles = setup_plane_angles(23 + a * 50, 23 - a * 50,
                              23 + b * 70, 100, 70, side);
  assert(norm(angles - [heading, camber]) < 1e-6,
         "Touch-off reconstruction includes steering/camber coupling");
}
inner = 25;
outer = atan(1 / (1 / tan(inner) + 180 / 270));
assert(abs(setup_ackermann_residual(inner, outer, 180, 270)) < 1e-6);
assert(setup_target_size()[0] < 220 && setup_target_size()[1] < 220,
       "Target fits a 220 mm print bed");
echo("Setup station assertions passed", "hex_frames", f);
