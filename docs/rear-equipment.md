# Rear-deck electronics

The rear deck supports independent electronics in the free corridors beside the
motor. The corridors follow the **existing** plate edges, motor footprint and
start of the suspension taper. Panels, WAGO brackets and the four battery support
columns remain exclusion areas. Nothing in an equipment entry increases the
chassis width, length or battery height.

## Enable a loadout

In `scad/parameters.scad`, choose:

```scad
rear_equipment_specs = rear_equipment_mixed;
// Or: rear_equipment_meters, [], or a custom list.
```

The selected `rear_equipment_mixed` loadout contains the combined D24V90F5 and
INA260 enclosure in the right-hand corridor. Its regulator follows the −90°
equipment rotation. The enclosure measures 84.2 × 29.3 mm in its native XY frame
and uses four M3 chassis mounts. See [Power enclosure](power-enclosure.md) for
printing, hardware and assembly. The two side displays sit on the battery lid.

Open `scad/suspension/rear_chassis/rear_equipment_example.scad` for the mixed
loadout with the case hidden and colored zones visible. It deliberately previews
the mixed preset independently of the production selection. To preview your
selection, replace its `equipment=rear_equipment_mixed` with
`equipment=rear_equipment_specs`.

The settings apply to `rear_chassis_frame.scad`, the chassis plate and their
assembly/printable callers through `rear_suspension_layout()`. A caller can
supply `rear_suspension_layout(equipment=...)` directly. Pass the same resolved
layout to the plate, hardware and cutters.

**Sides refer to the native rear component:** `left` is −X and `right` is +X.
`rc_robot_assembly` rotates this component 180° about Z, so native +X maps to
vehicle left and native +Y maps to vehicle rear. Apply both equipment and
assembly rotations before interpreting PCB directions.

## Entry options

| Key         | Default   | Meaning                                                           |
| ----------- | --------- | ----------------------------------------------------------------- |
| `kind`      | Required  | `voltmeter`, `step_down`, `step_down_enclosure`, or `perf_board`  |
| `component` | Required  | Complete hardware or enclosure preset from `scad/parameters.scad` |
| `zone`      | `"auto"`  | `"left"`, `"right"`, or first available zone                      |
| `rotation`  | `0`       | Any Z rotation in degrees; 90/270 exchange width and length       |
| `count`     | `1`       | Positive integer; repeated copies are placed independently        |
| `position`  | Automatic | Optional `[x,y]` fractions from 0 to 1 within the zone            |

`position=[0,0]` aligns the rotated envelope to the minimum-X/minimum-Y corner;
`[1,1]` aligns to the maximum corner; `[0.5,0.5]` centers it. The envelope stays
inside the zone, and the placement must still clear obstacles. Native rear Y
increases from the flat joining edge toward the suspension. Thus `position` is
relative to geometry rather than a hardcoded chassis coordinate.

Automatic placement tries edge-aligned positions in list order. Put larger or
more constrained parts first. This is deterministic first-fit packing, not an
exhaustive packing optimizer: if an entry cannot be placed, change order,
rotation, zone or position. The solver does not silently rotate or omit a part.
Non-right-angle rotations use conservative axis-aligned envelopes.

```scad
rear_equipment_specs = [
  ["kind", "perf_board",
   "component", perfboard_default_plist,
   "zone", "left",
   "position", undef,
   "rotation", 0,
   "count", 1],
  ["kind", "step_down",
   "component", plist_merge(step_down_voltage_plist,
                             ["standoff_h", 8,
                              "wire_d", 4]),
   "zone", "left",
   "position", undef,
   "rotation", 90,
   "count", 1],
  ["kind", "voltmeter",
   "component", plist_merge(voltmeter_default_spec, ["text", "12.6"]),
   "zone", "right",
   "position", undef,
   "rotation", 90,
   "count", 1]
];
```

`rear_equipment_gap` defaults to 3 mm between reserved envelopes, obstacles and
the battery floor. `rear_equipment_edge_margin` defaults to 3 mm and must be at
least the chassis corner radius. Fit includes mounting screw heads and actual
standoff heights. A populated perf board can reserve additional height via
`component_h`. Failed XY placement or height clearance produces an assertion
identifying the entry, dimensions, zone and rotation.

Each `component` names a complete preset: `voltmeter_default_spec`,
`step_down_voltage_plist`, `step_down_enclosure_plist`, or
`perfboard_default_plist`. Copy that declaration to define another hardware
variant, or use `plist_merge(preset, overrides)` beside the equipment entry.
Use `plist_patch(preset, [[path, value], ...])` for existing nested hardware
properties, with explicit key paths such as `["wiring", "path"]`. A patch replaces
the selected value whole; lists of points or components remain complete lists.

## Hardware and holes

- **Voltmeter:** existing `placeholder_size`, `slot_size`, `d`, `display`,
  `standoff_body_h`, `text`, etc. Its matching underside countersinks and central
  wiring passage are retained (`wire_d=4` by default).
- **Regulator:** existing `placeholder_size`, `bolt_spacing`, `d`, `standoff_h`,
  `vin` and `vout` terminal plists. The populated D24V90F5 model defines its
  physical PCB/component layout. Its deck mount uses four screw passages with
  underside counterbores.
  `wire_d` optionally adds a center passage (default 0).
- **Power enclosure:** `step_down_enclosure_plist` combines `step_down_voltage`
  and `sensor_current` hardware plists with the PCB gap, walls, floor, lid and
  clearances. Four M3 passages and underside head recesses match captive nuts in
  the base. Its envelope includes the lid screw heads.
- **Perf board:** `size`, `slot_size` (mounting center spacing), `d`,
  `standoff_h`, `rows`, `cols`, copper-grid parameters and `component_h`.
  Defaults represent the existing 20 × 80 mm PCB, 16 × 76 mm mounting pattern,
  M2 mounting hardware and at least 2 mm requested standoff height (5 mm using
  the available hardware). Four underside counterbores are cut in the deck.
  `wire_d` optionally adds a center passage (default 0).

For a different physical perf board, set its real dimensions and mounting
pattern together. Adjust `rows` and `cols` when reducing its size, so the copper
grid stays on the PCB. `component_h` reserves clearance; it does not invent a
model of the components soldered to the board.

`rear_chassis(show_equipment=false)` hides electronics and their enclosures while
preserving the configured holes. `show_equipment_zones=true` shows corridors with occupied
areas removed. Hide the case/lid to inspect the deck. Selecting `equipment=[]`
removes both electronics and their additional cutouts.

## Rear power harness

The case preset in `scad/rc_params.scad` uses `power_rotation=180` to reverse the
battery case, battery, WAGO pair and concealed fuse. Roof equipment placements
are resolved in that power frame. The switch's own `rotation=180` counter-turns
it so the lever still faces the lid voltmeters. The side displays, lidar and
adapter retain their original positions and direction.

The optional ring-terminal deck harness supports bare `step_down` entries. The
combined enclosure uses its own cable exits; the production preset has
`rear_power_wiring.enabled=false`.

The deck harness requires `split_rear_suspension=false`: its passages cross the
solid connection between the equipment deck and suspension mount. Configure
these settings in `scad/rc_params.scad` and select this complete rear equipment
entry in `scad/parameters.scad`:

```scad
split_rear_suspension = false;
// Set enabled=true in the rear_power_wiring preset.
rear_equipment_specs = [["kind", "step_down",
                         "component", step_down_voltage_plist,
                         "zone", "auto",
                         "position", undef,
                         "rotation", -90,
                         "count", 1]];
```

The regulator preset has `show_terminal_vin=false` for the ring connection and
`show_terminal_vout=true`. These top-level flags control both the rendered
terminals and their mounting envelope.

`rear_power_wiring` controls the three positive WAGO-to-fuse leads, the innermost
fuse's red converter supply and the chassis passages. The supply goes down near
the motor, runs below the chassis at Z=-8 mm, and emerges 33 mm beyond the
converter input holes. It terminates in the shared `power_ring_terminal_plist`
placeholder. The black return is deferred; its adjacent passages are present.

- `hole_d=12` sets the minimum passage diameter. It grows if the ring terminal's
  width plus twice `terminal_clearance` requires more room.
- `black_holes=true` adds a second passage at each end, with `hole_gap=3` mm of
  material between holes. Set it to false for only the two red-wire passages.
- `entry_return_axis="x"` places the fuse-side return outward along X.
  `entry_offset=[0,-1]` shifts both entry passages toward native -Y.
- `fuse_hole_columns=2` requests up to two optional outward columns;
  `fuse_hole_rows=1` gives one hole per column. The default bare-regulator layout
  fits one column, in addition to its four main passages.
- `fuse_outlet=false` omits the optional rectangular outlet in this loadout.
- `converter_run=33` reserves the terminal length and its wire approach.
- `under_z=-8` is the wire center below the chassis underside.
- `rear_chassis(show_power_wiring=false)` hides both harnesses while retaining
  all passages. `rear_power_wiring.enabled=false` disables the deck harness and
  its passages together.

The holes and their solid lands are checked against the actual plate outline,
suspension joining band, motor, panel,
electronics and support columns. Invalid placements assert without enlarging
the chassis. The default plate envelope remains 152.26 × 152.99 × 6 mm.

The converter currently has 5 mm input-hole spacing; two 6.61 mm outer-diameter
ring terminals cannot lie beside each other on the same PCB face. The red ring
is shown seated on its input pad. A mounting arrangement for the black ring
remains to be chosen when its wire is added.

`tests/test_rear_power_wiring.scad` checks a bare-regulator loadout for placement,
direction and fixed lid hardware. `tests/check_rear_power_wiring_mesh.py` checks
wire separation, enclosure clearance, terminal passage, converter clearance and
rail mating.

## Add another component type

1. Give the hardware a `*_mount_props(pl)` function returning its centered-XY,
   Z-positive `size`, `bolt_spacing` and `bolt_d`. Include protruding terminals,
   mounting hardware and populated height in the envelope.
2. Give it a matching mount module accepting `pl`, `parent_t`, `anchor`,
   `slot_mode` and `show_hardware`. Z=0 is the deck top; slots extend down through
   `parent_t`. `pcb_mount_slots()` in `scad/lib/slots.scad` supplies ordinary
   corner mounts, or the component may supply its own cutouts.
3. Register its props and renderer in `scad/components/deck_component.scad`.
   The zone solver and chassis cutters need no type-specific changes.
4. Add an envelope and mounting-alignment case to the equipment tests.

Validation: `tests/test_rear_equipment.scad` checks placement and fixed dimensions;
`tests/check_rear_equipment_mesh.py` checks rendered envelopes, through-holes,
underside recesses, plate connectivity, hardware clearance and rejected inputs.
