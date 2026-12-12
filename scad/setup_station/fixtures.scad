/**
  * Module: Hub targets, slip platforms and chassis jacks.
  *
  * Author: Karim Aziiev <karim.aziiev@gmail.com>
  * License: GPL-3.0-or-later
  */
include <parameters.scad>
use <../lib/plist.scad>
use <../lib/transforms.scad>

/**
  ─────────────────────────────────────────────────────────────────────────────
  setup_target_radius
  ─────────────────────────────────────────────────────────────────────────────
  Return hub-to-contact distance in mm.
  **Parameters:** `pl`: Complete target preset; undef loaded_radius selects the
  wheel's nominal radius for a packaging preview, without modeling tire sag.
 */
function setup_target_radius(pl=setup_target_spec) =
  let (r = plist_get("loaded_radius", pl))
  is_undef(r) ? plist_get("tire_d", plist_get("wheel", pl)) / 2 : r;

/**
  ─────────────────────────────────────────────────────────────────────────────
  setup_ball_center
  ─────────────────────────────────────────────────────────────────────────────
  Locate the midpoint of the two support balls in target coordinates.
  **Parameters:** `pl`: Complete target preset.
  **Returns:** [fore/aft, up, outboard]. Axial position follows tire center
  relative to its hex face, preserving the nominal vertical load lever arm.
 */
function setup_ball_center(pl=setup_target_spec) =
  let (w = plist_get("wheel", pl))
  [0, -setup_target_radius(pl) + plist_get("ball_d", pl) / 2,
   plist_get("width", w) / 2 - plist_get("mount_z", w)];

/**
  ─────────────────────────────────────────────────────────────────────────────
  setup_target_min_z
  ─────────────────────────────────────────────────────────────────────────────
  Return the inboard limit of the target reference box.
  **Parameters:** `pl`: Complete target preset.
 */
function setup_target_min_z(pl=setup_target_spec) =
  min(-plist_get("hex_depth", pl),
      setup_ball_center(pl)[2] - plist_get("ball_d", pl) / 2 - 2);

/**
  ─────────────────────────────────────────────────────────────────────────────
  setup_target_size
  ─────────────────────────────────────────────────────────────────────────────
  Return the target reference-box dimensions in millimeters.
  **Parameters:** `pl`: Complete target preset. The box includes the contact-plane datum.
 */
function setup_target_size(pl=setup_target_spec) =
  [plist_get("toe_span", pl) + plist_get("rail_w", pl),
   setup_target_radius(pl) + plist_get("camber_span", pl)
   + plist_get("rail_w", pl) / 2,
   plist_get("face_z", pl) - setup_target_min_z(pl)];

/**
  ─────────────────────────────────────────────────────────────────────────────
  setup_target
  ─────────────────────────────────────────────────────────────────────────────
  Create a hub target with nut access and two bonded steel-ball seats.
  **Parameters:**
  - `pl`: Complete target preset.
  - `anchor`: Reference-box anchor; undef preserves the hex-face origin.
  - `slot_mode`: Emit axle, hex, nut-access and face-fastener cutouts.
  - `show_hardware`: Show ball, metal face strips and wheel nut.
  **Behavior:** Local X is fore/aft, Y is up, Z is outboard. Hex face is Z=0;
  hub center is X=Y=0. Reference box excludes hardware. Print face-down using printable.scad. Use one machined T face or butt the coplanar metal strips.
 */
module setup_target(pl=setup_target_spec,
                    anchor=undef,
                    slot_mode=false,
                    show_hardware=false) {
  wheel = plist_get("wheel", pl);
  depth = plist_get("hex_depth", pl);
  face = plist_get("face_z", pl);
  clamp = plist_get("clamp_h", pl);
  access = plist_get("nut_access_d", pl);
  boss = plist_get("boss_d", pl);
  span = plist_get("toe_span", pl);
  rise = plist_get("camber_span", pl);
  rail = plist_get("rail_w", pl);
  web = plist_get("web_h", pl);
  ball = plist_get("ball_d", pl);
  feet = plist_get("foot_spacing", pl);
  embed = plist_get("ball_embed", pl);
  bc = setup_ball_center(pl);
  size = setup_target_size(pl);
  radius = setup_target_radius(pl);
  pitch = plist_get("face_bolt_pitch", pl);
  assert(depth > 0 && clamp > 0 && face > clamp && web > 0);
  assert(boss > plist_get("hex_af", wheel) / cos(30) + 2);
  assert(rail > access + 4 && span > 2 * pitch && rise > pitch);
  assert(feet > boss && feet + rail < span);
  assert(radius > boss / 2 + ball && embed > 0 && embed <= ball / 2);
  assert(bc[2] - ball / 2 >= -depth - 4,
         "Ball support needs more inboard clearance for this wheel offset");
  $fn = plist_get("fn", pl);
  module holes() {
    translate([0, 0, setup_target_min_z(pl) - 0.01]) {
      cylinder(d=plist_get("axle_d", wheel),
               h=face - setup_target_min_z(pl) + 0.02);
      rotate([0, 0, plist_get("hex_angle", pl)]) {
        cylinder(d=(plist_get("hex_af", wheel)
                     + plist_get("hex_clearance", pl)) / cos(30),
                 h=-setup_target_min_z(pl) + 0.01, $fn=6);
      }
    }
    translate([0, 0, clamp]) {
      cylinder(d=access, h=face + 1);
    }
    for (p = [[-pitch, 0], [pitch, 0], [0, pitch]]) {
      translate([p[0], p[1], -depth - 1]) {
        cylinder(d=plist_get("face_bolt_d", pl),
                 h=face + depth + plist_get("metal_h", pl) + 2);
      }
    }
  }
  module body() {
    difference() {
      union() {
        translate([-size[0] / 2, -rail / 2, face - web]) {
          cube([size[0], rail, web]);
        }
        translate([-rail / 2, -radius + ball - embed, face - web]) {
          cube([rail, radius - ball + embed + rise + rail / 2, web]);
        }
        translate([0, 0, -depth]) {
          cylinder(d=boss, h=face + depth);
        }
        // Outboard gussets clear the upright and its lower ball sockets.
        hull() {
          translate([0, 0, face - web]) {
            cylinder(d=boss, h=web);
          }
          translate([-(feet + rail) / 2, -radius + ball - embed, face - web]) {
            cube([feet + rail, ball + 2, web]);
          }
        }
        translate([-(feet + rail) / 2, -radius + ball - embed,
                   setup_target_min_z(pl)]) {
          cube([feet + rail, ball + 2, face - setup_target_min_z(pl)]);
        }
      }
      holes();
      for (x = [-feet / 2, feet / 2]) {
        translate(bc + [x, 0, 0]) {
          sphere(d=ball + plist_get("ball_clearance", pl));
        }
      }
    }
  }
  module content() {
    if (slot_mode) {
      holes();
    } else {
      body();
      if (show_hardware) {
        color("silver") {
          for (x = [-feet / 2, feet / 2]) {
            translate(bc + [x, 0, 0]) {
              sphere(d=ball);
            }
          }
          difference() {
            union() {
              translate([-size[0] / 2, -rail / 2, face]) {
                cube([size[0], rail, plist_get("metal_h", pl)]);
              }
              translate([-rail / 2, rail / 2, face]) {
                cube([rail, rise, plist_get("metal_h", pl)]);
              }
            }
            holes();
          }
          translate([0, 0, clamp]) {
            difference() {
              cylinder(d=7 / cos(30), h=2.5, $fn=6);
              cylinder(d=4.2, h=3);
            }
          }
        }
      }
    }
  }
  if (is_undef(anchor)) {
    content();
  } else {
    with_anchor(size=size, anchor=anchor) {
      translate([size[0] / 2, radius, -setup_target_min_z(pl)]) {
        content();
      }
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  setup_platform_bolts
  ─────────────────────────────────────────────────────────────────────────────
  Return the three platform screw centers as XY pairs.
  **Parameters:** `pl`: Complete platform preset.
 */
function setup_platform_bolts(pl=setup_platform_spec) =
  let (s = plist_get("size", pl), e = plist_get("edge", pl))
  [[e, e], [s[0] - e, e], [s[0] / 2, s[1] - e]];

/**
  ─────────────────────────────────────────────────────────────────────────────
  setup_platform
  ─────────────────────────────────────────────────────────────────────────────
  Print a three-screw slip-platform carrier.
  **Parameters:** `pl`: Platform preset. `anchor`: Box anchor.
  `slot_mode`: Emit screw bores and top nut pockets.
  `show_hardware`: Show the steel/PTFE top sheet.
  **Behavior:** Screw tips bear on a rigid board; metal jam nuts lock the height.
  Top sheet is removable for access to the top-loading nut pockets.
 */
module setup_platform(pl=setup_platform_spec,
                      anchor=[1, 1, 1],
                      slot_mode=false,
                      show_hardware=false) {
  s = plist_get("size", pl);
  nh = plist_get("nut_h", pl);
  af = plist_get("nut_af", pl);
  assert(s[2] > nh + 3 && plist_get("edge", pl) > af);
  $fn = plist_get("fn", pl);
  module slots() {
    for (p = setup_platform_bolts(pl)) {
      translate([p[0], p[1], -0.01]) {
        cylinder(d=plist_get("bolt_d", pl), h=s[2] + 0.02);
      }
      translate([p[0], p[1], s[2] - nh]) {
        cylinder(d=af / cos(30), h=nh + 0.01, $fn=6);
      }
    }
  }
  with_anchor(size=s, anchor=anchor) {
    if (slot_mode) {
      slots();
    } else {
      difference() {
        cube(s);
        slots();
      }
      if (show_hardware) {
        color("silver") {
          translate([0, 0, s[2]]) {
            cube([s[0], s[1], plist_get("skin_h", pl)]);
          }
        }
      }
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  setup_jack
  ─────────────────────────────────────────────────────────────────────────────
  Create a chassis-support screw base or its swivel-pad cap.
  **Parameters:** `pl`: Jack preset. `anchor`: Reference-box anchor.
  `pad`: Select the cap with a blind screw-end socket.
  `slot_mode`: Emit mounting bore and nut pocket, or cap socket.
  **Behavior:** Base traps a metal nut from above; add a jam nut to the screw.
 */
module setup_jack(pl=setup_jack_spec,
                  anchor=[1, 1, 1],
                  pad=false,
                  slot_mode=false) {
  s = pad ? [plist_get("pad_d", pl), plist_get("pad_d", pl),
             plist_get("pad_h", pl)] : plist_get("size", pl);
  nh = plist_get("nut_h", pl);
  $fn = plist_get("fn", pl);
  module slots() {
    translate([s[0] / 2, s[1] / 2, -0.01]) {
      cylinder(d=plist_get("bolt_d", pl), h=pad ? s[2] / 2 : s[2] + 0.02);
      if (!pad) {
        translate([0, 0, s[2] - nh]) {
          cylinder(d=plist_get("nut_af", pl) / cos(30), h=nh + 1, $fn=6);
        }
      }
    }
  }
  with_anchor(size=s, anchor=anchor) {
    if (slot_mode) {
      slots();
    } else {
      difference() {
        cube(s);
        slots();
      }
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  setup_probe_bridge
  ─────────────────────────────────────────────────────────────────────────────
  Create a fixed three-probe comparator stand for plane touch-offs.
  **Parameters:** `pl`: Complete probe preset. `anchor`: Envelope anchor.
  `slot_mode`: Emit three horizontal stem bores and M3 tap pilots.
  **Behavior:** Probe axes run along Y. Two probes share hub_h with baseline
  spacing along X; the upper probe is centered, rise above them. Drill bores
  after printing, tap the pilots and clamp calibrated 8 mm indicator stems.
 */
module setup_probe_bridge(pl=setup_probe_spec,
                          anchor=[1, 1, 1],
                          slot_mode=false) {
  b = plist_get("baseline", pl);
  r = plist_get("rise", pl);
  h = plist_get("hub_h", pl);
  rail = plist_get("rail", pl);
  wall = plist_get("wall", pl);
  base = plist_get("base_h", pl);
  s = [b + rail, plist_get("base_l", pl), h + r + rail / 2];
  pts = [[rail / 2, h], [b + rail / 2, h], [s[0] / 2, h + r]];
  assert(h > base + rail && wall > plist_get("stem_d", pl));
  $fn = plist_get("fn", pl);
  module slots() {
    for (p = pts) {
      translate([p[0], -0.01, p[1]]) {
        rotate([-90, 0, 0]) {
          cylinder(d=plist_get("stem_d", pl), h=wall + 0.02);
        }
      }
      translate([p[0], wall / 2, p[1]]) {
        cylinder(d=plist_get("clamp_pilot_d", pl), h=rail);
      }
    }
  }
  with_anchor(size=s, anchor=anchor) {
    if (slot_mode) {
      slots();
    } else {
      difference() {
        union() {
          cube([s[0], s[1], base]);
          translate([0, 0, h - rail / 2]) {
            cube([s[0], wall, rail]);
          }
          translate([b / 2, 0, base]) {
            cube([rail, wall, s[2] - base]);
          }
          for (x = [0, b]) {
            translate([x, 0, base]) {
              cube([rail, wall, h - base]);
            }
          }
        }
        slots();
      }
    }
  }
}
