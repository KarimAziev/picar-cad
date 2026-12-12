/**
  * Module: Setup station at the RC suspension hub datums.
  *
  * Author: Karim Aziiev <karim.aziiev@gmail.com>
  * License: GPL-3.0-or-later
  */
include <parameters.scad>
include <../suspension/front_chassis/computed_params.scad>
include <../suspension/rear_axle/structure_params.scad>
include <../suspension/rear_axle/arm_hub_params.scad>
include <../suspension/rear_axle/hardware_params.scad>
use <../lib/plist.scad>
use <../suspension/front_linkage.scad>
use <../suspension/computed.scad>
use <../suspension/rear_chassis/computed_params.scad>
use <../suspension/rear_suspension_assembly.scad>
use <../suspension/chassis_dimensions.scad>
use <fixtures.scad>

/**
  ─────────────────────────────────────────────────────────────────────────────
  setup_front_corner_frame
  ─────────────────────────────────────────────────────────────────────────────
  Return one front hex-face frame from the suspension linkage.
  **Parameters:** `lower_angle`: This side's lower-arm angle. `bellcrank_angle`:
  Steering input. `side`: -1 left, +1 right. `hole`: Tie-rod hole index.
  **Returns:** [origin, fore/aft, up, outboard] in assembled vehicle coordinates.
 */
function setup_front_corner_frame(lower_angle=0,
                                   bellcrank_angle=0,
                                   side=1,
                                   hole=0) =
  let (pose = front_linkage_pose(lower_angle, bellcrank_angle, side, hole),
       d = plist_get("datums", pose),
       r = plist_get("rotation", pose),
       o = plist_get("lower_ball", pose) + r *
           (plist_get("hub", d) - plist_get("socket", d)
            + [rc_wheel_bearing_gap + rc_wheel_hex_h, 0, 0]),
       raw_n = r * [1, 0, 0],
       n = [side * raw_n[0], raw_n[1], raw_n[2]],
       forward = side * cross([0, 0, 1], n) / norm(cross([0, 0, 1], n)),
       up = side * cross(n, forward))
  [[side * o[0], o[1], o[2] + suspension_chassis_mount_h], forward, up, n];

/**
  ─────────────────────────────────────────────────────────────────────────────
  setup_corner_frames
  ─────────────────────────────────────────────────────────────────────────────
  Derive hex-face origins and target bases from the actual suspension datums.
  **Parameters:** `lower_angle`, `bellcrank_angle`, `hole`: Front linkage inputs.
  `rear_settings`: Complete rear suspension settings. `lower_angle` accepts
  a scalar or [left,right] arm angles for a common support plane.
  **Returns:** FL, FR, RL, RR frames, each [origin, fore/aft, up, outboard].
  Points use assembled vehicle axes. Targets are clocked with horizontal feet.
  Joint spacing must be zero.
 */
function setup_corner_frames(lower_angle=0,
                             bellcrank_angle=0,
                             hole=0,
                             rear_settings=rear_axle_settings) =
  let (layout = rear_chassis_layout(min_width=suspension_chassis_width()),
       rear = rear_suspension_wheel_reference_center(layout,
                                                     suspension_chassis_mount_h,
                                                     settings=rear_settings),
       wheel_offset = plist_get("width", rc_wheel_plist) / 2
                      - plist_get("mount_z", rc_wheel_plist),
       ry = front_chassis_y_joint_2_end + plist_get("min_y", layout) - rear[1])
  concat([for (side = [-1, 1])
    setup_front_corner_frame(is_list(lower_angle)
      ? lower_angle[(side + 1) / 2] : lower_angle,
      bellcrank_angle, side, hole)],
    [for (side = [-1, 1])
      [[side * (rear[0] - wheel_offset), ry, rear[2]],
       [0, 1, 0], [0, 0, 1], [side, 0, 0]]]);

/**
  ─────────────────────────────────────────────────────────────────────────────
  setup_frame_point
  ─────────────────────────────────────────────────────────────────────────────
  Transform a target-local point into vehicle coordinates.
  **Parameters:** `frame`: One setup_corner_frames() entry. `p`: Local [fore/aft, up, outboard].
 */
function setup_frame_point(frame, p) =
  frame[0] + frame[1] * p[0] + frame[2] * p[1] + frame[3] * p[2];

/**
  ─────────────────────────────────────────────────────────────────────────────
  setup_frame_matrix
  ─────────────────────────────────────────────────────────────────────────────
  Return a 4 by 4 target-to-vehicle transform.
  **Parameters:** `frame`: One setup_corner_frames() entry. Left-hand frames include reflection.
 */
function setup_frame_matrix(frame) =
  [for (i = [0:3]) i == 3 ? [0, 0, 0, 1]
    : [frame[1][i], frame[2][i], frame[3][i], frame[0][i]]];

/**
  ─────────────────────────────────────────────────────────────────────────────
  setup_plane_angles
  ─────────────────────────────────────────────────────────────────────────────
  Convert three plane touch-offs to wheel alignment angles in degrees.
  **Parameters:** `fore`, `aft`, `upper`: Signed global X readings on the metal
  face at (Y=+baseline/2,Z=0), (Y=-baseline/2,Z=0), (Y=0,Z=rise).
  `baseline`, `rise`: Actual horizontal/vertical probe spacing, mm.
  `side`: -1 left, +1 right.
  **Returns:** [heading, camber]. Heading positive toward vehicle left (+Z
  rotation); camber positive when wheel top leans outboard. Translation cancels.
 */
function setup_plane_angles(fore, aft, upper, baseline, rise, side) =
  assert(baseline > 0 && rise > 0 && abs(side) == 1)
  let (a = (fore - aft) / baseline,
       b = (upper - (fore + aft) / 2) / rise)
  [atan(-a), atan(side * b / sqrt(1 + a * a))];

/**
  ─────────────────────────────────────────────────────────────────────────────
  setup_ackermann_residual
  ─────────────────────────────────────────────────────────────────────────────
  Return cot(outer)-cot(inner)-track/wheelbase for a turn.
  **Parameters:** `inner`, `outer`: Positive wheel heading magnitudes relative
  to chassis, degrees. `track`: Steering-pivot track. `wheelbase`: Axle spacing.
  **Behavior:** Zero denotes ideal low-speed Ackermann; straight ahead is invalid.
 */
function setup_ackermann_residual(inner, outer, track, wheelbase) =
  assert(inner > 0 && outer > 0 && inner < 90 && outer < 90)
  assert(track > 0 && wheelbase > 0)
  1 / tan(outer) - 1 / tan(inner) - track / wheelbase;

/**
  ─────────────────────────────────────────────────────────────────────────────
  setup_station
  ─────────────────────────────────────────────────────────────────────────────
  Display hub targets and their independently leveled support platforms.
  **Parameters:** `pl`: Complete station preset. `lower_angle`,
  `bellcrank_angle`, `hole`: Front linkage inputs. `rear_settings`: Rear settings.
  `show_targets`, `show_platforms`, `show_board`, `show_jacks`, `show_probe`,
  `show_hardware`:
  Independent visibility controls. Board is a purchased rigid reference slab.
  **Behavior:** The preview fits platforms to each ball's tangent plane. Set
  physical screw heights from loaded chassis/axle measurements, not this pose.
 */
module setup_station(pl=setup_station_spec,
                     lower_angle=0,
                     bellcrank_angle=0,
                     hole=0,
                     rear_settings=rear_axle_settings,
                     show_targets=true,
                     show_platforms=true,
                     show_board=true,
                     show_jacks=false,
                     show_probe=false,
                     show_hardware=true) {
  frames = setup_corner_frames(lower_angle, bellcrank_angle, hole, rear_settings);
  targets = plist_get("targets", pl);
  enabled = plist_get("corner_enabled", pl);
  platform = plist_get("platform", pl);
  ps = plist_get("size", platform);
  skin = plist_get("skin_h", platform);
  balls = [for (i = [0:3]) setup_frame_point(frames[i], setup_ball_center(targets[i]))];
  reference = setup_corner_frames(0, 0, hole, rear_settings);
  ground = min([for (i = [0:3])
    setup_frame_point(reference[i], setup_ball_center(targets[i]))[2]
    - plist_get("ball_d", targets[i]) / 2]);
  board_z = is_undef(plist_get("board_z", pl))
            ? ground - plist_get("board_drop", pl)
            : plist_get("board_z", pl);
  margin = plist_get("board_margin", pl);
  min_x = min([for (p = balls) p[0]]) - margin;
  max_x = max([for (p = balls) p[0]]) + margin;
  min_y = min([for (p = balls) p[1]]) - margin;
  max_y = max([for (p = balls) p[1]]) + margin;
  assert(len(targets) == 4 && len(enabled) == 4);
  for (i = [0:3]) {
    if (enabled[i]) {
      if (show_targets) {
        color(i < 2 ? "#dc852e" : "#368d9b") {
          multmatrix(setup_frame_matrix(frames[i])) {
            setup_target(pl=targets[i], show_hardware=show_hardware);
            if (show_hardware && i < 2) {
              // Front stub and hex share the target's clocked axle frame.
              translate([0, 0, -rc_wheel_hex_h]) {
                rotate([0, 0, plist_get("hex_angle", targets[i])]) {
                  cylinder(d=plist_get("hex_af", plist_get("wheel", targets[i]))
                             / cos(30), h=rc_wheel_hex_h, $fn=6);
                }
              }
              translate([0, 0, -rc_wheel_hex_h - rc_wheel_bearing_gap]) {
                cylinder(d=4, h=rc_wheel_hex_h + rc_wheel_bearing_gap + 6.5,
                         $fn=32);
              }
            }
          }
        }
      }
      if (show_platforms) {
        bottom = balls[i][2] - plist_get("ball_d", targets[i]) / 2 - skin - ps[2];
        assert(bottom > board_z + 5, "Increase board_drop for platform clearance");
        assert(bottom + ps[2] - board_z < plist_get("screw_l", platform),
               "Platform screw is too short for this pose");
        translate([balls[i][0] - ps[0] / 2, balls[i][1] - ps[1] / 2, bottom]) {
          color("#45556b") {
            setup_platform(pl=platform, show_hardware=show_hardware);
          }
          if (show_hardware) {
            for (p = setup_platform_bolts(platform)) {
              color("silver") {
                translate([p[0], p[1], board_z - bottom]) {
                  cylinder(d=plist_get("bolt_d", platform) - 0.4,
                           h=bottom + ps[2] - board_z, $fn=32);
                  cylinder(d=plist_get("screw_tip_d", platform), h=2, $fn=32);
                }
              }
            }
          }
        }
      }
    }
  }
  if (show_board) {
    color("#b5b9bd") {
      translate([min_x, min_y, board_z - plist_get("board_h", pl)]) {
        cube([max_x - min_x, max_y - min_y, plist_get("board_h", pl)]);
      }
    }
  }
  if (show_probe) {
    // Portable bridge placed outboard of the front-right target.
    probe = plist_get("probe", pl);
    width = plist_get("baseline", probe) + plist_get("rail", probe);
    translate([frames[1][0][0] + plist_get("face_z", targets[1]) + 40,
               frames[1][0][1] - width / 2, board_z]) {
      rotate([0, 0, 90]) {
        color("#617650") {
          setup_probe_bridge(pl=plist_put("hub_h", frames[1][0][2] - board_z,
                                          probe));
        }
      }
    }
  }
  if (show_jacks) {
    jp = plist_get("jack", pl);
    for (p = plist_get("jack_positions", pl)) {
      assert(p[2] - board_z < plist_get("screw_l", jp));
      translate([p[0], p[1], board_z]) {
        setup_jack(pl=jp, anchor=[0, 0, 1]);
        if (show_hardware) {
          color("silver") {
            cylinder(d=plist_get("bolt_d", jp) - 0.4,
                     h=p[2] - board_z - plist_get("pad_h", jp) / 2, $fn=32);
          }
        }
      }
      translate(p) {
        setup_jack(pl=jp, pad=true, anchor=[0, 0, -1]);
      }
    }
  }
}
