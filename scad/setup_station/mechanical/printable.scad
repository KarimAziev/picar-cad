/**
  * Module: Individually selectable mechanical setup-station print parts.
  *
  * Author: Karim Aziiev <karim.aziiev@gmail.com>
  * License: GPL-3.0-or-later
  */
include <parameters.scad>
use <../../lib/plist.scad>
use <../station.scad>
use <station.scad>
use <parts.scad>

// Select one part per export. corner: 0=FL, 1=FR, 2=RL, 3=RR.
part = "base";
corner = 0;
// undef selects the configured loaded height, or the nominal CAD preview height.
pivot_h = undef;
spacer_h = 1;
station_settings = mechanical_station_spec;
reference = part == "yoke_rotor" ? setup_corner_frames() : [];
gauge = part == "yoke_rotor"
    ? mechanical_corner_spec(corner, station_settings, reference)
    : plist_get("gauges", station_settings)[corner];
g = is_undef(pivot_h) ? gauge : plist_merge(gauge, ["pivot_h", pivot_h]);
frame = plist_get("frame", station_settings);

mechanical_print_part(part, g, frame, spacer_h);
