# About

This repository contains the 3D model source files for a four-wheeled robot chassis and steering system, written entirely in [OpenSCAD](https://openscad.org/). The design supports 3D printing and does not rely on external libraries.

![Main View](./demo/demo-view.png)
![Photo](./demo/picar-cad-live.jpg)

<!-- markdown-toc start - Don't edit this section. Run M-x markdown-toc-refresh-toc -->

**Table of Contents**

> - [About](#about)
>   - [Overview](#overview)
>     - [Requirements](#requirements)
>     - [CLI workflows (Makefile)](#cli-workflows-makefile)
>     - [Configurations](#configurations)
>     - [Validation (quick commands)](#validation-quick-commands)
>   - [Ackermann Geometry](#ackermann-geometry)
>   - [Assembly](#assembly)
>   - [Structure](#structure)
>   - [External Details](#external-details)
>     - [Bearings](#bearings)
>     - [Servos](#servos)
>     - [Raspberry Pi](#raspberry-pi)
>     - [Power Supply](#power-supply)
>       - [A Turnigy Rapid-style hardcase LiPo](#a-turnigy-rapid-style-hardcase-lipo)
>       - [UPS module S3](#ups-module-s3)
>       - [Preset swap checklist](#preset-swap-checklist)
>       - [Battery holders](#battery-holders)
>     - [Motors](#motors)
>     - [Camera Module](#camera-module)
>     - [Ultrasonic](#ultrasonic)
>     - [Switch buttons and fuses](#switch-buttons-and-fuses)
>     - [IR LED](#ir-led)
>     - [Bolts, Nuts and Standoffs](#bolts-nuts-and-standoffs)
>       - [Steering panel](#steering-panel)
>       - [Steering pinion](#steering-pinion)
>         - [For Servo gear](#for-servo-gear)
>         - [Self-tapping bolts for servo arm](#self-tapping-bolts-for-servo-arm)
>       - [Steering Knuckle](#steering-knuckle)
>       - [Raspberry Pi](#raspberry-pi-1)
>       - [Power case stack (default LiPo setup)](#power-case-stack-default-lipo-setup)
>         - [Shared bolts](#shared-bolts)
>         - [Socket case and lid](#socket-case-and-lid)
>         - [Power case and lid](#power-case-and-lid)
>       - [Battery holder](#battery-holder)
>       - [UPS module S3](#ups-module-s3-1)
>       - [Motor brackets](#motor-brackets)
>         - [For two N20 motors](#for-two-n20-motors)
>         - [For two standard (yellow) motors](#for-two-standard-yellow-motors)
>       - [Head](#head)
>         - [For two Raspberry Pi Camera Module 3 boards](#for-two-raspberry-pi-camera-module-3-boards)
>       - [Head neck](#head-neck)
>       - [IR Case for the Infrared LED Light Board](#ir-case-for-the-infrared-led-light-board)
>       - [Ultrasonic case for HC-SR04](#ultrasonic-case-for-hc-sr04)
>       - [Wheel hubs](#wheel-hubs)
>     - [Switch buttons and fuses](#switch-buttons-and-fuses-1)
>   - [Full BOM (default preset)](#full-bom-default-preset)
>   - [Full BOM (with UPS module S3)](#full-bom-with-ups-module-s3)

<!-- markdown-toc end -->

## Overview

The robot model is designed around the following core elements:

- **Ackermann Steering**: This design implements Ackermann steering and computes the steering radii from the robot parameters (not just by making the inner wheel turn more). The model calculates the trapezoid geometry automatically so you usually don’t need to tweak Ackermann-specific variables by hand.
- **Rear-Wheel Drive**: Two individual motors drive the rear wheels. Both standard yellow DC motors and N20-type motors are supported.
- **Modular Head Mount**: The head mount is designed to accommodate two Raspberry Pi Camera Module 3 or more sensors (e.g., day/night configuration).
- **Extendable Power Tiers**: Default power case for high-discharge LiPo packs (e.g., Turnigy Rapid 4S2P) plus battery holders plus slots for servo/motor driver HATs; Waveshare UPS S3 remains optional.
- **Raspberry Pi**: The chassis includes placements and bolt holes for the Raspberry Pi 5 and multiple 18650 battery holders.

### Requirements

Since `textmetrics` is used throughout the project, a nightly build of OpenSCAD is required. Also, be sure to enable `textmetrics` in the OpenSCAD editor via `Preferences -> Features -> textmetrics`. When using the CLI, pass `--enable=textmetrics` (e.g., `openscad --enable=textmetrics --backend=Manifold ...`).

### CLI workflows (Makefile)

The Python checks require Python 3.11 or newer. Set up the local test environment
once (the Makefile and Pyright both discover `.venv`):

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements-dev.txt
```

- `make help` — list available targets.
- `make tests` — run Python unit tests, Pyright, OpenSCAD assertions and Python mesh checks.
- `make tests-python` — discover `tests/test_*.py` with `unittest`; these fast tests need neither OpenSCAD nor third-party Python packages.
- `make tests-scad` — run `tests/test_*.scad`; tolerates the empty top-level warning used by logic-only tests.
- `make tests-mesh` — run every `tests/check_*.py` script; requires OpenSCAD and the Python dependencies. These checks render geometry and take longer than unit tests.
- `make typecheck` — run Pyright over all Python code in `tests/` using the configured interpreter, with strict checking for unit tests and shared log-parsing helpers.
- `make assembly` — export `scad/simple_robot/assembly.scad` to `build/export/stl/assembly.stl` and `build/export/3mf/assembly.3mf` with `--backend=Manifold --enable=textmetrics --hardwarnings` and 3MF metadata.
- `make printable` — export `scad/simple_robot/printable.scad` and every file in `scad/printable_parts/` to flattened `build/export/stl/` and `build/export/3mf/` (tires prefer the TPU material hint; falls back if unsupported).
- `make all` — run tests, then build assembly and all printable exports.
- `make clean` — remove build outputs and test temp files.

Override tools with `PYTHON=/path/to/python`, `PYRIGHT=/path/to/pyright`, or
`OPENSCAD=/path/to/openscad` on the make command line. The OpenSCAD override also
applies to Python checks. To run a single mesh check, use, for example,
`.venv/bin/python tests/check_plate_joint_mesh.py`. CI installs the same development
dependencies and runs these checks through `make all`.

The current single RC gearmotor assembly has a separate
[bracket, shaft magnet sleeve and encoder workflow](scad/motor_brackets/rc/README.md),
including its own five-part print plate and dimensional calculations.

The suspension vehicle entry is `scad/rc_robot_assembly.scad`.
[Chassis split controls, printable groups and reference dimensions](scad/suspension/front_chassis/README.md#chassis-split-controls-and-printing)
configure its structural sections and measurement overlays. Its front wheel
linkages now have a [rigid articulated assembly mode](scad/suspension/steering_characterization/README.md):
wishbones rotate about their pins, the knuckles follow their ball joints, and
fixed-length rods determine wheel heading. `front_lower_arm_angle` prescribes
the suspension pose; it does not simulate spring compression under vehicle weight.
The [upper steering bridge](scad/suspension/front_chassis/README.md#upper-steering-bridge)
connects the existing five upper mounts and has its own assembly and printable entries.

The RC assembly also displays generic **65 × 26 mm touring wheels with 12 mm
hex mounts** (a commercial envelope used, for example, by
[VRX #10417](https://www.vrx-racing.com/products/rc-tire-12mm-hex-hub-rubber-for-1-10-scale-rc-on-road-touring-cars-10417/)).
Use `show_front_wheels`, `show_rear_wheels_preview`, and `show_wheel_tires` in
`rc_robot_assembly.scad`. Wheel dimensions live in `rc_wheel_plist` in
`scad/rc_params.scad`; `mount_z` is the explicit contact-plane distance from the
inboard tire face, provisionally 15 mm, not a commercial offset specification.

Front wheels inherit the actual knuckle/bearing transforms, including solved
suspension and steering motion. Rear wheels seat on the rear axle's hex faces
and follow its hub and shaft datums. `show_rear_wheels_preview` and
`show_wheel_tires` control wheel and tire visibility. With
`show_rear_suspension=false`, rear wheels use the packaging settings
`rc_rear_wheel_preview_track`, `rc_rear_wheel_preview_axis_z`, and
`rc_rear_wheel_preview_y_offset`. The
[wheel placeholder](scad/placeholders/rc_touring_wheel.scad) has an illustrative
rim, tire grooves, and hub section; it is not a printable wheel or a verified
fit for a specific purchased wheel.

Front shock placeholders are controlled by `show_front_shocks` in
`rc_robot_assembly.scad` and `rc_chassis.scad`. Their configuration is
`front_shock_settings` and `front_shock_spec` in [rc_params.scad](scad/rc_params.scad).
Upper mounting positions use the HSP manual's page 13 numbering: 1 is outer/high,
3 is inner/low, and the preset selects 3. The lower eye attaches to the modeled
arm's single shock bore. Both eyes follow their mounting points during linkage
solving. Spacer and bolt placeholders expose the mounting stack.

The neutral front mounts require about 56.95 mm between eye centers. The shared
[shock packaging preset](scad/placeholders/hsp_shock_params.scad) specifies an
estimated 42–55 mm travel range; it is not a measured 02175 travel specification.
With `require_travel=false`, the front placeholder renders the required mounting
distance and echoes the mismatch. Set `require_travel=true` to reject a pose
outside the configured range. Actual extended and compressed eye distances are
needed to establish hardware fit.

The [rear suspension prototype](scad/suspension/rear_axle/README.md) is enabled by
`show_rear_suspension` in both vehicle entry points. Its complete
`rear_suspension_settings` plist controls component visibility and fit inspection.
The inspection entry is `scad/suspension/rear_suspension_assembly.scad`. It includes
a split differential housing, HSP 02149-inspired lower arms, paired ball-socket
hubs, a shock tower, hardware placeholders and a direct 4 mm-to-5 mm motor sleeve.
Its mounting datums follow the existing rear chassis and its joint spacing.
The 49 mm nominal arm envelope is supported by a 48.6–49 mm caliper measurement.
Measured differential geometry is defined by `differential_spec()` in
[`scad/placeholders/differential.scad`](scad/placeholders/differential.scad).
The dogbone's caliper dimensions—61.2 mm overall, 5.8 mm balls, 3.8 mm shank,
and 9.82 × 2 mm pins—are recorded in `rear_dogbone_spec` in
[`hardware_params.scad`](scad/suspension/rear_axle/hardware_params.scad).
The stock-dogbone fit and pinion/crown mesh require hardware measurements before
fitted printing. Integrated fit reports also expose the modeled motor shaft's
3.45 mm offset from the sleeve axis; the motor mounting position is fixed.

### Configurations

Two main presets are supported: the default LiPo power case stack and the UPS S3 option. Both assume two battery holders. Jump to the BOMs for details: [Full BOM (default preset)](#full-bom-default-preset) or [Full BOM (with UPS module S3)](#full-bom-with-ups-module-s3).

### Validation (quick commands)

All commands require `--enable=textmetrics --backend=Manifold`.

```sh
# Full assembly preview (PNG)
openscad -o /tmp/scad-preview.png --preview --imgsize=754,934 --backend=Manifold --enable=textmetrics --camera=0,0,0,0,0,0,1100 scad/simple_robot/assembly.scad

# Utility tests
openscad --backend=Manifold --enable=textmetrics -o /tmp/test_functions.stl tests/test_functions.scad
openscad --backend=Manifold --enable=textmetrics -o /tmp/test_plist.stl tests/test_plist.scad
```

## Ackermann Geometry

![Ackermann steering view](./demo/picar-cad-ackermann.jpg)

Ackermann steering is implemented with a rack-and-pinion mechanism that drives a single L-link (`rack_link`) mounted to one knuckle. That knuckle rotates when the rack moves, the opposite knuckle follows through a tie rod. The knuckles and tie rod form the Ackermann trapezoid, so the inside wheel turns more than the outside wheel.

> [!NOTE]
> Install the `rack_link` on only one side and on only one of the knuckles - it doesn't matter which. Movement of the rack will cause that "leading" knuckle to rotate. The leading knuckle is then connected to the second, "driven" knuckle via a tie rod.

Legacy steering parameters live in `scad/simple_robot/steering_parameters.scad`, which includes the legacy chassis and wheel settings alongside shared hardware defaults. The Ackermann geometry (angles and the required tie-rod top width) is calculated automatically from core robot dimensions such as chassis length, steering panel placement and knuckle geometry. Because of that, you will rarely need to edit Ackermann-specific variables manually - especially `steering_angle_deg`, which is derived from the layout.

## Assembly

![Interactive Assembly](./demo/interactive_assembly.gif)

The interactive guide lives in `scad/simple_robot/assembly_guide.scad`. Open it in OpenSCAD and step through the boolean checkboxes in the built-in Customizer to reveal each assembly step (power case, steering, electronics, and wheels). For a static full build view, use `scad/simple_robot/assembly.scad`.

## Structure

The project is organized into several reusable modules under the scad/ directory:

- `parameters.scad`: Central configuration file containing physical dimensions (units are in millimeters).
- `power_lid_parameters.scad`: Configuration for the power case lid.
- `simple_robot/printable.scad`: Contains all printable parts in one place. You can print all parts except the tires using either PETG (recommended) or PLA. For the tires, use TPU (e.g., TPU 95A).
  ![Single printable view](./demo/single-printable-plate.png)
- `printable_parts/`: Individual printable part sources (one part per file) used by the Makefile for per-part exports.
- `simple_robot/assembly.scad`: Fully assembled view of the robot.
  ![Overview](./demo/full_assembly.gif)
- `simple_robot/assembly_guide.scad`: Interactive assembly. See [above](#assembly).
- `simple_robot/parameters.scad`: Complete legacy assembly configuration, combining `chassis_parameters.scad`, `steering_parameters.scad`, `power_parameters.scad`, and `wheel_parameters.scad`. These domain files include shared hardware defaults from `parameters.scad` at the root of `scad/`.
- `simple_robot/chassis_parameters.scad`: Legacy chassis outline, mounting layouts, Raspberry Pi placement, and front/rear panel dimensions.
- `simple_robot/steering_parameters.scad`: Legacy steering, knuckle, servo, and Ackermann parameters.
- `simple_robot/power_parameters.scad`: Legacy power case, socket case, rails, and lid dimensions.
- `simple_robot/wheel_parameters.scad`: Legacy front/rear wheels, hubs, and tires.
- `power/`: Power case and related components.
- `simple_robot/chassis/`: Legacy chassis, front/rear panels, and rack-and-pinion steering based on Ackermann geometry.
- `head/`: Mounting system for dual Raspberry Pi cameras.
- `motor_brackets/`: Brackets for both standard (yellow) and N20-style motors.
- `simple_robot/wheels/`: Legacy front/rear wheels, hubs, and tires. These are specific to the simple robot; the suspension vehicle needs its own wheel design.
- `placeholders/`: Placeholder geometry for components such as the Raspberry Pi, servos, DC motors, battery holders, HATs, sensors, step-down voltage converters, INA260, etc. There’s a lot of stuff in there.
- `lib/`: Reusable modules. One important module is `lib/plist`, which provides helpers for working with property lists-a dict-like data structure used throughout the project because OpenSCAD doesn’t support dictionaries.

## External Details

All these details are just recommendations, you can use any other details, just don't forget to specify corresponding dimensions in `parameters.scad` and `power_lid_parameters.scad`. Reference renders and photos live in `demo/` (e.g., `demo/top-view.png`, `demo/ups_module_s3.png`, `demo/head_neck.png`, `demo/ultrasonic.png`).

### Bearings

- Four 685 (5x11x5) bearings: two are inserted into the steering knuckles and mounted on kingpin posts. To use different sizes, modify the variables `knuckle_bearing_outer_dia`, `knuckle_bearing_inner_dia`, and other relevant variables. The other two are inserted into the tie rod; the corresponding variables are `tie_rod_bearing_outer_dia`, `tie_rod_bearing_inner_dia`, and others.
- Two 693 (3x8x4) bearings are inserted into the rack link and into the knuckle arm that connects to the rack link. Both flanged and standard versions are supported.
- Two 608 (8x22x7) bearings are inserted into the front wheels.

### Servos

This project supports three **EMAX ES08MA II** servos by default. If using different models, update the following variables in `parameters.scad`:

- `steering_servo_slot_width` and `steering_servo_slot_height` for the steering servo
- `head_neck_pan_servo_slot_width` and `head_neck_pan_servo_slot_height` for the pan servo
- `head_neck_tilt_servo_slot_width` and `head_neck_tilt_servo_slot_height` for the tilt servo

### Raspberry Pi

Raspberry Pi 5 is supported by default. To use a different model, adjust the relevant variables prefixed with `rpi_` (e.g., `rpi_bolt_spacing`).

### Power Supply

#### A Turnigy Rapid-style hardcase LiPo

![Power case](./demo/top-view.png)

The default power source is a modular power case sized for a Turnigy Rapid-style hardcase LiPo (see the `lipo_pack_*` and `power_case_*` parameters). The lid supports an XT90E connector, blade fuses, a voltmeter, and a step-down regulator. Rails/clamps keep the pack fixed.

#### UPS module S3

![UPS module S3](./demo/ups_module_s3.png)

The Waveshare [UPS module S3](https://www.waveshare.com/wiki/UPS_Module_3S) is still supported, but it is no longer the default because it is not reliable enough.

If you want to use it, enable it in `parameters.scad`:

```scad
battery_ups_holes_enabled = true;
```

And in `assembly.scad`:

```scad
show_ups_hat = true;
```

You will likely also need to adjust the layout parameters for the Raspberry Pi (`rpi_chassis_y_position` and `rpi_chassis_x_position`) and perhaps disable the power case module (see the `power_*` variables).

#### Preset swap checklist

- Toggle UPS on/off: set `battery_ups_holes_enabled` in `parameters.scad` and `show_ups_hat` in `assembly.scad`.
- Enable/disable the power case stack via the `power_*` variables when switching to UPS.
- Reposition the Raspberry Pi for UPS clearance using `rpi_chassis_y_position` and `rpi_chassis_x_position`.
- Keep two battery holders enabled by default (adjust `chassis_body_battery_holders_specs` if you change count/placement).

#### Battery holders

Battery holders with different settings are supported; the presets assume two holders by default. Variables prefixed with `battery_holder*` control the default values, so you can combine different holders and settings by editing `chassis_body_battery_holders_specs`, a property list that takes precedence over the global variables.

**By mount type**

`battery_holder_mount_type` holds the global mount type: either `under_cell` (holes under each cell intercell) or `intercell` (holes between the cells). The default is `intercell`.

![Mount Types](./demo/battery_holder_mount_types.png)

**By terminal type**

`battery_holder_terminal_type` holds the global terminal type: `solder_tab` (rectangular external tabs) or `coil_spring` (circular contact with a helical spring, positive polarity). `solder_tab` (default) will also create additional slots for the contacts in the chassis.

![Terminal Types](./demo/battery_holder_terminal_types.png)

You can create as many battery holders and slots for them as you want. Here is a quick example:

```scad
chassis_body_battery_holders_specs =
  ["type", "grid",
   "size", [chassis_body_w, chassis_body_len],
   "rows",
   maybe_add_battery_holders_rows_h(
      [["cells",
        [["w", 0.5,
          "placeholder",
          ["placeholder_type", "battery_holder",
           "mount_type", battery_holder_mount_type,
           "count", 3,
           "show_battery", true,
           "terminal_type", battery_holder_terminal_type,
           "side_wall_cutout_type", battery_holder_side_wall_type]],
         ["w", 0.5,
          "placeholder",
          ["placeholder_type", "battery_holder",
           "terminal_type", "coil_spring",
           "side_wall_cutout_type", "enclosed",
           "battery_len", 70,
           "battery_dia", 21,
           "show_battery", true,
           "mount_type", "under_cell",
           "battery_color", "pink",
           "color", "black"]]]],
       ["cells",
        [["w", 0.5,
          "spin", 90,
          "placeholder",
          ["placeholder_type", "battery_holder",
           "show_battery", true,
           "count", 1,
           "mount_type", battery_holder_mount_type,
           "terminal_type", battery_holder_terminal_type,
           "side_wall_cutout_type", battery_holder_side_wall_type]]]]])];
```

Result:

![Custom battery holders](./demo/battery_holder_plist.png)

### Motors

![Motors](./demo/motors.png)

Two rear motors are supported-either standard or N20-type:

- The "n20" type refers to motors like the **GA12-N20** with a 3 mm shaft.
- The "standard" type refers to widely available yellow gear motors with a 5 mm shaft.

Rear wheel shaft size depends on the motor type. Use the variable `motor_type` in `parameters.scad` to set the proper shaft diameter.

### Camera Module

![Camera](./demo/head_neck.png)

The design supports one, two or more camera modules. The default dimensions are compatible with the Raspberry Pi Camera Module 3.

### Ultrasonic

![Ultrasonic](./demo/ultrasonic.png)

The model supports the HC-SR04 ultrasonic sensor.

### Switch buttons and fuses

![Ultrasonic](./demo/switch_buttons.png)

Switch buttons with a circular mounting type are supported, as well as two types of fuse holders: ATM and ATC mini.

### IR LED

The design also supports case for [IR Waveshare Infrared LED Light Board Module](https://www.waveshare.com/infrared-led-board.html).

The original LED board is incompatible with the Raspberry Camera Module 3, and the quality of Waveshare’s original camera is unsatisfactory.

Nevertheless, this LED board can be used with Camera Module 3 and other Raspberry Pi cameras. To do so, solder two wires (**GND** and **V+**) to the bolt holes on the LED board (the bolt holes serve both for mechanical attachment and for power). Then connect the positive wire to **3.3V** and the ground wire to **GND**.

### Bolts, Nuts and Standoffs

Since the default chassis thickness is **4 mm** (changeable via the variable `chassis_thickness`), use bolts at least **8 mm** long for fastenings that go through the chassis, depending on the nuts. I suggest using lock nuts for these bolts, but plain nuts are also acceptable.

The tables below are grouped by component. Pick only the sections relevant to your build.

Each table includes a "Variable" column that refers to a configurable variable in parameters.scad. You can change it to the bolt diameter you want to use.

#### Steering panel

| Size                     | Length (mm) | Amount | Nuts | Variable                                  |
| ------------------------ | ----------- | ------ | ---- | ----------------------------------------- |
| M2.5                     | 8           | 4      | 2    | `steering_panel_hinge_bolt_dia`           |
| M2                       | 8           | 2      | 2    | `steering_servo_bolt_dia`                 |
| M3                       | 20          | 2      | 2    | `steering_servo_mount_connector_bolt_dia` |
| M2 or M2.5 for tight fit | 10          | 4      | 4    | `steering_kingpin_post_bolt_dia`          |

#### Steering pinion

Your servo pack should already include bolts, a servo arm, and self-tapping bolts to secure the servo arm, but I'll list them here for reference as well.

##### For Servo gear

| Size | Length (mm) | Amount | Nuts | Variable                  |
| ---- | ----------- | ------ | ---- | ------------------------- |
| M2   | 4           | 1      | 0    | `steering_servo_bolt_dia` |

> [!TIP]
> The variable `steering_servo_bolt_dia` is used only in assembly views, but there are useful variables that define the diameter of the hole at the center of the pinion where you insert the servo's gearbox - `steering_pinion_center_hole_dia`. Its default size is **6.5** mm.

##### Self-tapping bolts for servo arm

Self-tapping bolts should also be included in your pack. The diameter may differ slightly, but the bolts should still fit due to the nature of self-tapping bolts.

| Size | Length (mm) | Amount    | Nuts | Variable                    |
| ---- | ----------- | --------- | ---- | --------------------------- |
| M1.5 | 4           | 2 or more | 0    | `steering_pinion_screw_dia` |

#### Steering Knuckle

| Size                     | Length (mm) | Amount            | Nuts | Variable                 |
| ------------------------ | ----------- | ----------------- | ---- | ------------------------ |
| M2.5                     | 10          | 4 (2 per knuckle) | 0    | `knuckle_shaft_bolt_dia` |
| M2 or M2.5 for tight fit | 10          | 4 (2 per knuckle) | 0    | `tie_rod_shaft_bolt_dia` |

#### Raspberry Pi

The exact bolt length depends on the standoffs you use. Since the default chassis thickness is 4 mm, you should use bolts that are at least 6 mm long.

| Size | Length (mm) | Amount | Nuts/Standoffs              | Variable            |
| ---- | ----------- | ------ | --------------------------- | ------------------- |
| M2   | 6 or higher | 4      | 4 (both nuts and standoffs) | `rpi_bolt_hole_dia` |

#### Power case stack (default LiPo setup)

Power case stack consists of four components:

- The socket case at the bottom, which holds the XT90E-M male connector and the fuse holder. It has four mounting holes for M3 standoffs that will secure it to the chassis.
- The socket’s sliding lid, also with four holes of the same spacing and size.
- The power case for a LiPo pack (e.g., Turnigy Rapid). It also has four holes of the same spacing and size as the socket components. It is mounted above the socket’s sliding lid and secured with four long M3 bolts that thread into the socket’s standoffs.
- The power case lid, with slots for a DC voltage regulator, voltmeters, a fuse holder, etc. Four M2.5 bolts clamp the lid rails, keep them short to avoid piercing the thin side walls.

##### Shared bolts

| Size | Length (mm)  | Amount | Standoffs | Variable                     |
| ---- | ------------ | ------ | --------- | ---------------------------- |
| M3   | 31 or higher | 4      | 4         | `power_case_bottom_bolt_dia` |

##### Socket case and lid

| Size | Length (mm)  | Amount | Nuts | Variable                                                 |
| ---- | ------------ | ------ | ---- | -------------------------------------------------------- |
| M3   | 12 or higher | 2      | 2    | `xt90e_mount_dia` or `power_socket_case_jack_plist` [^1] |

[^1]: `xt90e_mount_dia` is a default value used in `power_socket_case_jack_plist`, which is a property list (a dict-like data structure) used throughout the project because OpenSCAD doesn’t support dictionaries. Unlike JSON, it uses a comma (`,`) instead of a colon (`:`). To change the diameter of the mounting holes for the XT90E-M connector only for the socket case, edit the `mount_dia` property in `power_socket_case_jack_plist`.

##### Power case and lid

**Bolts:**

| Size | Length (mm) | Amount | Nuts | Variable                   |
| ---- | ----------- | ------ | ---- | -------------------------- |
| M2.5 | 6           | 4      | 4    | `power_case_rail_bolt_dia` |

**Step-down voltage regulator slot on the lid:**

By default, the slot fits the Pololu D24VXF5 step-down voltage regulator.

| Size | Length (mm) | Amount | Standoffs | Variable                          |
| ---- | ----------- | ------ | --------- | --------------------------------- |
| M2   | 4 or higher | 4      | 4         | `step_down_voltage_bolt_hole_dia` |

**Voltmeters:**

By default, there are five slots for voltmeters, with two holes for each. To change the number of bolts to four, edit `power_lid_left_slots` in `scad/power_lid_parameters.scad`. Find the entry with the `"placeholder"` property set to `"voltmeter"`. Change `slot_size` to the desired spacing.

The default `slot_size` is `[0, 27.70]` (the X and Y spacing for the four corner mounting bolt positions). If you change it, for example, to `[10, 27.70]`, four holes will be created.

| Size | Length (mm) | Amount | Standoffs    | Variable             |
| ---- | ----------- | ------ | ------------ | -------------------- |
| M3   | 4 or higher | 2      | 2 (per slot) | `voltmeter_bolt_dia` |

#### Battery holder

| Size | Length (mm) | Amount      | Nuts | Variable                  |
| ---- | ----------- | ----------- | ---- | ------------------------- |
| M3   | 8 or higher | 2 (per one) | 2    | `battery_holder_bolt_dia` |

#### UPS module S3

You should use either 4 or 8 M3 standoffs. If you use 8 standoffs, the nuts listed below are not needed.

| Size | Length (mm) | Amount | Nuts | Variable               |
| ---- | ----------- | ------ | ---- | ---------------------- |
| M3   | 8 or higher | 4      | 4    | `battery_ups_bolt_dia` |

#### Motor brackets

##### For two N20 motors

| Size | Length (mm) | Amount | Nuts | Variable             |
| ---- | ----------- | ------ | ---- | -------------------- |
| M2.5 | 8 or higher | 4      | 4    | `n20_motor_bolt_dia` |

##### For two standard (yellow) motors

| Size | Length (mm) | Amount | Nuts | Variable                                   |
| ---- | ----------- | ------ | ---- | ------------------------------------------ |
| M3   | 28          | 4      | 4    | `standard_motor_bracket_motor_bolt_hole`   |
| M2   | 8 or higher | 4      | 4    | `standard_motor_bracket_chassis_bolt_hole` |

#### Head

The head has four separately printable frame parts: a camera/front plate, an upper bridge, a side panel carrying the tilt horn, and an opposite cover panel. The bridge seats on the side panels and bolts through its downward flanges. The front plate has rearward flanges for the side-panel joints.

| Joint                       | Bolts at default dimensions | Nuts   |
| --------------------------- | --------------------------- | ------ |
| Upper bridge to side panels | 4 × M3×12                   | 4 × M3 |
| Front plate to side panels  | 4 × M3×12                   | 4 × M3 |

The side panels are 4.5 mm thick. The driven panel’s outward face has a recess matching the configured tilt horn, with single and double arms aligned along the sloping panel edge. The floor beneath the horn is 2 mm thick; increasing `head_side_panel_thickness` deepens the recess without moving the horn seat. `head_frame_bolt_l` derives the bolt length from the panel/flange stack and nut thickness.

Print [head_printable.scad](scad/head/printable/head_printable.scad) for the four-part frame layout. All individual head parts have entry points in [scad/head/printable/](scad/head/printable/):

| Entry point                                                                              | Part                             |
| ---------------------------------------------------------------------------------------- | -------------------------------- |
| [head_front_printable.scad](scad/head/printable/head_front_printable.scad)               | Camera/front plate               |
| [head_bridge_printable.scad](scad/head/printable/head_bridge_printable.scad)             | Upper bridge                     |
| [head_side_panel_printable.scad](scad/head/printable/head_side_panel_printable.scad)     | Side panel with tilt horn recess |
| [head_side_cover_printable.scad](scad/head/printable/head_side_cover_printable.scad)     | Opposite cover panel             |
| [head_neck_printable.scad](scad/head/printable/head_neck_printable.scad)                 | Neck servo bracket               |
| [head_ir_case_printable.scad](scad/head/printable/head_ir_case_printable.scad)           | IR enclosure with top-mount foot |
| [head_ir_case_rail_printable.scad](scad/head/printable/head_ir_case_rail_printable.scad) | IR retaining rail                |

Print one of each. Each entry places its bed face at Z=0. Side-panel lettering and counterbores, the horn recess, and front/bridge flanges face upward on the bed. `make printable` includes the head parts through the entry points in `scad/printable_parts/`.

The front and bridge flanges have eight hex nut pockets. `head_frame_pocket_nut_d` specifies their diameter **across corners**, with a default of 6.53953 mm; `head_frame_pocket_nut_h` specifies their 2.49 mm depth.

Both side panels carry raised **Ackermann PI** text between the horizontal slots. The cover also carries **Pi Explorer** along its sloping edge, parallel to the horn's single-arm axis. The text is black, bold, and raised 0.6 mm by default. `head_side_panel_texts` and `head_side_cover_texts` in [parameters.scad](scad/parameters.scad) independently select the `main` and `tilted` label presets. Tilted text is available only on panels without a horn recess.

Each label exposes `enabled`, `text`, `font`, `color`, `spacing`, `size`, `height`, and `padding`. Set `head_side_text_enabled=false` to hide all lettering, or set a label's `enabled=false` or `text=""` to hide that label. `size=undef` fits the measured glyph bounds within the available area, preserving proportions. A numeric `size` uses OpenSCAD's text-size units and must fit within that area. `padding=[horizontal, vertical]` reserves a margin in millimeters. Fonts must be installed on the rendering machine. Color appears in previews and color-aware exports; STL contains the raised geometry only.

Customize a side by merging its complete nested presets at the configuration site, for example:

```scad
head_side_cover_texts = [
  "main", plist_merge(head_side_text_default_spec,
                       ["text", "Rover 01",
                        "font", "Liberation Sans:style=Italic",
                        "spacing", 1.1,
                        "size", 2.5,
                        "color", "black"]),
  "tilted", plist_merge(head_side_tilted_text_default_spec,
                         ["text", "Explore more"])
];
```

Mount the cameras to the front plate, then bolt both side panels to its flanges with the nuts accessible from inside. Attach the IR enclosure to the upper bridge before installing the bridge. Seat the bridge over the panels and install its four side bolts. `show_frame_bolts` and `show_frame_nuts` display these fasteners in `head_mount` and `head_neck`.

##### For two Raspberry Pi Camera Module 3 boards

| Size | Length (mm) | Amount                | Nuts | Variable             |
| ---- | ----------- | --------------------- | ---- | -------------------- |
| M2   | 5 or higher | 8 (4 for each camera) | 8    | `head_camera_bolt_d` |

As with the steering servo, your servo pack should already include bolts, a servo arm, and self-tapping bolts to secure the servo arm. The diameter of the hole on the head where the tilt-servo gearbox mounts is defined by `head_servo_mount_dia`.

The corresponding hole for the pan servo on the chassis is controlled by `chassis_pan_servo_slot_dia`.

#### Head neck

| Size | Length (mm) | Amount | Nuts | Variable                        |
| ---- | ----------- | ------ | ---- | ------------------------------- |
| M2   | 6 or higher | 2      | 2    | `head_neck_pan_servo_bolt_dia`  |
| M2   | 6 or higher | 2      | 2    | `head_neck_tilt_servo_bolt_dia` |

#### IR Case for the Infrared LED Light Board

The head carries one forward-facing IR enclosure centered above the upper bridge. Its bottom foot has four mounting holes and two side gussets. Print [head_ir_case_printable.scad](scad/printable_parts/head_ir_case_printable.scad) and the separate [IR retaining rail](scad/printable_parts/ir_case_rail_printable.scad).

| Joint                   | Bolts at default dimensions | Nuts   | Hole diameter parameter |
| ----------------------- | --------------------------- | ------ | ----------------------- |
| IR foot to upper bridge | 4 × M3×10                   | 4 × M3 | `ir_case_mount_bolt_d`  |
| IR retaining rail       | 2 × M2×10 or longer         | 2 × M2 | `ir_case_rail_bolt_dia` |

`ir_case_mount_bolt_length(mount_thickness)` derives the foot bolt length from the foot, bridge, and nut thicknesses. The generic `ir_case` and `ir_case_printable` interfaces accept `mount="top"` for the bottom foot or `mount="side"` for lateral brackets. The head assembly uses `mount="top"`.

`ir_case_mount_interface()` exposes the foot size, hole-grid origin, center spacing, clearance diameter, and hardware radius. `ir_case_mount_bolt_spacing_y` sets the spacing along the foot’s depth; the X spacing follows the available width between the gussets. `ir_case_mount_rear_pad` sets the rear hole-center to foot-edge distance. Front and side pads provide clearance from the bolt heads to the enclosure and gussets.

`head_bridge_ir_mount()` places this interface on the bridge. `head_bridge_slot_layout()` fits the rear cutouts into the remaining depth, preserving `head_bridge_slot_mount_pad` before the foot and `head_bridge_slot_side_pad` beside the flanges. Slot width and edge-to-edge gap are controlled by `head_bridge_slot_width` and `head_bridge_slot_gap`. The first slot is centered on Y=0, forming a half-slot at the rear edge. The default layout contains that half-slot and two enclosed slots. `head_cutout_corner_r="50%"` rounds the bridge and side-panel slots.

#### Ultrasonic case for HC-SR04

| Size | Length (mm)  | Amount | Nuts | Variable                         |
| ---- | ------------ | ------ | ---- | -------------------------------- |
| M2.5 | 6 or higher  | 2      | 2    | `front_panel_connector_bolt_dia` |
| M2.5 | 10 or higher | 2      | 2    | `front_panel_bolt_dia`           |

`front_panel_connector_bolt_dia` defines the diameter of the bolt hole on the bracket that connects to the chassis, and `front_panel_bolt_dia` defines the diameter of the bolt hole on the front panel that secures the ultrasonic sensor, which is placed between the front panel and the bracket.

#### Wheel hubs

Each wheel hub requires 6 M2.5 (or M3 for a very tight fit) bolts and nuts.

| Size                     | Length (mm)  | Amount               | Nuts | Variable           |
| ------------------------ | ------------ | -------------------- | ---- | ------------------ |
| M2.5 or M3 for tight fit | 12 or higher | 12 (6 per wheel hub) | 12   | `wheel_hub_bolt_d` |

### Switch buttons and fuses

**Bolts**

| Size | Length (mm) | Amount | Nuts | Variable               |
| ---- | ----------- | ------ | ---- | ---------------------- |
| M3   | 6 or higher | 4      | 4    | `panel_stack_bolt_dia` |

**Standoffs**

Since the two panels are connected with standoffs, the required standoff height depends on the height of the fuse holders and switch buttons. Usually, you should use 6-8 standoffs (12-15 mm) for the button panel and four 12 mm standoffs for the fuse panel.

## Full BOM (default preset)

Assumes two battery holders are installed alongside the default LiPo power case stack. Currently using Waveshare 16-channel Servo Driver HAT and Waveshare RPi Motor Driver Board, but planning/recommending Pololu Dual MC33926 Motor Driver for Raspberry Pi and a Pololu servo driver HAT (model TBD).

**Core components**

- Printed parts from `scad/simple_robot/printable.scad` (PETG/PLA) and TPU tires
- 1x Raspberry Pi 5
- 3x EMAX ES08MA II servos (steering + pan + tilt)
- 2x N20 rear motors (default `motor_type`)
- 2x Raspberry Pi Camera Module 3
- 1x HC-SR04 ultrasonic sensor
- 1x IR Waveshare Infrared LED Light Board Module
- 1x Servo driver HAT, 1x motor driver HAT (see note above)
- 4x 685 bearings, 2x 693 bearings, 2x 608 bearings
- Turnigy Rapid-style 4S2P LiPo + XT90E connector, Pololu D24VXF5 regulator, 5x voltmeters, 4x fuse holders (between LiPo and toggle switch, toggle switch and RPi, one each for motor/servo HATs), 3x toggle switches
- 2x 18650 battery holders (see `battery_holder*` parameters)

**Hardware summary (see bolt lengths in the section above)**

Fuse routing: LiPo -> fuse -> toggle -> fuse -> RPi; dedicated fuses feed the motor and servo HATs.

| Subassembly                                                 | Bolts                                                                    | Nuts | Standoffs/Notes                                                   |
| ----------------------------------------------------------- | ------------------------------------------------------------------------ | ---- | ----------------------------------------------------------------- |
| Steering panel                                              | M2.5×8 (4), M2×8 (2), M3×20 (2), M2/M2.5×10 (4)                          | 10   | —                                                                 |
| Steering pinion                                             | M2×4 (1), M1.5 self-tapping (2)                                          | 0    | Uses servo arm hardware                                           |
| Steering knuckles                                           | M2.5×10 (4), M2/M2.5×10 (4)                                              | 0    | —                                                                 |
| Raspberry Pi                                                | M2×6+ (4)                                                                | 4    | 4× standoffs                                                      |
| Power case stack (LiPo, socket, lid, regulator, voltmeters) | M3×31+ (4), M3×12+ (2), M2.5×6 (4), M2×4+ (4), M3×4+ for voltmeters (10) | 6    | 4× long M3 standoffs, 4× for regulator, 10× for voltmeters        |
| Battery holders on chassis (2×)                             | M3×8+ (4)                                                                | 4    | —                                                                 |
| Switch buttons & fuse panels                                | M3×6+ (4)                                                                | 4    | 6–8 standoffs (12–15 mm) for button panel, 4×12 mm for fuse panel |
| Motor brackets (N20 pair)                                   | M2.5×8+ (4)                                                              | 4    | —                                                                 |
| Head (2 cameras)                                            | M2×5+ (8), M3×12 (8)                                                     | 16   | Camera and frame fasteners                                        |
| Head neck                                                   | M2×6+ (4)                                                                | 4    | —                                                                 |
| IR case                                                     | M3×10 (4), M2×10+ (2)                                                    | 6    | Top mounting foot and retaining rail                              |
| Ultrasonic bracket                                          | M2.5×6+ (2), M2.5×10+ (2)                                                | 4    | —                                                                 |
| Wheel hubs (pair)                                           | M2.5×12+ (12)                                                            | 12   | Use M3 for tighter fit                                            |

## Full BOM (with UPS module S3)

Assumes two battery holders are installed; this variant omits the LiPo power case stack in favor of the UPS module S3. Currently using Waveshare 16-channel Servo Driver HAT and Waveshare RPi Motor Driver Board, but I am planning and recommending Pololu Dual MC33926 Motor Driver for Raspberry Pi and a Pololu servo driver HAT (model TBD).

**Core components**

- Printed parts from `scad/simple_robot/printable.scad` (PETG/PLA) and TPU tires
- 1x Raspberry Pi 5
- 3x EMAX ES08MA II servos (steering + pan + tilt)
- 2x N20 rear motors (default `motor_type`)
- 2x Raspberry Pi Camera Module 3
- 1x HC-SR04 ultrasonic sensor
- 1x IR Waveshare Infrared LED Light Board Module
- 1x Servo driver HAT, 1x motor driver HAT (see note above)
- 4x 685 bearings, 2x 693 bearings, 2x 608 bearings
- Waveshare UPS module S3 (+ 4 or 8 M3 standoffs), 3x toggle switches, 2x fuse holders (one each for motor/servo HATs), 5x voltmeters
- 2x 18650 battery holders (see `battery_holder*` parameters)

**Hardware summary (see bolt lengths in the section above)**

Fuse routing: UPS -> fuse -> RPi; dedicated fuses feed the motor and servo HATs.

| Subassembly                     | Bolts                                           | Nuts | Standoffs/Notes                                                   |
| ------------------------------- | ----------------------------------------------- | ---- | ----------------------------------------------------------------- |
| Steering panel                  | M2.5×8 (4), M2×8 (2), M3×20 (2), M2/M2.5×10 (4) | 10   | —                                                                 |
| Steering pinion                 | M2×4 (1), M1.5 self-tapping (2)                 | 0    | Uses servo arm hardware                                           |
| Steering knuckles               | M2.5×10 (4), M2/M2.5×10 (4)                     | 0    | —                                                                 |
| Raspberry Pi                    | M2×6+ (4)                                       | 4    | 4× standoffs                                                      |
| UPS module S3 mount             | M3×8+ (4)                                       | 4    | Use 4 or 8 M3 standoffs; nuts not needed with 8 standoffs         |
| Battery holders on chassis (2×) | M3×8+ (4)                                       | 4    | —                                                                 |
| Switch buttons & fuse panels    | M3×6+ (4)                                       | 4    | 6–8 standoffs (12–15 mm) for button panel, 4×12 mm for fuse panel |
| Motor brackets (N20 pair)       | M2.5×8+ (4)                                     | 4    | —                                                                 |
| Head (2 cameras)                | M2×5+ (8), M3×12 (8)                            | 16   | Camera and frame fasteners                                        |
| Head neck                       | M2×6+ (4)                                       | 4    | —                                                                 |
| IR case                         | M3×10 (4), M2×10+ (2)                           | 6    | Top mounting foot and retaining rail                              |
| Ultrasonic bracket              | M2.5×6+ (2), M2.5×10+ (2)                       | 4    | —                                                                 |
| Wheel hubs (pair)               | M2.5×12+ (12)                                   | 12   | Use M3 for tighter fit                                            |

## RC setup station

The [mechanical setup station](docs/mechanical-setup-station.md) uses printed
0.5° scales, hub-mounted bearing stands, and a sliding chassis-reference frame.
It measures individual toe, camber and steering, with a procedure and calculator
for hysteresis, return to center and Ackermann odometry calibration. The guide
includes exact hardware quantities, print exports and loaded-height setup.

Enable `show_setup_station` in `scad/rc_robot_assembly.scad` and select
`setup_station_design="mechanical"`. The optional
[advanced probe-based station](docs/setup-station.md) is selected with
`setup_station_design="advanced"`.
