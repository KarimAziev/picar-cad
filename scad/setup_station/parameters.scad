/**
  * Module: RC setup station complete presets.
  *
  * Author: Karim Aziiev <karim.aziiev@gmail.com>
  * License: GPL-3.0-or-later
  */
include <../rc_params.scad>
include <../suspension/rear_axle/hardware_params.scad>
use <../lib/plist.scad>

// Local X is fore/aft, Y is up, Z is outboard. Z=0 is the hex seating face.
// undef loaded_radius uses tire_d/2 for packaging; measure before fabrication.
setup_target_spec = ["wheel", rc_wheel_plist,
                      "loaded_radius", undef,
                      "hex_depth", 3,
                      "hex_clearance", 0.15,
                      "hex_angle", 30,
                      "clamp_h", 2.5,
                      "nut_access_d", 12,
                      "boss_d", 25,
                      "toe_span", 160,
                      "camber_span", 80,
                      "rail_w", 18,
                      "web_h", 8,
                      "face_z", 10,
                      "metal_h", 2,
                      "face_bolt_d", 3.2,
                      "face_bolt_pitch", 50,
                      "foot_spacing", 50,
                      "ball_d", 6,
                      "ball_clearance", 0.05,
                      "ball_embed", 3,
                      "fn", 64];

// Rear hex size follows the mechanical axle hardware preset.
setup_rear_target_spec = plist_patch(setup_target_spec,
                                     [[["wheel", "hex_af"],
                                       plist_get("hex_af", rear_wheel_axle_spec)],
                                      [["boss_d"], 16]]);

setup_platform_spec = ["size", [110, 110, 10],
                        "skin_h", 1, // Steel/PTFE sandwich, measured total.
                        "bolt_d", 6.4,
                        "nut_af", 10.2,
                        "nut_h", 5.2,
                        "screw_l", 60,
                        "screw_tip_d", 10,
                        "edge", 12,
                        "fn", 48];

setup_jack_spec = ["size", [44, 44, 12],
                    "bolt_d", 8.4,
                    "nut_af", 13.2,
                    "nut_h", 6.5,
                    "screw_l", 80,
                    "pad_d", 20,
                    "pad_h", 5,
                    "fn", 48];

// X spans the two toe probes; +Y follows their stems; Z is vertical.
setup_probe_spec = ["baseline", 100,
                    "rise", 80,
                    "hub_h", 75,
                    "wall", 16,
                    "rail", 22,
                    "base_l", 60,
                    "base_h", 10,
                    "stem_d", 8.1,
                    "clamp_pilot_d", 2.5, // Tap M3; use light clamp torque.
                    "fn", 48];

setup_station_spec = ["targets", [setup_target_spec, setup_target_spec,
                                  setup_rear_target_spec, setup_rear_target_spec],
                       "platform", setup_platform_spec,
                       "jack", setup_jack_spec,
                       "probe", setup_probe_spec,
                       // All corner arrays: FL, FR, RL, RR.
                       "corner_enabled", [true, true, true, true],
                       "board_drop", 40,
                       "board_z", undef, // Derive from neutral front pose; set for a fixed slab datum.
                       "board_margin", 130,
                       "board_h", 12,
                       // Chassis underside contact points. Select clear rigid pads.
                       "jack_positions", [[-25, 0, 0], [25, 0, 0], [0, -130, 0]]];

