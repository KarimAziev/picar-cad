/**
  * Module: Mechanical RC setup station complete presets.
  *
  * Author: Karim Aziiev <karim.aziiev@gmail.com>
  * License: GPL-3.0-or-later
  */
include <../../rc_params.scad>
use <../../lib/plist.scad>

// Mounting datums are expressed in the stand's shared coordinate system.
mechanical_guide_mount_spec = ["pad_pos", [94, -8, 0],
                               "pad_size", [15, 40, 10],
                               "foot_pos", [98, -6, 4.5],
                               "foot_size", [8, 36, 5.5],
                               "clearance", 0.15,
                               "bolt_xy", [[102, 10], [102, 24]],
                               "bolt_head_z", 3,
                               "bolt_l", 12,
                               "preload_pos", [94, 24, 6.5],
                               "preload_l", 4,
                               "nut_x", 94.5];

// Z coordinates are relative to the bridge underside, pivot_h - 21.
mechanical_rotor_mount_spec = ["foot_x", [6, 32],
                               "foot_half_y", 16,
                               "key_pos", [14, -12, 0],
                               "key_size", [8, 24, 7.8],
                               "clearance", 0.15,
                               "bridge_h", 4,
                               "rotor_clearance_d", 18.4,
                               "bolt_xy", [[27, -10], [27, 10]],
                               "bolt_l", 8,
                               "ear_pos", [22, -5, 0],
                               "ear_size", [10, 10, 8],
                               "preload_pos", [32, 0, 4],
                               "preload_l", 10,
                               "nut_x", 27];

// Cheek X coordinates are offsets from the camber axis.
mechanical_cheek_mount_spec = ["foot_w", 20,
                               "foot_h", 8,
                               "transition_h", 7,
                               "pad_depth", 8,
                               "pad_h", 10,
                               "shelf_h", 1.5,
                               "datum_w", 2,
                               "datum_h", 7,
                               "datum_overlap", 0.5,
                               "bolt_x", [5, 14],
                               "bolt_z", 5.5,
                               "bolt_l", [12, 10], // Scale cheek, plain cheek.
                               "nut_y", 22];

mechanical_gauge_spec = ["wheel", rc_wheel_plist,
                         "guide_mount", mechanical_guide_mount_spec,
                         "rotor_mount", mechanical_rotor_mount_spec,
                         "cheek_mount", mechanical_cheek_mount_spec,
                         "hex_af", 12,
                         "hex_clearance", 0.15,
                         "hex_depth", 3,
                         "hex_clock", 0,
                         "axle_d", 4.3,
                         "clamp_h", 2.5,
                         "nut_access_d", 12,
                         "boss_d", 25,
                         "bearing_od", 8,
                         "bearing_id", 3,
                         "bearing_w", 3,
                         "bearing_flange_od", 9.16,
                         "bearing_flange_w", 0.56, // Included in bearing_w.
                         "bearing_clearance", 0.08,
                         "bolt_d", 3.2,
                         "head_d", 6.2,
                         "nut_clearance", 0.15,
                         "nut_pocket_h", 2.6,
                         "spacer_od", 4.2,
                         "pivot_h", 32.5,
                         "yaw_offset", 12,
                         "trunnion_y", 25,
                         "base_h", 4,
                         "yaw_radius", 92,
                         "yaw_limit", 75,
                         "camber_radius", 65,
                         "camber_limit", 15,
                         "division", 0.5,
                         "tick_w", 0.28,
                         "engrave_h", 0.5,
                         "font", "Liberation Sans:style=Bold",
                         "font_size", 3.2,
                         "base_color", "#d5e0e6",
                         "yoke_color", "#e7b649",
                         "tongue_l", 185,
                         "zero_square_size", [30, 12, 75],
                         "zero_square_reach", 45,
                         "zero_square_contact_z", 20,
                         "slide_clearance", 0.12,
                         "fn", 64];

mechanical_rear_gauge_spec = plist_merge(mechanical_gauge_spec,
                                         ["boss_d", 16]);

mechanical_frame_spec = ["rail_segment_l", 218,
                         "rail_x", 243,
                         "center_y", -108,
                         "rail_base_w", 24,
                         "rail_base_h", 4,
                         "rail_spine_w", 8,
                         "rail_spine_h", 8,
                         "crossbar_w", 20,
                         "crossbar_h", 8,
                         "splice_l", 40,
                         "bolt_d", 3.2,
                         "head_d", 6.2];

mechanical_station_spec = ["gauges", [mechanical_gauge_spec,
                                      mechanical_gauge_spec,
                                      mechanical_rear_gauge_spec,
                                      mechanical_rear_gauge_spec],
                            "frame", mechanical_frame_spec,
                            // FL, FR, RL, RR. undef derives CAD packaging height
                            // from the neutral hub and a common table plane.
                            // Set measured loaded heights before printing yaw rotors.
                            "loaded_h", [undef, undef, undef, undef],
                            "table_z", undef, // Nominal tire ground in preview.
                            "corner_enabled", [true, true, true, true]];
