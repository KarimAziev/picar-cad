/**
  * Module: Mechanical station at the RC vehicle's solved wheel centers.
  *
  * Author: Karim Aziiev <karim.aziiev@gmail.com>
  * License: GPL-3.0-or-later
  */
include <parameters.scad>
include <../../suspension/rear_axle/structure_params.scad>
use <../../lib/plist.scad>
use <../station.scad>
use <parts.scad>

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_wheel_center
  ─────────────────────────────────────────────────────────────────────────────
  Return the tire center at its actual offset from a hex-face frame.
  **Parameters:** `frame`: setup_corner_frames entry. `pl`: Gauge preset.
 */
function mechanical_wheel_center(frame, pl=mechanical_gauge_spec) =
  let (wheel = plist_get("wheel", pl))
  frame[0] + frame[3] * (plist_get("width", wheel) / 2
                         - plist_get("mount_z", wheel));

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_angles
  ─────────────────────────────────────────────────────────────────────────────
  Return [absolute heading, camber] in degrees from a hub frame.
  **Parameters:** `frame`: Hub frame. `side`: -1 left, +1 right.
  Heading is positive left; positive camber leans the wheel top outboard.
 */
function mechanical_angles(frame, side) =
  [atan2(side * frame[3][1], side * frame[3][0]), -asin(frame[3][2])];

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_yaw_center
  ─────────────────────────────────────────────────────────────────────────────
  Locate the yaw spindle at the camber-pivot height, in vehicle coordinates.
  **Parameters:** `frame`: Hub frame. `side`: -1 left, +1 right.
  `pl`: Complete gauge preset. The spindle offset follows wheel heading, while
  the floating base's scale zero remains parallel to the chassis.
 */
function mechanical_yaw_center(frame, side, pl=mechanical_gauge_spec) =
  let (a = mechanical_angles(frame, side)[0])
  mechanical_wheel_center(frame, pl)
  + side * plist_get("yaw_offset", pl) * [cos(a), sin(a), 0];

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_table_z
  ─────────────────────────────────────────────────────────────────────────────
  Return the common table height in vehicle coordinates.
  **Parameters:** `pl`: Complete station preset. `reference`: Four neutral frames.
  An undef table_z uses the front-left nominal tire ground for packaging.
 */
function mechanical_table_z(pl, reference) =
  let (z = plist_get("table_z", pl), gauges = plist_get("gauges", pl),
       wheel = plist_get("wheel", gauges[0]))
  is_undef(z)
    ? mechanical_wheel_center(reference[0], gauges[0])[2]
      - plist_get("tire_d", wheel) / 2
    : z;

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_corner_spec
  ─────────────────────────────────────────────────────────────────────────────
  Return a gauge preset with the requested or CAD-derived loaded hub height.
  **Parameters:** `i`: Corner index FL,FR,RL,RR. `pl`: Station preset.
  `reference`: Neutral hub frames used to derive packaging dimensions.
 */
function mechanical_corner_spec(i, pl, reference) =
  let (g = plist_get("gauges", pl)[i], h = plist_get("loaded_h", pl)[i])
  plist_merge(g, ["pivot_h", is_undef(h)
    ? mechanical_wheel_center(reference[i], g)[2] - mechanical_table_z(pl, reference)
    : h]);

function _mg_center_z(arm, steering, i, hole, rear) =
  mechanical_wheel_center(setup_front_corner_frame(arm, steering,
                                                   i == 0 ? -1 : 1, hole))[2];

function _mg_solve_height(target, arm, steering, i, hole, rear, n=3) =
  n == 0 ? arm
  : let (z = _mg_center_z(arm, steering, i, hole, rear),
         dz = (_mg_center_z(arm + 0.1, steering, i, hole, rear) - z) / 0.1)
    assert(abs(dz) > 0.1, "Hub-height solver at suspension singularity")
    _mg_solve_height(target, arm + (target - z) / dz,
                     steering, i, hole, rear, n - 1);

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_arm_angles
  ─────────────────────────────────────────────────────────────────────────────
  Solve independent front arm angles with each hub held at its loaded height.
  **Parameters:** `pl`: Station preset. `arm`: Neutral lower-arm reference angle.
  `steering`: Bellcrank CAD input, degrees. `hole`: Tie-rod hole index.
  `rear`: Complete rear suspension settings.
  **Returns:** [left,right] lower-arm angles. The physical vehicle retains its
  springs and payload; this is a constrained CAD pose, not a servo calibration.
 */
function mechanical_arm_angles(pl=mechanical_station_spec,
                                arm=0,
                                steering=0,
                                hole=0,
                                rear=rear_axle_settings) =
  let (ref = setup_corner_frames(arm, 0, hole, rear),
       table = mechanical_table_z(pl, ref))
  [for (i = [0:1])
    steering == 0 && is_undef(plist_get("loaded_h", pl)[i])
    ? arm
    : _mg_solve_height(table + plist_get("pivot_h", mechanical_corner_spec(i, pl, ref)),
                     arm, steering, i, hole, rear)];

// Heads are recessed underneath the reference frame. Thread graphics omitted.
module _mg_m3(l, head_h=3) {
  color("#b6bec6") {
    cylinder(d=3, h=l, $fn=20);
    translate([0, 0, -head_h]) {
      cylinder(d=5.5, h=head_h, $fn=32);
    }
  }
}

module _mg_nut(washer=true) {
  color("#b6bec6") {
    difference() {
      union() {
        cylinder(d=5.5 / cos(30), h=2.4, $fn=6);
        if (washer) {
          translate([0, 0, -0.5]) { cylinder(d=7, h=0.5, $fn=32); }
        }
      }
      translate([0, 0, -0.6]) { cylinder(d=3.2, h=3.2, $fn=20); }
    }
  }
}

module _mg_washer() {
  color("#b6bec6") {
    difference() {
      cylinder(d=7, h=0.5, $fn=32);
      translate([0, 0, -0.1]) { cylinder(d=3.2, h=0.7, $fn=24); }
    }
  }
}

// Retained wheel nut, positioned at the printed carrier's clamp face.
module _mg_wheel_nut(pl) {
  wheel = plist_get("wheel", pl);
  face = plist_get("mount_z", wheel) - plist_get("width", wheel) / 2;
  color("#555b60") {
    translate([face + plist_get("clamp_h", pl), 0, 0]) {
      rotate([0, 90, 0]) {
        difference() {
          cylinder(d=7 / cos(30), h=2.5, $fn=6);
          translate([0, 0, -0.1]) { cylinder(d=4.2, h=2.7, $fn=32); }
        }
      }
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_joint_hardware
  ─────────────────────────────────────────────────────────────────────────────
  Display M3 fasteners at the registered joint cutout datums.
  **Parameters:** `pl`: Complete gauge preset. `part`: base or yoke joints.
  **Behavior:** The eight clamp screws per stand use washers. The two lateral
  preload screws press directly on their locating keys and use captive nuts.
 */
module mechanical_joint_hardware(pl=mechanical_gauge_spec, part="base") {
  assert(part == "base" || part == "yoke");
  if (part == "base") {
    m = plist_get("guide_mount", pl);
    top = plist_get("foot_pos", m)[2] + plist_get("foot_size", m)[2];
    for (p = plist_get("bolt_xy", m)) {
      translate([p[0], p[1], plist_get("bolt_head_z", m)]) {
        _mg_m3(plist_get("bolt_l", m));
      }
      translate([p[0], p[1], top + 0.5]) { _mg_nut(); }
    }
    p = plist_get("preload_pos", m);
    translate(p) { rotate([0, 90, 0]) { _mg_m3(plist_get("preload_l", m)); } }
    translate([plist_get("nut_x", m), p[1], p[2]]) {
      rotate([0, 90, 0]) { _mg_nut(washer=false); }
    }
  } else {
    b = plist_get("pivot_h", pl) - 21;
    m = plist_get("rotor_mount", pl);
    cm = plist_get("cheek_mount", pl);
    t = plist_get("trunnion_y", pl);
    dx = -plist_get("yaw_offset", pl);
    for (p = plist_get("bolt_xy", m)) {
      z = b + plist_get("bridge_h", m);
      translate([p[0], p[1], z + 0.5]) {
        rotate([180, 0, 0]) { _mg_m3(plist_get("bolt_l", m)); }
      }
      translate([p[0], p[1], z]) { _mg_washer(); }
      translate([p[0], p[1], b - 2.4]) { _mg_nut(washer=false); }
    }
    pp = plist_get("preload_pos", m) + [0, 0, b];
    translate(pp) { rotate([0, -90, 0]) { _mg_m3(plist_get("preload_l", m)); } }
    translate([plist_get("nut_x", m), pp[1], pp[2]]) {
      rotate([0, 90, 0]) { _mg_nut(washer=false); }
    }
    for (side = [-1, 1], x = plist_get("bolt_x", cm)) {
      z = b + plist_get("bolt_z", cm);
      outer_y = side > 0 ? t + 5 : -t - 7.5;
      translate([dx + x, outer_y + side * 0.5, z]) {
        rotate([side > 0 ? 90 : -90, 0, 0]) {
          _mg_m3(plist_get("bolt_l", cm)[side > 0 ? 1 : 0]);
        }
      }
      translate([dx + x, outer_y, z]) {
        rotate([side > 0 ? -90 : 90, 0, 0]) { _mg_washer(); }
      }
      translate([dx + x, side * plist_get("nut_y", cm), z]) {
        rotate([side > 0 ? -90 : 90, 0, 0]) { _mg_nut(washer=false); }
      }
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_corner
  ─────────────────────────────────────────────────────────────────────────────
  Assemble one free-sliding stand, relative to its yaw-axis/table origin.
  **Parameters:** `pl`: Complete gauge preset. `heading`: Absolute heading.
  `camber`: Outward wheel-top angle. `show_hardware`: Bearings, spacers and bolts.
  `show_base`, `show_gauge`: Independent printed-part visibility.
 */
module mechanical_corner(pl=mechanical_gauge_spec,
                          heading=0,
                          camber=0,
                          show_hardware=true,
                          show_base=true,
                          show_gauge=true) {
  h = plist_get("pivot_h", pl);
  t = plist_get("trunnion_y", pl);
  dx = -plist_get("yaw_offset", pl);
  assert(abs(heading) <= plist_get("yaw_limit", pl));
  assert(abs(camber) <= plist_get("camber_limit", pl));
  if (show_base) {
    mechanical_base(pl, show_marks=true);
    mechanical_guide(pl);
  }
  rotate([0, 0, heading]) {
    if (show_gauge) {
      mechanical_yoke(pl, show_marks=true);
      translate([dx, 0, h]) {
        rotate([0, camber, 0]) {
          color("#398798") {
            mechanical_hub(pl);
          }
          color("#c23528") {
            translate([0, -t - 8, 0]) {
              rotate([90, 0, 0]) {
                mechanical_pointer(pl);
              }
            }
          }
        }
      }
    }
    if (show_hardware) {
      mechanical_joint_hardware(pl, "yoke");
      translate([dx, 0, h]) {
        rotate([0, camber, 0]) { _mg_wheel_nut(pl); }
      }
      for (top = [false, true]) {
        translate([0, 0, top ? 12.5 : 4.5]) {
          rotate([top ? 180 : 0, 0, 0]) {
            mechanical_bearing(pl);
          }
        }
      }
      for (s = [[4, 0.5], [7.5, 2], [12.5, 0.5]]) {
        translate([0, 0, s[0]]) {
          mechanical_spacer(s[1], pl);
        }
      }
      for (side = [-1, 1]) {
        translate([dx, side * (t + 1), h]) {
          rotate([side > 0 ? -90 : 90, 0, 0]) {
            mechanical_bearing(pl);
          }
        }
      }
      for (s = [[t, 1], [t + 4, 2], [-t - 1, 1], [-t - 8, 4]]) {
        translate([dx, s[0], h]) {
          rotate([-90, 0, 0]) {
            mechanical_spacer(s[1], pl);
          }
        }
      }
      // Both camber screws enter from outside; their nuts are captive in the carrier.
      translate([dx, t + 6.5, h]) {
        rotate([90, 0, 0]) { _mg_m3(14); }
      }
      translate([dx, -t - 11, h]) {
        rotate([-90, 0, 0]) { _mg_m3(20); }
      }
      translate([dx, t + 6, h]) {
        rotate([-90, 0, 0]) { _mg_washer(); }
      }
      translate([dx, -t - 10.5, h]) {
        rotate([90, 0, 0]) { _mg_washer(); }
      }
      translate([dx, 0, h]) {
        rotate([0, camber, 0]) {
          for (side = [-1, 1]) {
            translate([0, side * (t - 5 + plist_get("nut_pocket_h", pl) - 2.4), 0]) {
              rotate([side > 0 ? -90 : 90, 0, 0]) { _mg_nut(washer=false); }
            }
          }
        }
      }
    }
  }
  if (show_hardware) {
    mechanical_joint_hardware(pl, "base");
    translate([0, 0, 3]) {
      _mg_m3(14);
    }
    translate([0, 0, 13.5]) {
      _mg_nut();
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_reference_frame
  ─────────────────────────────────────────────────────────────────────────────
  Assemble the rectangular chassis-direction reference frame on Z=0.
  **Parameters:** `pl`: Complete frame preset. `show_hardware`: Joint bolts/nuts.
 */
module mechanical_reference_frame(pl=mechanical_frame_spec,
                                   show_hardware=true) {
  x = plist_get("rail_x", pl);
  cy = plist_get("center_y", pl);
  l = plist_get("rail_segment_l", pl);
  cross_l = (2 * x + 20) / 3;
  color("#4b6377") {
    for (side = [-1, 1], half = [-1, 0]) {
      translate([side * x - 18, cy + half * l, 0]) {
        mechanical_frame_part("rail", pl);
      }
    }
    for (side = [-1, 1], dx = [-14, 14]) {
      translate([side * x + dx - 4, cy - 20, 4]) {
        mechanical_frame_part("rail_splice", pl);
      }
    }
    for (end = [-1, 1], j = [0:2]) {
      translate([-x - 10 + j * cross_l, cy + end * (l - 10) - 10, 10]) {
        mechanical_frame_part("crossbar", pl);
      }
    }
    for (end = [-1, 1], j = [1:2]) {
      translate([-x - 10 + j * cross_l - 20,
                 cy + end * (l - 10) - 10, 18]) {
        mechanical_frame_part("cross_splice", pl);
      }
    }
  }
  if (show_hardware) {
    for (side = [-1, 1], dx = [-14, 14], dy = [-10, 10]) {
      translate([side * x + dx, cy + dy, 3]) {
        _mg_m3(8);
        translate([0, 0, 5.5]) { _mg_nut(); }
      }
    }
    for (end = [-1, 1], side = [-1, 1], dy = [-5, 5]) {
      translate([side * x, cy + end * (l - 10) + dy, 3]) {
        _mg_m3(20);
        translate([0, 0, 15.5]) { _mg_nut(); }
      }
    }
    for (end = [-1, 1], j = [1:2], dx = [-10, 10], dy = [-5, 5]) {
      translate([-x - 10 + j * cross_l + dx,
                 cy + end * (l - 10) + dy, 13]) {
        _mg_m3(14);
        translate([0, 0, 9.5]) { _mg_nut(); }
      }
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_station
  ─────────────────────────────────────────────────────────────────────────────
  Display four bearing stands and the chassis-direction reference frame.
  **Parameters:** `pl`: Complete station preset. `arm`: Neutral suspension angle.
  `steering`: CAD bellcrank angle. `hole`: Steering hole. `rear`: Rear settings.
  `show_gauges`, `show_bases`, `show_frame`, `show_hardware`: Visibility toggles.
  **Behavior:** Front hub heights stay constant as the linkage steers. Rear
  height settings must agree with the rear axle pose for a common table plane.
 */
module mechanical_station(pl=mechanical_station_spec,
                           arm=0,
                           steering=0,
                           hole=0,
                           rear=rear_axle_settings,
                           show_gauges=true,
                           show_bases=true,
                           show_frame=true,
                           show_hardware=true) {
  reference = setup_corner_frames(arm, 0, hole, rear);
  arms = mechanical_arm_angles(pl, arm, steering, hole, rear);
  frames = setup_corner_frames(arms, steering, hole, rear);
  table = mechanical_table_z(pl, reference);
  frame_spec = plist_get("frame", pl);
  for (i = [0:3]) {
    if (plist_get("corner_enabled", pl)[i]) {
      g = mechanical_corner_spec(i, pl, reference);
      p = mechanical_wheel_center(frames[i], g);
      side = i % 2 == 0 ? -1 : 1;
      a = mechanical_angles(frames[i], side);
      assert(abs(p[2] - table - plist_get("pivot_h", g)) < 0.02,
             "Measured hub height and CAD suspension pose disagree");
      yaw = mechanical_yaw_center(frames[i], side, g);
      separation = plist_get("rail_x", frame_spec) - side * yaw[0];
      along = abs(yaw[1] - plist_get("center_y", frame_spec));
      assert(!show_frame || (separation >= 130 && separation <= 165),
             "Transverse guide outside its verified travel envelope");
      assert(!show_frame || (along >= 50
             && along <= plist_get("rail_segment_l", frame_spec) - 50),
             "Longitudinal guide reaches a rail flange or joint");
      translate([yaw[0], yaw[1], table]) {
        rotate([0, 0, side < 0 ? 180 : 0]) {
          mechanical_corner(g, a[0], a[1], show_hardware,
                             show_bases, show_gauges);
        }
      }
      if (show_frame && show_bases) {
        color("#7098ad") {
          translate([side * plist_get("rail_x", frame_spec), yaw[1], table]) {
            mechanical_carriage(g, frame_spec);
          }
        }
      }
    }
  }
  if (show_frame) {
    translate([0, 0, table]) {
      mechanical_reference_frame(frame_spec, show_hardware);
    }
  }
}
