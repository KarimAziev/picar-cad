/**
  * Module: Setup station part selector.
  *
  * Author: Karim Aziiev <karim.aziiev@gmail.com>
  * License: GPL-3.0-or-later
  */
include <parameters.scad>
use <fixtures.scad>
use <../lib/plist.scad>

part = "target"; // [target,rear_target,platform,jack,pad,probe]
target = part == "rear_target" ? setup_rear_target_spec : setup_target_spec;
if (part == "target" || part == "rear_target") {
  // The broad measurement face rests on the print bed.
  translate([0, 0, plist_get("face_z", target)]) {
    rotate([0, 180, 0]) {
      setup_target(pl=target);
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
} else {
  assert(false, "Select target, rear_target, platform, jack, pad or probe");
}
