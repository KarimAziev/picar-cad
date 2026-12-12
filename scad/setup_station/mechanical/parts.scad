/**
  * Module: Bearing stands, mechanical scales and translating reference frame.
  *
  * Author: Karim Aziiev <karim.aziiev@gmail.com>
  * License: GPL-3.0-or-later
  */
include <parameters.scad>
use <../../lib/plist.scad>
use <../../lib/transforms.scad>
use <../../placeholders/ball_bearing.scad>

// All corner parts share X=outboard, Y=trunnion axis, Z=up. The yaw
// axis is X=Y=0; table is Z=0. The camber pivot is X=-yaw_offset.
// Hub parts use the camber pivot as origin.
// anchor=undef retains those mechanical datums; other anchors use the
// documented reference boxes. Hardware is excluded from reference boxes.

module _mg_anchor(bounds, anchor) {
  if (is_undef(anchor)) {
    children();
  } else {
    with_anchor(size=bounds[1] - bounds[0], anchor=anchor) {
      translate(-bounds[0]) {
        children();
      }
    }
  }
}

module _mg_axis_y(p=[0, 0, 0]) {
  translate(p) {
    rotate([-90, 0, 0]) {
      children();
    }
  }
}

module _mg_axis_x(p=[0, 0, 0]) {
  translate(p) {
    rotate([0, 90, 0]) {
      children();
    }
  }
}

module _mg_sector(r, limit, h) {
  linear_extrude(height=h) {
    polygon(concat([[0, 0]],
                   [for (a = [-limit:1:limit]) [r * cos(a), r * sin(a)]]));
  }
}

// Cut into a top XY face. Positive numbers are counterclockwise.
module _mg_marks(pl, radius, limit, h, camber=false) {
  step = plist_get("division", pl);
  depth = plist_get("engrave_h", pl);
  assert(step > 0 && step <= 0.5 && limit / step == floor(limit / step));
  for (a = [-limit:step:limit]) {
    major = abs(a / 5 - round(a / 5)) < 0.001;
    whole = abs(a - round(a)) < 0.001;
    tick = major ? 7 : whole ? 4.5 : 2.5;
    rotate([0, 0, camber ? -a : a]) {
      translate([radius - tick - 1, -plist_get("tick_w", pl) / 2, h - depth]) {
        cube([tick, plist_get("tick_w", pl), depth + 0.1]);
      }
      if (major && (!camber || abs(a / 10 - round(a / 10)) < 0.001)) {
        translate([radius - 12, 0, h - depth]) {
          rotate([0, 0, camber ? -90 : 90]) {
            linear_extrude(height=depth + 0.1) {
              text(str(a), size=plist_get("font_size", pl) * (camber ? 0.8 : 1),
                   font=plist_get("font", pl), halign="center", valign="center");
            }
          }
        }
      }
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  _mg_x_nut_slot
  ─────────────────────────────────────────────────────────────────────────────
  Cut a top-access hex pocket for an X-directed clamping screw.
  **Parameters:** `pl`: Gauge preset. `p`: Nut pocket origin, axis +X.
  `top`: Access opening Z coordinate in the shared stand frame.
 */
module _mg_x_nut_slot(pl, p, top) {
  af = 5.5 + plist_get("nut_clearance", pl);
  depth = plist_get("nut_pocket_h", pl);
  _mg_axis_x(p) {
    cylinder(d=af / cos(30), h=depth, $fn=6);
  }
  translate([p[0], p[1] - af / 2, p[2]]) {
    cube([depth, af, top - p[2] + 0.1]);
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_base
  ─────────────────────────────────────────────────────────────────────────────
  Make the floating yaw protractor and recessed guide mounting pad.
  **Parameters:** `pl`: Complete gauge preset. `anchor`: Reference-box anchor;
  undef preserves the yaw/table datum. `slot_mode`: Mount and spindle cutouts.
  `show_marks`: Contrasting graduation overlay for assembly previews.
  **Behavior:** Print table face down. Pocket X+ wall sets guide direction;
  Y- wall is the end stop. The lateral screw preloads the guide against X+.
 */
module mechanical_base(pl=mechanical_gauge_spec,
                       anchor=undef,
                       slot_mode=false,
                       show_marks=false) {
  r = plist_get("yaw_radius", pl);
  h = plist_get("base_h", pl);
  m = plist_get("guide_mount", pl);
  pp = plist_get("pad_pos", m);
  ps = plist_get("pad_size", m);
  fp = plist_get("foot_pos", m);
  fs = plist_get("foot_size", m);
  c = plist_get("clearance", m);
  preload = plist_get("preload_pos", m);
  $fn = plist_get("fn", pl);
  assert(r >= 85 && r <= 94 && h == 4);
  assert(r + 0.3 < pp[0]
         && r + 0.3 < norm([preload[0] - 3,
                            preload[1] - plist_get("head_d", pl) / 2]),
         "Yaw pointer sweep must clear the guide pad and side screw head");
  module slots() {
    translate([0, 0, -0.1]) {
      cylinder(d=plist_get("bolt_d", pl), h=h + 0.2);
      cylinder(d=plist_get("head_d", pl), h=3.1);
    }
    translate(fp + [-c, 0, 0]) {
      cube(fs + [c, c, 0.1]);
    }
    for (p = plist_get("bolt_xy", m)) {
      translate([p[0], p[1], -0.1]) {
        cylinder(d=plist_get("bolt_d", pl), h=ps[2] + 0.2);
        cylinder(d=plist_get("head_d", pl),
                 h=plist_get("bolt_head_z", m) + 0.1);
      }
    }
    _mg_axis_x(preload + [-0.1, 0, 0]) {
      cylinder(d=plist_get("bolt_d", pl), h=fp[0] - pp[0] + 0.3);
    }
    _mg_x_nut_slot(pl, [plist_get("nut_x", m), preload[1], preload[2]], ps[2]);
  }
  _mg_anchor([[-18, -r, 0], [pp[0] + ps[0], r, ps[2]]], anchor) {
    if (slot_mode) {
      slots();
    } else {
      color(plist_get("base_color", pl)) {
        render(convexity=8) { difference() {
          union() {
            _mg_sector(r, plist_get("yaw_limit", pl), h);
            cylinder(r=18, h=h);
            translate([0, -6, 0]) { cube([106, 12, h]); }
            translate(pp) { cube(ps); }
          }
          slots();
          _mg_marks(pl, r, plist_get("yaw_limit", pl), h);
          translate([40, -10, h - 0.5]) {
            linear_extrude(height=0.6) {
              text("LEFT +", size=4, font=plist_get("font", pl));
            }
          }
        } }
      }
      if (show_marks) {
        color("#1b2834") {
          render(convexity=8) { intersection() {
            _mg_marks(pl, r, plist_get("yaw_limit", pl),
                      h + plist_get("engrave_h", pl) + 0.02);
            translate([0, 0, h + 0.02]) {
              _mg_sector(r, plist_get("yaw_limit", pl), 0.06);
            }
          } }
        }
      }
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_guide
  ─────────────────────────────────────────────────────────────────────────────
  Make the removable transverse tongue with its locating foot.
  **Parameters:** `pl`: Complete gauge preset. `anchor`: Reference-box anchor or
  undef for the shared stand datum. `slot_mode`: Vertical M3 clamp clearances.
  **Behavior:** Bounds follow foot_pos to [tongue_l,foot_end_y,21]. Print Y=-6
  face down; the foot, upright and tongue share that continuous bed face.
 */
module mechanical_guide(pl=mechanical_gauge_spec,
                        anchor=undef,
                        slot_mode=false) {
  m = plist_get("guide_mount", pl);
  fp = plist_get("foot_pos", m);
  fs = plist_get("foot_size", m);
  l = plist_get("tongue_l", pl);
  module slots() {
    for (p = plist_get("bolt_xy", m)) {
      translate([p[0], p[1], fp[2] - 0.1]) {
        cylinder(d=plist_get("bolt_d", pl), h=fs[2] + 0.2, $fn=32);
      }
    }
  }
  _mg_anchor([fp, [l, fp[1] + fs[1], 21]], anchor) {
    if (slot_mode) {
      slots();
    } else {
      color("#7098ad") { render(convexity=8) { difference() {
        union() {
          translate(fp) { cube(fs); }
          translate([fp[0], -6, fp[2]]) {
            cube([fs[0], 12, 21 - fp[2]]);
          }
          translate([fp[0], -6, 17]) { cube([l - fp[0], 12, 4]); }
        }
        slots();
      } } }
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_yoke
  ─────────────────────────────────────────────────────────────────────────────
  Make a registered four-piece yaw rotor and camber bearing support.
  **Parameters:** `pl`: Complete gauge preset; pivot_h sets loaded hub height.
  `part`: assembly, rotor, bridge, cheek or scale_cheek. `anchor`: Reference-box
  anchor or undef for the shared stand datum. `slot_mode`: Selected part cutouts.
  `show_marks`: Contrasting camber graduations in previews.
  **Behavior:** Every bearing seat belongs to one solid part. The bridge is
  Z=pivot_h-21; cheeks register on its end faces, shelves and X- stops.
  Rotor prints Z=4.5 face down; bridge prints underside down; cheeks print
  exterior Y faces down. Only the rotor's printed shape depends on pivot_h.
 */
module mechanical_yoke(pl=mechanical_gauge_spec,
                       anchor=undef,
                       slot_mode=false,
                       show_marks=false,
                       part="assembly") {
  h = plist_get("pivot_h", pl);
  b = h - 21;
  t = plist_get("trunnion_y", pl);
  dx = -plist_get("yaw_offset", pl);
  r = plist_get("camber_radius", pl);
  yaw_r = plist_get("yaw_radius", pl);
  m = plist_get("rotor_mount", pl);
  cm = plist_get("cheek_mount", pl);
  fx = plist_get("foot_x", m);
  fy = plist_get("foot_half_y", m);
  kp = plist_get("key_pos", m) + [0, 0, b];
  ks = plist_get("key_size", m);
  c = plist_get("clearance", m);
  bh = plist_get("bridge_h", m);
  cw = plist_get("foot_w", cm);
  ch = plist_get("foot_h", cm);
  shelf = plist_get("shelf_h", cm);
  bolt_z = b + plist_get("bolt_z", cm);
  nut_h = plist_get("nut_pocket_h", pl);
  af = 5.5 + plist_get("nut_clearance", pl);
  $fn = plist_get("fn", pl);
  assert(h >= 31 && t >= 25 && -dx >= 12);
  assert(plist_get("bearing_w", pl) == 3 && plist_get("bearing_od", pl) == 8);
  assert(part == "assembly" || part == "rotor" || part == "bridge"
         || part == "cheek" || part == "scale_cheek");

  module scale() {
    translate([dx, -t - 5.5, h]) {
      rotate([90, 0, 0]) { rotate([0, 0, 90]) { children(); } }
    }
  }
  module rotor_slots() {
    translate([0, 0, 4.4]) { cylinder(d=5, h=8.2); }
    translate([0, 0, 4.5]) { mechanical_bearing(pl, slot_mode=true); }
    translate([0, 0, 12.5]) {
      rotate([180, 0, 0]) { mechanical_bearing(pl, slot_mode=true); }
      cylinder(d=plist_get("bearing_flange_od", pl)
                 + plist_get("bearing_clearance", pl), h=h);
    }
    for (p = plist_get("bolt_xy", m)) {
      translate([p[0], p[1], 4.4]) {
        cylinder(d=plist_get("bolt_d", pl), h=b - 4.3);
      }
      translate([p[0], p[1], b - nut_h]) {
        cylinder(d=af / cos(30), h=nut_h + 0.1, $fn=6);
      }
    }
  }
  module bridge_slots() {
    translate([0, 0, b - 0.1]) {
      cylinder(d=plist_get("rotor_clearance_d", m), h=bh + 0.2);
    }
    // X- wall is the datum; a screw from X+ takes up key clearance.
    translate(kp + [0, -c, -0.1]) { cube(ks + [c, 2 * c, 0.2]); }
    for (p = plist_get("bolt_xy", m)) {
      translate([p[0], p[1], b - 0.1]) {
        cylinder(d=plist_get("bolt_d", pl), h=bh + 0.2);
      }
    }
    pp = plist_get("preload_pos", m) + [0, 0, b];
    _mg_axis_x([kp[0] + ks[0], pp[1], pp[2]]) {
      cylinder(d=plist_get("bolt_d", pl), h=pp[0] - kp[0] - ks[0] + 0.1);
    }
    _mg_x_nut_slot(pl, [plist_get("nut_x", m), pp[1], pp[2]],
                  b + plist_get("ear_size", m)[2]);
    for (side = [-1, 1], x = plist_get("bolt_x", cm)) {
      _mg_axis_y([dx + x, -t - 1.1, bolt_z]) {
        cylinder(d=plist_get("bolt_d", pl), h=2 * t + 2.2);
      }
      ny = side * plist_get("nut_y", cm);
      translate([dx + x, ny, bolt_z]) {
        rotate([side > 0 ? -90 : 90, 0, 0]) {
          cylinder(d=af / cos(30), h=nut_h, $fn=6);
        }
      }
      translate([dx + x - af / cos(30) / 2,
                 side > 0 ? ny : ny - nut_h, bolt_z]) {
        cube([af / cos(30), nut_h, plist_get("pad_h", cm)]);
      }
    }
  }
  module cheek_slots(side) {
    translate([dx, side * (t + 1), h]) {
      rotate([side > 0 ? -90 : 90, 0, 0]) {
        mechanical_bearing(pl, slot_mode=true);
      }
    }
    _mg_axis_y([dx, -t - 9, h]) { cylinder(d=5.2, h=2 * t + 18); }
    for (x = plist_get("bolt_x", cm)) {
      _mg_axis_y([dx + x, -t - 8, bolt_z]) {
        cylinder(d=plist_get("bolt_d", pl), h=2 * t + 16);
      }
    }
  }
  module rotor() {
    difference() {
      union() {
        translate([0, 0, 4.5]) { cylinder(r=9, h=8); }
        translate([fx[0], -fy, 4.5]) { cube([fx[1] - fx[0], 2 * fy, b - 4.5]); }
        translate(kp) { cube(ks); }
        translate([0, -2, 4.5]) { cube([yaw_r - 4, 4, 2.5]); }
        translate([yaw_r - 4, 0, 4.5]) {
          linear_extrude(height=2.5) { polygon([[0, -2], [4, 0], [0, 2]]); }
        }
      }
      rotor_slots();
    }
  }
  module bridge() {
    difference() {
      union() {
        translate([dx, -t - 1, b]) { cube([fx[1] - dx, 2 * t + 2, bh]); }
        translate(plist_get("ear_pos", m) + [0, 0, b]) {
          cube(plist_get("ear_size", m));
        }
        for (side = [-1, 1]) {
          y0 = side > 0 ? t + 1 : -t - 7.5;
          thick = side > 0 ? 4 : 6.5;
          translate([dx, side > 0 ? t + 1 - plist_get("pad_depth", cm) : -t - 1, b]) {
            cube([cw, plist_get("pad_depth", cm), plist_get("pad_h", cm)]);
          }
          translate([dx, y0, b]) { cube([cw, thick, shelf]); }
          translate([dx - plist_get("datum_w", cm),
                     y0 - (side > 0 ? plist_get("datum_overlap", cm) : 0), b]) {
            cube([plist_get("datum_w", cm), thick + plist_get("datum_overlap", cm),
                  plist_get("datum_h", cm)]);
          }
        }
      }
      bridge_slots();
    }
  }
  module cheek(side) {
    y0 = side > 0 ? t + 1 : -t - 7.5;
    thick = side > 0 ? 4 : 6.5;
    difference() {
      union() {
        _mg_axis_y([dx, y0, b]) {
          linear_extrude(height=thick) {
            // The local second coordinate maps to -Z under _mg_axis_y.
            polygon([[0, -shelf], [cw, -shelf], [cw, -ch],
                     [7, -ch - plist_get("transition_h", cm)], [7, -21],
                     [-7, -21], [-7, -ch - plist_get("transition_h", cm)],
                     [0, -ch]]);
            translate([0, -21]) { circle(r=7); }
          }
        }
        if (side < 0) {
          scale() { _mg_sector(r, plist_get("camber_limit", pl), 2); }
        }
      }
      cheek_slots(side);
      if (side < 0) {
        scale() { _mg_marks(pl, r, plist_get("camber_limit", pl), 2, camber=true); }
      }
    }
  }
  bounds = part == "rotor" ? [[-9, -fy, 4.5], [yaw_r, fy, max(12.5, b + ks[2])]]
    : part == "bridge" ? [[dx - plist_get("datum_w", cm), -t - 7.5, b],
                           [fx[1], t + 5, b + plist_get("pad_h", cm)]]
    : part == "cheek" ? [[dx - 7, t + 1, b + shelf], [dx + cw, t + 5, h + 7]]
    : [[dx - max(9, r * sin(plist_get("camber_limit", pl))), -t - 7.5,
         part == "assembly" ? 4.5 : b + shelf],
        [part == "assembly" ? yaw_r : dx + cw,
         part == "assembly" ? t + 5 : -t - 1, h + r]];
  _mg_anchor(bounds, anchor) {
    if (slot_mode) {
      if (part == "assembly" || part == "rotor") { rotor_slots(); }
      if (part == "assembly" || part == "bridge") { bridge_slots(); }
      if (part == "assembly" || part == "cheek") { cheek_slots(1); }
      if (part == "assembly" || part == "scale_cheek") { cheek_slots(-1); }
    } else {
      color(plist_get("yoke_color", pl)) {
        render(convexity=8) {
          if (part == "assembly" || part == "rotor") { rotor(); }
          if (part == "assembly" || part == "bridge") { bridge(); }
          if (part == "assembly" || part == "cheek") { cheek(1); }
          if (part == "assembly" || part == "scale_cheek") { cheek(-1); }
        }
      }
      if (show_marks && (part == "assembly" || part == "scale_cheek")) {
        color("#1b2834") { scale() {
          render(convexity=8) { intersection() {
            _mg_marks(pl, r, plist_get("camber_limit", pl),
                      2 + plist_get("engrave_h", pl) + 0.02, camber=true);
            translate([0, 0, 2.02]) {
              _mg_sector(r, plist_get("camber_limit", pl), 0.06);
            }
          } }
        } }
      }
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_hub
  ─────────────────────────────────────────────────────────────────────────────
  Make the hex adapter and camber trunnions; the robot's axle nut retains it.
  **Parameters:** `pl`: Complete gauge preset. `anchor`: Reference-box anchor;
  undef places origin at the wheel center. `slot_mode`: Hex, axle, nut access
  and M3 trunnion cutouts. No bearings are pressed into this moving part.
  **Behavior:** X is outboard, Y is trunnion axis. The hex face follows wheel
  width/2-mount_z. Bounds [-6,-t,-boss_d/2] to [12,t,boss_d/2].
 */
module mechanical_hub(pl=mechanical_gauge_spec,
                      anchor=undef,
                      slot_mode=false) {
  t = plist_get("trunnion_y", pl);
  wheel = plist_get("wheel", pl);
  face = plist_get("mount_z", wheel) - plist_get("width", wheel) / 2;
  depth = plist_get("hex_depth", pl);
  boss = plist_get("boss_d", pl);
  clamp = plist_get("clamp_h", pl);
  pocket = plist_get("nut_pocket_h", pl);
  $fn = plist_get("fn", pl);
  assert(pocket >= 2.4 && pocket <= 3);
  assert(face == 2 && depth == 3, "Hub offset contract requires rechecking trunnions");
  module slots() {
    _mg_axis_x([face - depth - 0.1, 0, 0]) {
      rotate([0, 0, plist_get("hex_clock", pl)]) {
        cylinder(d=(plist_get("hex_af", pl) + plist_get("hex_clearance", pl))
                   / cos(30), h=depth + 0.1, $fn=6);
      }
      cylinder(d=plist_get("axle_d", pl), h=20);
    }
    _mg_axis_x([face + clamp, 0, 0]) {
      cylinder(d=plist_get("nut_access_d", pl), h=15);
    }
    _mg_axis_y([0, -t - 0.1, 0]) {
      cylinder(d=plist_get("bolt_d", pl), h=2 * t + 0.2);
    }
    for (y = [t - 5, -t + 5 - pocket]) {
      _mg_axis_y([0, y, 0]) {
        cylinder(d=(5.5 + plist_get("nut_clearance", pl)) / cos(30),
                 h=pocket, $fn=6);
      }
    }
  }
  _mg_anchor([[-6, -t, -boss / 2], [12, t, boss / 2]], anchor) {
    if (slot_mode) {
      slots();
    } else {
      render(convexity=8) { difference() {
        union() {
          _mg_axis_x([face - depth, 0, 0]) {
            cylinder(d=boss, h=12 - face + depth);
          }
          translate([6, -t, -4]) {
            cube([6, 2 * t, 8]);
          }
          for (side = [-1, 1]) {
            hull() {
              _mg_axis_y([0, side > 0 ? t - 5 : -t, 0]) {
                cylinder(r=6, h=5);
              }
              translate([6, side > 0 ? t - 5 : -t, -4]) {
                cube([6, 5, 8]);
              }
            }
          }
        }
        slots();
      } }
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_pointer
  ─────────────────────────────────────────────────────────────────────────────
  Make the adjustable camber needle, clamped to the negative-Y trunnion screw.
  **Parameters:** `pl`: Complete gauge preset. `anchor`: Reference-box anchor;
  undef retains pivot at XY=0, print face at Z=0. `slot_mode`: M3 pivot hole.
  **Behavior:** Pointer follows +Y. Rotate 90 degrees about X for assembly.
 */
module mechanical_pointer(pl=mechanical_gauge_spec,
                          anchor=undef,
                          slot_mode=false) {
  r = plist_get("camber_radius", pl);
  module slots() {
    translate([0, 0, -0.1]) {
      cylinder(d=plist_get("bolt_d", pl), h=2.7, $fn=32);
    }
  }
  _mg_anchor([[-5, -5, 0], [5, r, 2.5]], anchor) {
    if (slot_mode) {
      slots();
    } else {
      render(convexity=8) { difference() {
        linear_extrude(height=2.5) {
          union() {
            circle(r=5, $fn=48);
            polygon([[-2, 0], [2, 0], [1, r - 5], [0, r], [-1, r - 5]]);
          }
        }
        slots();
      } }
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_spacer
  ─────────────────────────────────────────────────────────────────────────────
  Make a washer that contacts bearing inner races only.
  **Parameters:** `h`: Thickness (0.5, 1, 2 or 4 mm). `pl`: Gauge preset.
  `anchor`: Standard positive-box anchor. `slot_mode`: Bolt clearance.
 */
module mechanical_spacer(h=1,
                         pl=mechanical_gauge_spec,
                         anchor=[0, 0, 1],
                         slot_mode=false) {
  d = plist_get("spacer_od", pl);
  with_anchor(size=[d, d, h], anchor=anchor, centered=true) {
    render(convexity=8) { difference() {
      if (!slot_mode) {
        cylinder(d=d, h=h, $fn=48);
      } else {
        cylinder(d=plist_get("bolt_d", pl), h=h, $fn=32);
      }
      if (!slot_mode) {
        translate([0, 0, -0.1]) {
          cylinder(d=plist_get("bolt_d", pl), h=h + 0.2, $fn=32);
        }
      }
    } }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_carriage
  ─────────────────────────────────────────────────────────────────────────────
  Make the unloaded crossed-slide sleeve connecting one stand to a reference rail.
  **Parameters:** `pl`: Gauge preset. `frame`: Complete frame preset.
  `anchor`: Reference-box anchor or undef (rail center, table datum).
  `slot_mode`: Rail and transverse tongue clearance envelopes.
  **Behavior:** Bounds [-20,-30,0] to [20,30,24]. Print on an end, Y=-30.
 */
module mechanical_carriage(pl=mechanical_gauge_spec,
                           frame=mechanical_frame_spec,
                           anchor=undef,
                           slot_mode=false) {
  c = plist_get("slide_clearance", pl);
  w = plist_get("rail_base_w", frame);
  spine = plist_get("rail_spine_w", frame);
  module slots() {
    translate([-w / 2 - c / 2, -30.1, -0.1]) {
      cube([w + c, 60.2, 8.3]);
    }
    translate([-spine / 2 - c / 2, -30.1, 8]) {
      cube([spine + c, 60.2, 4.3]);
    }
    translate([-20.1, -6 - c / 2, 16.8]) {
      cube([40.2, 12 + c, 4.4]);
    }
  }
  _mg_anchor([[-20, -30, 0], [20, 30, 24]], anchor) {
    if (slot_mode) {
      slots();
    } else {
      render(convexity=8) { difference() {
        translate([-20, -30, 0]) {
          cube([40, 60, 24]);
        }
        slots();
      } }
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_frame_part
  ─────────────────────────────────────────────────────────────────────────────
  Make one reference-frame member or its joining strap.
  **Parameters:** `part`: rail, rail_splice, crossbar, cross_splice.
  `pl`: Complete frame preset. `anchor`: Standard reference-box anchor.
  `slot_mode`: M3 through holes with underside head recesses on main members.
  **Behavior:** Each side uses two rails; each end uses three crossbars.
  Joint straps carry no vehicle weight. Rails and crossbars include alignment
  datums. Crossbars' central line marks the center of the middle member.
 */
module mechanical_frame_part(part="rail",
                             pl=mechanical_frame_spec,
                             anchor=[1, 1, 1],
                             slot_mode=false) {
  rail = part == "rail";
  crossbar = part == "crossbar";
  splice = part == "rail_splice" || part == "cross_splice";
  l = rail ? plist_get("rail_segment_l", pl)
      : crossbar ? (2 * plist_get("rail_x", pl) + 20) / 3
      : plist_get("splice_l", pl);
  size = rail ? [36, l, 12]
         : crossbar ? [l, 20, 8]
         : part == "rail_splice" ? [8, l, 4] : [l, 20, 4];
  assert(plist_get("rail_base_w", pl) == 24
         && plist_get("rail_base_h", pl) == 4
         && plist_get("rail_spine_w", pl) == 8
         && plist_get("rail_spine_h", pl) == 8
         && plist_get("crossbar_w", pl) == 20
         && plist_get("crossbar_h", pl) == 8
         && plist_get("splice_l", pl) == 40,
         "Frame sections match the joint bolt stacks and crossed-slide channels");
  assert(rail || crossbar || splice, str("Unknown frame part: ", part));
  holes = rail ? [for (x = [4, 32], y = [10, l - 10]) [x, y]]
          : crossbar ? [for (x = [10, l - 10], y = [5, 15]) [x, y]]
          : part == "rail_splice" ? [[4, 10], [4, l - 10]]
          : [for (x = [10, l - 10], y = [5, 15]) [x, y]];
  module slots() {
    for (p = holes) {
      translate([p[0], p[1], -0.1]) {
        cylinder(d=plist_get("bolt_d", pl), h=crossbar ? 8.2 : 4.2, $fn=32);
        if (!splice) {
          cylinder(d=plist_get("head_d", pl), h=3.1, $fn=32);
        }
      }
    }
    if (rail) {
      // Crossbars bolt through the raised rail end seats, clear of the spine.
      for (y = [5, 15, l - 15, l - 5], x = [18]) {
        translate([x, y, -0.1]) {
          cylinder(d=plist_get("bolt_d", pl), h=10.2, $fn=32);
          cylinder(d=plist_get("head_d", pl), h=3.1, $fn=32);
        }
      }
    }
  }
  with_anchor(size=size, anchor=anchor) {
    if (slot_mode) {
      slots();
    } else {
      render(convexity=8) { difference() {
        union() {
          if (rail) {
            translate([6, 0, 0]) {
              cube([24, l, 4]);
            }
            for (y = [0, l - 20]) {
              translate([0, y, 0]) {
                cube([36, 20, 4]);
              }
              // Raised end seats keep crossbars clear of the floating scales.
              translate([10, y, 4]) {
                cube([16, 20, 6]);
              }
            }
            translate([14, 20, 4]) {
              cube([8, l - 40, 8]);
            }
          } else {
            cube(size);
          }
        }
        slots();
        if (crossbar) {
          translate([l / 2 - 0.2, 0, 7.5]) {
            cube([0.4, 20, 0.6]);
          }
        }
      } }
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_bearing
  ─────────────────────────────────────────────────────────────────────────────
  Display a flanged bearing or its stepped seat, axis +Z.
  **Parameters:** `pl`: Complete gauge preset. `slot_mode`: Cut a seat with
  bearing_clearance added to both diameters and 0.1 mm opening overcut.
  **Behavior:** Origin is the center of the flange's outer face. The flange
  occupies Z=0..bearing_flange_w within the total bearing_w envelope.
  Insert from negative Z. The seat's body-end shoulder is at Z=bearing_w.
 */
module mechanical_bearing(pl=mechanical_gauge_spec,
                           slot_mode=false) {
  od = plist_get("bearing_od", pl);
  id = plist_get("bearing_id", pl);
  w = plist_get("bearing_w", pl);
  flange_od = plist_get("bearing_flange_od", pl);
  flange_w = plist_get("bearing_flange_w", pl);
  c = plist_get("bearing_clearance", pl);
  $fn = plist_get("fn", pl);
  assert(id > 0 && od > id && flange_od > od);
  assert(flange_w > 0 && flange_w < w && c >= 0);
  if (slot_mode) {
    translate([0, 0, -0.1]) {
      cylinder(d=od + c, h=w + 0.1);
      cylinder(d=flange_od + c, h=flange_w + 0.1);
    }
  } else {
    union() {
      // Keep seals within the measured total width, including the flange.
      intersection() {
        ball_bearing(bore_d=id, outer_d=od, w=w, fn=24);
        cylinder(d=od, h=w);
      }
      color("#b6bec6") {
        difference() {
          cylinder(d=flange_od, h=flange_w);
          translate([0, 0, -0.1]) {
            cylinder(d=od - 0.1, h=flange_w + 0.2);
          }
        }
      }
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_zero_square
  ─────────────────────────────────────────────────────────────────────────────
  Make a reach-over square with a foot that rests on the yaw protractor.
  **Parameters:** `pl`: Gauge preset. `anchor`: Positive reference-box anchor.
  **Behavior:** Contact face is X=0 above zero_square_contact_z. The foot
  starts at zero_square_reach; bounds end at [reach+size.x,size.y,size.z].
  Print on a Y end. Use on the base with its foot clear of the yaw pointer.
 */
module mechanical_zero_square(pl=mechanical_gauge_spec,
                               anchor=[1, 1, 1]) {
  size = plist_get("zero_square_size", pl);
  reach = plist_get("zero_square_reach", pl);
  contact = plist_get("zero_square_contact_z", pl);
  with_anchor(size=[reach + size[0], size[1], size[2]], anchor=anchor) {
    union() {
      translate([reach, 0, 0]) { cube([size[0], size[1], 4]); }
      translate([reach, 0, 0]) { cube([4, size[1], size[2]]); }
      translate([0, 0, size[2] - 10]) { cube([reach + 4, size[1], 10]); }
      translate([0, 0, contact]) { cube([4, size[1], size[2] - contact]); }
    }
  }
}

/**
  ─────────────────────────────────────────────────────────────────────────────
  mechanical_print_part
  ─────────────────────────────────────────────────────────────────────────────
  Orient one station component on its intended bed face at Z=0.
  **Parameters:** `part`: Printable selector. `pl`, `frame`: Complete presets.
  `spacer_h`: Printed inner-race spacer thickness.
  **Behavior:** Yoke bridge and cheeks share a height-independent print origin;
  yoke_rotor contains the corner's loaded-height dimension.
 */
module mechanical_print_part(part="base",
                             pl=mechanical_gauge_spec,
                             frame=mechanical_frame_spec,
                             spacer_h=1) {
  h = plist_get("pivot_h", pl);
  t = plist_get("trunnion_y", pl);
  if (part == "base") {
    mechanical_base(pl);
  } else if (part == "guide") {
    translate([0, 0, 6]) { rotate([90, 0, 0]) { mechanical_guide(pl); } }
  } else if (part == "yoke_rotor") {
    translate([0, 0, -4.5]) { mechanical_yoke(pl, part="rotor"); }
  } else if (part == "yoke_bridge") {
    translate([0, 0, 21 - h]) { mechanical_yoke(pl, part="bridge"); }
  } else if (part == "yoke_cheek") {
    translate([0, -h, t + 5]) {
      rotate([-90, 0, 0]) { mechanical_yoke(pl, part="cheek"); }
    }
  } else if (part == "yoke_scale") {
    translate([0, h, t + 7.5]) {
      rotate([90, 0, 0]) { mechanical_yoke(pl, part="scale_cheek"); }
    }
  } else if (part == "hub") {
    translate([0, 0, 12]) { rotate([0, 90, 0]) { mechanical_hub(pl); } }
  } else if (part == "pointer") {
    mechanical_pointer(pl);
  } else if (part == "carriage") {
    translate([0, 0, 30]) {
      rotate([90, 0, 0]) { mechanical_carriage(pl, frame); }
    }
  } else if (part == "zero_square") {
    rotate([90, 0, 0]) { mechanical_zero_square(pl); }
  } else if (part == "spacer") {
    mechanical_spacer(spacer_h, pl);
  } else {
    mechanical_frame_part(part, frame);
  }
}
