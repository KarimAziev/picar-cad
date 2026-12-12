# Advanced RC setup station

This station replaces all four wheels with hex-mounted measurement targets.
It supports toe, camber, individual steering angle, steering symmetry,
Ackermann checks, reversal hysteresis, bump steer and camber gain. The target
accuracy is **0.1° after calibration and physical acceptance checks**.

## Files and controls

- `scad/rc_robot_assembly.scad`: set `show_setup_station=true` and
  `setup_station_design="advanced"`. Station mode
  hides the wheels and solves the front linkage at `front_lower_arm_angle`,
  `steering_servo_angle`, and `front_steering_hole`. The displayed steering input
  drives the bellcrank model; it is not a measured servo-to-wheel calibration.
- `show_setup_targets`, `show_setup_platforms`, `show_setup_board`,
  `show_setup_hardware`, `show_setup_jacks`, and `show_setup_probe` control the
  individual station elements. Keep all chassis joint separations at zero.
- `scad/setup_station/parameters.scad`: complete named presets for targets,
  platforms, probe bridge, chassis jacks and station. Corner lists are ordered
  **FL, FR, RL, RR**. `corner_enabled` selects individual fixtures.
- `scad/setup_station/preview.scad`: station-only view.
- `scad/setup_station/printable.scad`: select `part="target"` (front), `"rear_target"`, `"platform"`,
  `"probe"`, `"jack"`, or `"pad"`. Export each separately.

The front targets use the solved knuckle bearing-face datum, the existing
bearing gap, and hex height. Rear targets use the actual rear shaft and hex
seating datums. Rear pose follows `rear_suspension_settings`; its current
kinematic model requires zero hub camber. Physical rear camber gain can still
be measured with these fixtures. Chassis length is unchanged.

The rear target uses a compact 16 mm hub boss to clear the lower ball sockets;
the front boss is 25 mm. Use the corresponding printable part at each axle.

The default target has a 178 mm horizontal face, an 80 mm vertical measurement
span, a 12 mm hex pocket and an accessible M4 nut. Its two ball contacts are spaced 50 mm fore/aft, at the
wheel center's axial offset: `width/2 - mount_z`, currently -2 mm from the hex
face. This preserves the nominal load lever arm about the upright. The spherical feet
let the target follow camber without a flat shoe forcing the upright vertical.

At the default solved front pose, the model reports a 56.95 mm shock eye
distance against a configured 42–55 mm range. Use measured suspension poses
and verify mechanical stops; that displayed pose is not a certified ride height.

The installed suspension and steering hardware is HSP 94122. The HSP on-road
manual identifies the stock wheel hex as 02100 and the aluminum option as
02134B / 122042 (printed pages 20 and 23 in the local manual listed in
[the HSP reference notes](hsp-94122-rear-reference.md)).

The physical wheel adapter measures **11.98 mm across opposite flats** in the
caliper photograph. Both target presets use the corresponding nominal
`hex_af = 12` mm interface. `hex_af` always denotes the across-flats dimension.
The default 0.15 mm across-flats clearance produces a 12.15 mm pocket: 0.17 mm
total clearance relative to the measured adapter, or approximately 0.085 mm
per flat when centered, before printing tolerances. Axial nut preload seats the
target against the adapter face; the pocket clearance alone does not establish
angular repeatability.

The front stub projection, bearing gap and adapter thickness in CAD remain
installation assumptions. Verify adapter depth, axle diameter, seating face,
nut/socket access and usable thread length against the fitted hardware. A
2.5 mm clamp web, washer and nut must fit the available thread with full nut
engagement; the nut must clamp the web against the hex face without bottoming
on the shaft shoulder.

For example, select measured corner radii at the configuration site (the numbers
below illustrate the syntax and must be replaced with measurements):

```scad
fl_target = plist_merge(setup_target_spec, ["loaded_radius", 31.0]);
fr_target = plist_merge(setup_target_spec, ["loaded_radius", 31.1]);
rl_target = plist_merge(setup_rear_target_spec, ["loaded_radius", 31.2]);
rr_target = plist_merge(setup_rear_target_spec, ["loaded_radius", 31.2]);
setup_station_settings = plist_merge(setup_station_spec,
                                      ["targets", [fl_target, fr_target,
                                                   rl_target, rr_target]]);
```

## Fabricate and assemble

Print two front targets, two rear targets, four platforms, one portable probe bridge and, for travel
sweeps, three jack bases and pads. Start with one target to verify the hub fit.
Use a dimensionally stable rigid filament, at least six perimeters and solid
regions around the boss, ball seat, nut pockets and probe clamps. Start at
0.2 mm layers. The target entry point places the broad face on the bed. Print
platforms and jack bases flat, probe bridge upright, and pads with their socket
opening up using slicer rotation/support as needed. Ream/drill measuring bores
after printing. Deburr the hex seating floor without tilting it.

Additional mechanical parts:

| Part | Quantity / specification |
| --- | --- |
| Reference slab | One stiff, flat, supported board or surface plate; verify local flatness and twist under the robot load. The CAD slab is an envelope, not a printable precision surface. |
| Target face | Four flat 2 mm aluminum or steel T faces: 178 × 18 mm horizontal bar and 18 × 80 mm stem above it. Three M3 through holes at local (-50,0), (50,0), (0,50); a central 12 mm nut-access hole. A one-piece T avoids a step at the intersection. |
| Face fasteners | Twelve M3 screws, washers and nuts; determine length from web plus face and nut thickness. Retain wrench access behind the target. Bed/shim the faces flat before tightening. |
| Support balls | Eight 6 mm hardened steel balls, bonded into the target sockets; keep adhesive off the exposed spherical contact. |
| Slip surfaces | Four 110 × 110 mm smooth steel sheets with thin PTFE sliding film; measure the combined thickness (`skin_h`). Check sliding friction under corner load. |
| Platform adjusters | Twelve M6 × 60 fully threaded metal screws, captive hex nuts, jam nuts and non-marring tip pads. Pocket AF 10.2 mm and depth 5.2 mm; verify nut fit. |
| Chassis jacks | Three M8 × 80 screws, captive nuts and jam nuts; AF 13.2 mm pockets. Fit pads and clamp bases to the board during a sweep. |
| Probe bridge | Three low-force indicators with 8 mm stems and known accuracy, three M3 clamp screws in tapped 2.5 mm pilots, and a means to clamp the base to the slab. Ream stems to a sliding fit; clamp lightly. |
| Reference instruments | Precision square/straightedge, height/depth measurement tools and gauge blocks. For large steering angles, an independently calibrated rotary angle reference with error ≤0.02°. |

Use the existing axle nuts with suitable metal washers if the shaft allows them.
Use consistent tightening torque determined for the actual axle; crushing the
printed web changes the measurement plane. Check the finished face against a
straightedge and shim to remove bow. The bridge bores set a nominal 100 mm toe
baseline and 80 mm vertical rise: **measure their actual centers** after printing.

The three platform screws bear on the slab. Adjust them from below, lock with
jam nuts against the underside, and keep the top sheet removable for nut access.
The screws must retain full captive-nut engagement at every setting. Translate
the whole platform on the board to center the pair of balls; leave both free to slide
in X/Y on its top sheet. The two contacts stabilize target clocking about the axle. Either ball near an edge means the platform needs repositioning.
Do not add a pivot pin under the ball: steering produces both rotation and
translation due to caster and steering-axis offset.

## Preserve the loaded condition

1. Fit the normal tires, battery and operating payload. On the reference slab,
   settle the suspension by rolling forward, reversing and gently cycling it.
   Record both settling directions if they produce different results.
2. Mark three accessible rigid underside chassis datums. Measure their heights,
   each axle center's height, shock eye-to-eye distances and corner weights if
   scales are available. Record left/right differences instead of averaging them.
3. Raise the whole reference condition on equal rigid blocks if needed for screw
   clearance. Keep the difference between hub height and chassis height exactly
   as recorded. The station's `board_drop` provides adjustment clearance in CAD;
   it is not the tire's loaded radius or a measured ride height. Set `board_z`
   explicitly to hold the slab datum fixed when changing rear pose settings.
4. Support the chassis temporarily, remove the wheels, and fit the four targets.
   For each target, set `loaded_radius` from the measured wheel-center height
   above the tire contact plane. `undef` only uses nominal `tire_d/2` for preview.
   Adjust platform heights until all three chassis datums and shock lengths
   reproduce the loaded readings. At camber, the balls' tangent height differs
   slightly from the upright radius; the physical height check takes precedence.
5. Remove the temporary chassis supports for loaded static measurements. Verify
   every corner carries load and no chassis jack contacts the chassis. Compare
   corner weights and correct the mass change from removed wheels/added fixtures
   with small ballast at the corresponding uprights when it is significant.
6. Check fore/aft clocking of each T target: its horizontal bar must be level.
   Rotate the axle/hex with the clamped target to level it, leaving the hub nut
   tight. Disconnect a dogbone if the drivetrain prevents clocking; document
   that change because drivetrain preload can influence the result.
7. Repeat settle-and-read cycles. If platform friction, target rocking or axle
   rotation changes the result, resolve it before taking alignment readings.

A static rendering cannot establish spring sag, corner weight, friction or
loaded ride height. For a sweep, preserve the recorded chassis position with
jacks and deliberately move the tested hub relative to it.

## Establish chassis coordinates and calibrate

Vehicle +X is right, +Y is forward, +Z is up. Establish a longitudinal reference
from the midpoints of two widely separated symmetric chassis mounting pairs.
Clamp a straightedge parallel to that line and square a transverse reference to
it. Do not establish straight ahead from a wheel that may already have toe.
Check the reference again after moving or reversing loads on the robot.

Zero the three indicators against a common flat plane parallel to the
longitudinal reference. Check their relative readings with gauge blocks over
the travel actually used. Align their axes horizontally and perpendicular to
the reference plane. Set bridge height so the lower two tips contact the
horizontal metal bar at equal height; the upper tip contacts the vertical bar.
Adjust `hub_h` before printing, or use verified parallel blocks under the bridge.
Clamp its base only after the tips are within travel, with light contact force.

The default target envelope fits approximately ±35° steering with a 100 mm
probe spacing when clocked level, but indicator travel is much smaller than
this envelope. Reposition and re-zero the bridge as described below. Confirm
all three contacts remain on flat metal, away from the holes and edges.

Remove/refit each target at least five times. Record wheel-nut torque, index on
the hex, face runout and angle spread. Rotate/re-index the target on an unloaded
hub and re-clock it to check seating error. A result that moves with the target
points to fixture error; a result that stays with the upright points to the
vehicle. Correct repeatable face error using a square calibration mandrel or
surface-plate setup; do not zero an unknown vehicle angle away.

## Read toe and camber

At equal lower-probe height, record signed global X coordinates `xF` and `xA`
at forward/aft probe positions separated by measured distance `B`. Record `xU`
at their Y midpoint and height `H` above them. Convert indicator direction to
+X on **both** sides: equal positive displacement must mean movement to vehicle
right. Absolute X zero cancels, but all three indicators must share one datum.

```text
a = (xF - xA) / B
b = (xU - (xF + xA)/2) / H
heading = atan(-a)
camber = atan(side * b / sqrt(1 + a*a))
side = -1 left, +1 right
```

Angles are in degrees. Heading is positive toward vehicle left. Camber is
positive when the top leans outboard. `setup_plane_angles()` implements these
expressions, including the camber correction at nonzero steering. Translation
of the hub cancels in the differences. For straight-ahead toe, positive toe-in
is `side * heading`; total toe-in is `heading_right - heading_left`. Record the
individual values as well as total toe. Measure the rear wheels too; their
average heading estimates rear thrust direction relative to the chassis.

## Individual steering, symmetry and Ackermann

1. At loaded height, record both front headings at the commanded center,
   approached from each direction. Use a fixed steering supply voltage.
2. Sweep commands slowly through equal left/right steps. At each settled step,
   read **both** wheels independently. Record command, left/right heading and
   camber, approach direction, hub height and any servo position feedback.
3. For angles exceeding indicator travel, rotate and translate the bridge toward
   the target. Measure its longitudinal reference rotation `beta` independently
   with the calibrated angle reference, re-zero its probes on that rotated flat
   plane, then read the residual angle. Global heading is `beta + residual`.
   Camber uses the same plane formula in the bridge's horizontal frame. A printed
   angle scale or an instrument with only 0.1° display resolution cannot verify
   the requested accuracy by itself.
4. Compare left-wheel left-turn travel with right-wheel right-turn travel and
   the complementary outer-wheel pair. Report both absolute headings and changes
   from each wheel's measured center; subtraction of center toe is useful for
   linkage symmetry but does not describe the actual wheel directions.
5. For low-speed ideal Ackermann, using positive inner/outer magnitudes:

   `cot(outer) - cot(inner) = T/L`

   `L` is the measured wheelbase. `T` is the spacing of the front steering-axis
   ground intersections, not automatically the tire-center track. With inclined
   steering axes, project the actual upper/lower ball centers to the ground
   plane. `setup_ackermann_residual()` returns left side minus right side of this
   equation. Use several angles away from zero; cotangent is ill-conditioned
   near center. Compare left and right turns. This is a geometric reference;
   it does not establish a tire-slip optimum or guarantee straight driving.

For a stricter check with unequal tracks or shifted steering centers, draw each
wheel's rolling direction in the measured ground plane. Their perpendiculars
should meet at a common instantaneous center on the rear axle line. Record the
measured datums used for the comparison.

## Backlash and hysteresis

With the drivetrain disabled, command the same center from equal positive and
negative steering excursions. Wait the same dwell time and record both wheels.
Repeat five complete cycles. The difference at the same command is reversal
hysteresis; report its spread, not just one maximum. Repeat at several nonzero
commands to separate center behavior from end-stop effects.

For mechanical backlash, hold the bellcrank/servo horn with a rigid stop and
apply equal, small, opposite tangential forces at a known radius on each
horizontal target. Use a spring scale and record force and lever arm. Read the
wheel angle while loaded and again after release. The unloaded discontinuity
estimates free play; loaded movement also includes elastic compliance. Test the
wheel bearings, upright pivots, tie-rod ends and servo separately by moving the
stop downstream. Do not confuse servo control deadband with linkage clearance.

To investigate forward/reverse sensitivity, apply equal fore/aft loads near the
hub/contact-height datum while holding steering command and chassis reference.
Record toe and rear thrust changes under each load. Keep probe force constant.
The setup station is a static fixture: do not run the drive motor on it.

## Bump steer and camber gain

1. Record the loaded condition first. Position the three chassis jacks under the
   marked rigid pads and lock their heights to reproduce those datum readings.
   Verify pitch and roll. In CAD, set `jack_positions` to the chosen clear pads;
   the example coordinates require a physical underside clearance check.
2. Remove spring preload for the tested suspension by removing the spring or
   disconnecting the shock, and disconnect any anti-roll coupling as needed.
   Keep the steering tie rod connected and lock the steering input mechanically.
   Remove drivetrain binding only when necessary and record the configuration.
3. Raise/lower that corner's slip platform by adjusting all three screws equally.
   Keep its sheet level and both balls free to move horizontally. Measure **actual
   hub Z displacement**, not screw turns or lower-arm angle. Zero it at the
   recorded loaded hub-to-chassis height.
4. Sweep from measured droop to measured bump in 1 mm increments (smaller near
   abrupt changes). Respect actual shock, joint, dogbone and chassis limits;
   the front arm-angle slider is not proof of usable mechanical travel.
5. At every step, reposition bridge height to the target and verify probe zero
   on the reference plane. Record toe and camber. Return to ride height between
   sweeps to detect drift. Repeat in the reverse travel direction and for the
   other side. During one-wheel sweeps keep the other hub at its reference height.
6. Plot `heading(z)-heading(0)` and `camber(z)-camber(0)` in degrees against
   millimeters of bump (positive up). Camber gain is the local change in camber
   divided by hub travel, in °/mm. Compare compression and rebound curves.

The ride-height-first, chassis-supported, spring-released procedure follows the
measurement principle in [Longacre's bump-steer instructions](https://longacreracing.com/pages/universal-bump-steer-gauge).
The step sizes and fixtures here are sized for this robot.

## Acceptance for the 0.1° target

At 100 mm baseline, 0.1° corresponds to 0.1745 mm differential displacement;
at 80 mm rise it corresponds to 0.1396 mm. Long targets improve sensitivity but
also amplify flex, so a readable scale alone does not establish accuracy.

Use this conservative **worst-case sum**, covering the entire measurement chain:

| Contribution | Maximum residual angle |
| --- | ---: |
| Reference alignment / rotated-bridge angle | 0.020° |
| Instrument calibration, touch-off and spacing | 0.025° |
| Hex seating, face flatness and remounting | 0.025° |
| Probe force, target and support deflection | 0.020° |
| Thermal/time drift | 0.010° |
| Total | **0.100°** |

As a starting instrument requirement, bound each corrected touch-off error to
0.015 mm or better: the worst differential is 0.030 mm, about 0.017° across
100 mm and 0.022° across 80 mm. Include probe-spacing error at large residual
angles; rotate the bridge to keep residuals small. Verify zero/reference angle,
remounting and load reversal separately, then check the complete system against
a known small angle made with a calibrated sine bar/gauge blocks. Repeat under
representative corner weight and after a measurement session. If any allocation
fails, report the measured larger uncertainty and improve that source before
claiming 0.1°. Printable mesh checks cannot certify this error budget.

Record: date, temperature, payload, tire/fixture configuration, chassis datum
heights, four hub heights, corner weights, fixture index, nut torque, command,
approach direction, left/right heading/camber, travel, probe zero, force,
repeat number and estimated uncertainty. An 8° forward/reverse heading change
alone does not identify its cause; compare steering hysteresis, load-dependent
toe, rear thrust and bearing play before changing alignment.

## Export and verify

From the repository root, using an absolute output path:

```sh
mkdir -p build/setup-station
openscad --backend=Manifold --enable=textmetrics --enable=roof --hardwarnings \
  -D 'part="target"' -o "$PWD/build/setup-station/target.stl" \
  "$PWD/scad/setup_station/printable.scad"
```

Repeat for `rear_target`, `platform`, `probe`, `jack` and `pad`. A target fits a 220 mm bed;
platforms are 110 × 110 mm. Keep this feature's plate separate from the legacy
robot printable plate. Run `make tests` and
`.venv/bin/python tests/check_setup_station_mesh.py`. The tests check datums,
angle reconstruction, mirrored placement, solid connectivity, print-bed
orientation, hex clearance and support-ball clearance.
