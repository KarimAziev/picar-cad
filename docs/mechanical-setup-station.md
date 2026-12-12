# Mechanical RC setup station

Four hub-mounted bearing stands measure individual toe, camber and steering
against the **chassis centerline**. Each stand has an engraved horizontal scale
from −75° to +75° and a camber scale from −15° to +15°. Both have 0.5° divisions and longer 1°/5° ticks. Steering numbers are spaced
5° apart; camber labels are at −10°, 0° and +10° to keep the upright scale legible. Positive horizontal angles point the wheel
toward the vehicle's left; positive camber leans its top outboard.

The hardware consists of 16 flanged bearings from the available **8 OD × 3 ID × 3 wide**
stock, M3 fasteners, and the robot's four existing wheel nuts. Each flange is
**9.16 mm OD × 0.56 mm thick**, with that thickness included in the 3 mm total
bearing width. The other bearing
sizes, including those installed in the bellcranks and knuckles, remain available
for the vehicle. Use the existing smooth, rigid table and the caliper used to
measure the wheel hex. Printed parts include the scales, indicators, reference
frame, sliding guides, spacers and a zero-setting square.

This follows the bearing-supported hub stands and readable mechanical graduations
used by [HUDY's touring-car system](https://www.hudy.net/xhudy/products/proddesc.php?kategoria=64&prod_id=261)
and the [SkyRC setup-system range](https://www.skyrc.com/help/download/catalog/catalog.pdf).
The printed sliding reference frame provides the chassis-direction datum for
independent wheel readings.

## Assembly views

The complete vehicle at CAD neutral:

![Mechanical station at CAD neutral](../demo/mechanical-station-neutral.png)

The complete vehicle at a 12° CAD bellcrank input:

![Mechanical station at a nonzero steering input](../demo/mechanical-station-steering.png)

One stand showing its 0.5° graduations, a 20° horizontal indication and −3° camber:

![Mechanical scale and pointer detail](../demo/mechanical-station-detail.png)

The locating joints and separate printed parts of one stand:

![Exploded base and four-piece yoke](../demo/mechanical-station-split.png)

These are CAD poses. Obtain the real servo-command map from physical readings.

## What moves, and what the scales measure

The load path is hub → camber bearings → yoke → two yaw bearings → floating base
→ table. A stand's hub axis is at the tire-center offset specified by
`rc_wheel_plist`, 2 mm inboard of the hex seating face in this robot. The hex
socket is **12 mm across flats**, with 0.15 mm added clearance; the measured
11.98 mm hex is the nominal 12 mm interface. Front and rear bosses have different
diameters to clear their respective upright hardware.

The yoke turns on a vertical spindle 12 mm outboard of the hub center, clearing
the actual front lower arm, and carries the steering pointer. Its
base carries the steering scale. The entire base can translate in X and Y.
An unloaded crossed-slide sleeve follows a longitudinal frame rail and accepts
the base's transverse tongue. This keeps the scale zero parallel to the chassis
as the suspension moves the hub. The scale and pointer pivot translate together;
there is no fixed table-center assumption in the angle reading.

The camber carrier pivots on a fore/aft bearing pair inside the yoke. Its separate
needle is clamped to the rotating trunnion screw. Thus steering does not become a
camber reading. The hub axle can rotate to clock the fixture into its working
orientation; the wheel nut clamps the carrier to the hex face.

Printed guides have finite friction and clearance. Verify free translation and
repeatable readings under the vehicle's weight before collecting a calibration.
**0.5° is the graduation interval, not a certified accuracy claim.** A useful
initial acceptance criterion is repeatability within one division. Record the
observed scatter; do not report 0.1° accuracy from these scales.

## Record loaded heights before printing the yaw rotors

1. Fit the tires, normal battery, electronics and payload. Set the usual spring
   preload and steering neutral. Put the robot on the intended table, roll it
   forward and backward gently, and settle the suspension without pressing it
   down into an artificial pose.
2. Measure table-to-axle-center height **at the tire center plane** at FL, FR,
   RL and RR. A tangent measurement to a concentric feature needs half its
   measured diameter added/subtracted. If measuring at the exposed axle end,
   account for its outboard distance `d` from the tire center plane:
   `center_height = end_height + d × sin(camber)`, with positive camber outward.
   The nominal center plane is 2 mm inboard of the hex seating face. Repeat
   after settling and record chassis underside heights at four accessible,
   rigid corner datums as an independent check.
3. Use those four hub heights for the four `yoke_rotor_*` parts. Their supported
   range is 31 mm and above. If a measured height is below 31 mm, the yoke/base stack
   requires a dimensional revision before fabrication.
4. The source's `loaded_h=[undef,undef,undef,undef]` derives **CAD packaging
   heights**: approximately 32.50 mm front and 32.11 mm rear at the default pose.
   These are not measurements of tire compression. A supplied kit exported
   without `--heights` contains those nominal rotors; set measured values when
   exporting your four rotors. The bridge and both cheeks are common parts.

The vehicle retains its springs and payload during alignment. After installing
all four stands, check all four chassis datum heights again. They should reproduce
the tire-supported values within your measurement repeatability. If a stand
needs a height correction, re-export its yaw rotor using `pivot_h`; preserve the
original datum readings. Do not hold the chassis on a separate support during
loaded measurements. If it rocks, a stand
binds, or a datum height changes, resolve that before taking readings.

## Exact bill of materials

The complete kit requires the following hardware. Lengths are measured under the
head. The frame uses recessed socket heads up to 6.2 mm diameter and 3 mm high.
Use M3 nuts approximately 2.4 mm thick and washers approximately 0.5 mm thick;
check that every tightened screw engages the full nut and clears moving parts.

| Hardware | Quantity | Allocation |
|---|---:|---|
| Flanged bearing, 8 mm OD × 3 mm ID × 3 mm total width; flange 9.16 mm OD × 0.56 mm | 16 | Two yaw and two camber bearings per stand; 3 of the 19 remain |
| M3 × 4 socket-head bolt | 4 | Guide-foot lateral preload, one per stand |
| M3 × 8 socket-head bolt | 16 | Eight side-rail splices and eight rotor/bridge clamps |
| M3 × 10 socket-head bolt | 12 | Four rotor-key preload screws and eight plain-cheek clamps |
| M3 × 12 socket-head bolt | 16 | Eight guide-foot clamps and eight scale-cheek clamps |
| M3 × 14 socket-head bolt | 24 | Four yaw spindles, four short camber trunnions and 16 crossbar-splice bolts |
| M3 × 20 socket-head bolt | 12 | Four camber needle trunnions and eight frame-corner bolts |
| M3 nut | 84 | One per M3 bolt |
| M3 washer | 76 | One per M3 bolt except the eight lateral preload screws |
| Existing wheel nut | 4 | Retain the robot's installed axle nuts |

All other parts are printed. Quantities refer to the complete four-corner kit.

| STL / part selector | Quantity | Notes |
|---|---:|---|
| `base.stl` / `base` | 4 | Identical floating steering scales |
| `guide.stl` / `guide` | 4 | Removable transverse tongues with locating feet |
| `yoke_rotor_FL`, `yoke_rotor_FR`, `yoke_rotor_RL`, `yoke_rotor_RR` / `yoke_rotor` | 1 each | Loaded-height-specific yaw housings and steering pointers |
| `yoke_bridge.stl` / `yoke_bridge` | 4 | Crossbars with locating shelves and stops |
| `yoke_cheek.stl` / `yoke_cheek` | 4 | Plain camber bearing supports |
| `yoke_scale.stl` / `yoke_scale` | 4 | Camber bearing supports with graduated scales |
| `hub_front.stl` / `hub`, corner 0 | 2 | 25 mm boss |
| `hub_rear.stl` / `hub`, corner 2 | 2 | 16 mm boss |
| `pointer.stl` / `pointer` | 4 | Camber needles |
| `carriage.stl` / `carriage` | 4 | Unloaded crossed-slide guides |
| `rail.stl` / `rail` | 4 | 218 mm segments, two per side |
| `rail_splice.stl` / `rail_splice` | 4 | Two straps per side-rail joint |
| `crossbar.stl` / `crossbar` | 6 | Three segments at each end |
| `cross_splice.stl` / `cross_splice` | 4 | Two straps at each end |
| `spacer_0.5mm.stl` / `spacer`, h=0.5 | 8 | Two per yaw stack |
| `spacer_1mm.stl` / `spacer`, h=1 | 8 | One inside each camber bearing |
| `spacer_2mm.stl` / `spacer`, h=2 | 8 | Four between yaw inner races, four outside short camber bearings |
| `spacer_4mm.stl` / `spacer`, h=4 | 4 | Needle-side camber bearing inner race |
| `zero_square.stl` / `zero_square` | 1 | Camber needle zero-setting tool |

The kit contains **83 printed pieces**, represented by 22 STL files.
The footprint is approximately 576 × 436 mm at the default frame dimensions.
Every individual part fits a 220 × 220 mm bed. No adhesive, metal measuring plate,
dial indicator, extra bearing type, specialized level or calibration instrument
is part of the kit.

## Export and print

The complete public presets are in
[`parameters.scad`](../scad/setup_station/mechanical/parameters.scad).
Use a complete preset and `plist_merge`/`plist_patch` to customize it. Clearances,
hex dimensions, bearings, scale divisions, fonts and frame settings are explicit.
Bearing-stack geometry uses 8 × 3 × 3 mm flanged bearings with a 9.16 × 0.56 mm
flange included in the total width. `bearing_flange_od` and `bearing_flange_w`
specify that flange. `bearing_clearance` adds 0.08 mm to both seat diameters,
giving 8.08 mm body bores and 9.24 mm flange recesses. Recess depth is 0.56 mm.

From the repository root:

```sh
# Replace these example heights with measurements from the loaded vehicle.
python3 tools/export_mechanical_station.py --heights 32.0 32.0 31.8 31.8
```

This exports one STL per unique part/corner, `BOM.json`, an illustrated `GUIDE.md`, and a ZIP under
`build/setup-station-mechanical/`. The manifest specifies how many copies to print.
Omitting `--heights` exports the nominal CAD kit. A yaw rotor at a measured height can be
exported independently:

```sh
openscad --backend=Manifold --enable=textmetrics --enable=roof \
  -D 'part="yoke_rotor"' -D 'corner=0' -D 'pivot_h=32.0' \
  -o "$PWD/build/setup-station-mechanical/yoke_rotor_FL.stl" \
  scad/setup_station/mechanical/printable.scad
```

Use **PLA for the complete station at room temperature**. Its stiffness and
printability suit the scales, guide datums and bearing supports. PETG is an
option for a part that repeatedly chips during handling, provided its fitted
joint passes the same free-play check. PC and ABS are not required by this
geometry. TPU 95A is unsuitable for the bearing seats, reference joints, feet
or guides: these features must retain their position under load. Bambu's
[filament comparison](https://cdn1.bambulab.com/filament/filament-guide/250123/filament-guide-en.pdf)
distinguishes stiffness from impact resistance; a tougher filament need not
produce a stiffer measuring fixture. Actual filament formulations vary.

For an X1C with a **0.4 mm nozzle**, start with 0.12 mm layers, four perimeters,
30% infill and six top/bottom layers. Use your filament's calibrated flow and
normal material profile. Print the thin inner-race spacers solid at 0.1 mm
layers. Keep table-contact and locating faces free of brim and first-layer
flare. Print one stand's components first to check the hex, bearing seats,
nut pockets and clamped joints before making all four. Bearings should seat
without splitting or visibly spreading the housing. Adjust `bearing_clearance`,
`hex_clearance` or `nut_clearance` and re-export the affected part as needed.

The STL entry point supplies these orientations:

| Part | Face on the bed | Supports |
|---|---|---|
| `base` | Flat table-contact underside | Off |
| `guide` | Continuous side of foot, upright and tongue | Off |
| `yoke_rotor_*` | Flat underside of bearing housing, pedestal and pointer | Off |
| `yoke_bridge` | Flat underside | Off |
| `yoke_cheek` | Outer bearing-post face | Off |
| `yoke_scale` | Graduated scale and post outer face | Off |
| `hub_*` | Outboard carrier face | Inspect trunnion-pocket bridges |
| `carriage` | Longitudinal end | Support the transverse tunnel |
| `pointer`, frame members, spacers | Flat face | Off |
| `zero_square` | Broad side | Off |

The base, guide and four yoke parts have no suspended tongue or bridge body.
Their small screw holes and local seat shoulders still contain short bridges;
inspect those in the slicer. The camber scale engravings face the bed, so use
an existing smooth plate if available and check first-layer compensation.
A textured plate can reduce small lettering contrast. The 0.28 mm engraved
ticks need to remain open in the sliced toolpaths. Keep the supplied orientation
when importing; disable automatic orientation. Multicolor is optional: the
STLs contain recessed markings, and preview colors are display aids. An
existing marker can provide contrast without changing the joint geometry.

### Bambu Studio project

After exporting the STL kit, create an editable, sliced project with the
installed Bambu Studio:

```sh
python3 tools/export_mechanical_station_bambu.py --bed 'Textured PEI Plate'
```

The default paths target Bambu Studio on macOS. Use `--bambu` and `--profiles`
to specify its executable and bundled `profiles/BBL` directory on another
installation. `--kit` selects a kit directory containing its `BOM.json` and
STLs. The exporter checks the saved project quantities against that manifest.

Open `build/setup-station-mechanical/bambu/rc-setup-station-X1C-PLA.3mf`
as a **project**, retaining its printer, filament and process settings.
It contains editable meshes, eight named plates and sliced previews for
**Bambu Lab X1 Carbon, 0.4 mm nozzle, Generic PLA**. The process uses 0.12 mm
layers with a 0.10 mm first layer, four walls, 30% infill and six top/bottom
layers. Choose the installed
plate type and your calibrated PLA profile before printing; re-slice after
changing either. The exporter's other bed options are `High Temp Plate`
(Smooth PEI / High Temperature Plate) and `Cool Plate`.

| Plate | Contents | Process exceptions |
|---|---|---|
| 1–4 | One stand each: FL, FR, RL, RR; seven pieces per stand | Supports off |
| 5 | Four rails and eight joining straps | Supports off |
| 6 | Six crossbar segments, four hub carriers and the reference square | Supports off |
| 7 | Four carriages | Normal snug supports and a 3 mm outer brim |
| 8 | 28 inner-race spacers | 0.10 mm first and subsequent layers, 100% infill, supports off |

The mesh orientations are preserved; arrangement may rotate parts within the
bed plane. Plate 7 supports the carriages' transverse tunnels. Remove support
material through the open tunnels and check both slide directions before
assembly. The project uses one filament color; markings remain part of their
respective meshes.

Plate names identify measured hub heights when supplied in the source kit.
`NOMINAL height - verify` means the four yaw rotors use CAD heights: measure the
loaded vehicle and export the matching kit before printing those rotors.
`PROJECT.json` records part counts, support presence, layer heights and source
mesh checksums; `plate-01.png` through `plate-08.png` show the saved layouts.

## Assemble the frame and slides

1. Join two 218 mm rails end-to-end on each side. Put a splice strap on each
   side of the joint, above the end flanges. Use four M3 × 8 bolts per rail pair.
   Heads sit in the underside recesses; washers and nuts sit above the straps.
   Align the straight spine edges across the joint before tightening.
2. Make each crossbar from three segments. Put a cross splice above each joint,
   using four M3 × 14 bolts per joint. Keep the long edges straight. The engraved
   midpoint on the **middle segment** is the chassis-center reference; the
   midpoint marks on the outer segments are useful assembly datums.
3. Slide two carriages onto each rail from its ends. Each carriage's long open
   channel straddles the rail and its transverse tunnel faces the vehicle.
4. Attach the two crossbars on the raised end seats of the rails, using two M3 × 20
   bolts at each corner. Match the holes through the rail's end centerline.
   Lay the printed square on its side to check the rail/crossbar corner angles.
   Compare the diagonals using a fixed length of existing string if available.
   Tighten with straight sides, square corners and equal rail spacing at both ends.
   The crossbars are direction references and carry no vehicle weight. Their
   8 mm sections and raised seats provide clearance above the floating scales
   and yaw pointers; verify a visible gap beneath each crossbar after assembly.
5. Slide every carriage through its working region. The front and rear carriages
   stay on their own rail segments, at least 30 mm clear of the end flanges and
   center splice hardware. They do not cross the rail joints during measurement.

The guide clearance is 0.12 mm total at the tongue and rail spine. A free fit is
more useful than a forced tight fit. If a carriage sticks, remove burrs or change
`slide_clearance` and reprint it. A loose fit that allows visible scale yaw also
fails acceptance. Verify both conditions with the complete loaded station.

## Assemble each stand

Keep the four yaw rotors identified by corner. Bases, guides, bridges, cheeks
and carriages are interchangeable within the same parameter set.
The following stack positions refer to the stand's print/CAD coordinate system:
X outboard, Y along the camber pivot, Z up, yaw spindle at X=Y=0. The
camber/hub pivot is at X=−12 mm. The base translates to accommodate both this
offset and the suspension hub motion.

Assemble the locating joints on a flat table:

1. Drop an M3 nut into the top-access pocket beside the base's guide recess.
   Insert one M3 × 4 screw from the inboard side, leaving its tip retracted.
   Place the guide foot in the recess, against its short end stop. Insert two
   M3 × 12 screws from below the base, with washers and nuts above the foot.
   Leave them loose. Gently advance the lateral screw to seat the foot against
   the recess's long outboard wall, then tighten the two vertical clamps.
   The wall determines the scale-to-guide direction; the screw must not dent
   the foot. Check that the base remains flat on the table.
2. Press the two yaw bearings into the rotor. The lower bearing enters from
   below, **flange down**; the upper enters from above, **flange up**. Drop two
   M3 nuts into the rotor pedestal's upper hex pockets. Fit the bridge over its
   rectangular locating key and insert two M3 × 8 screws with washers from
   above. Leave them loose. Drop an M3 nut into the bridge's central side-screw
   pocket, and insert an M3 × 10 screw from the outboard edge. Gently seat the
   key against the opposite long wall, press the bridge flat onto the pedestal,
   and tighten the two vertical clamps.
3. Drop four M3 nuts into the bridge's end-pad pockets. Seat each cheek against
   its pad face, down onto its shelf and against the small inboard X stop.
   Fit two M3 × 10 screws with washers through the plain cheek and two M3 × 12
   screws with washers through the scale cheek. Tighten alternately while
   holding both cheeks on their datums. The bearing axes must remain coaxial.
4. Insert each camber bearing from between the cheeks, **flange inward toward
   the hub carrier**. Seat each flange fully in its shallow recess, flush with
   the opening. Press only on the outer race. Each complete bearing occupies
   3 mm, including its 0.56 mm flange; the body beyond the flange is 2.44 mm.
5. Check every joint for rocking under light alternating hand pressure. The
   guide and rotor key use 0.15 mm assembly relief on their non-datum sides;
   their preload screws take up that relief. The cheeks use flat contact faces,
   shelves and end stops. Bolt-hole clearance does not set joint alignment.
   Recheck the screws and zero after the first settling cycles. Tighten only
   enough to close the joint, without crushing or bowing the printed part.

**Yaw stack, bottom to top:** M3 × 14 head in the base recess → remaining base
floor → 0.5 mm printed spacer → lower bearing → 2 mm printed spacer → upper
bearing → 0.5 mm printed spacer → M3 washer → nut. The bearings sit in the yoke's
opposed seats. Only the small printed spacers touch their inner races. Tighten
the inner stack until the yoke has no axial rattle and still turns freely. The
outer races rotate with the yoke; a broad washer must not bridge onto them.

Press an M3 nut into each carrier trunnion's hex pocket from the inside. The
pockets prevent the nuts turning, so both camber screws can be inserted and
tightened from the accessible outside faces.

**Camber, short side, outside to inside:** M3 × 14 head → M3 washer → 2 mm
spacer through the yoke post shoulder → bearing → 1 mm spacer → carrier lug
with its captive M3 nut. The outer spacer keeps the washer off the stationary
post; only bearing inner races are clamped.

**Camber, needle side, outside to inside:** M3 × 20 head → M3 washer → camber
needle → 4 mm spacer through the fixed scale center → bearing → 1 mm spacer →
carrier lug with its captive M3 nut. Leave this screw just loose enough to set
the needle's zero. The screw, inner race, spacer and needle turn with the hub
carrier; the bearing outer race and graduated scale remain in the yoke. The
4 mm spacer keeps the needle clear of the stationary scale.

Set the yaw pointer to zero. Rest the printed square's foot on the flat
protractor top, beside the steering pointer. Its foot lies 45–75 mm outboard
of the carrier's flat outboard face. The tall relief spans the rotor and bridge;
its raised contact face reaches the carrier. Keep its foot clear of the pointer
and mounting pad. Gently bring the carrier face into parallel contact, set the
camber needle to 0°, and tighten the outside screw; the captive nut resists
rotation. Check free camber movement and return to this reference. Mark the
needle/screw relationship with an existing marker if available; any slip requires
re-zeroing. Check the square against a rigid square corner already available,
or print a second square and compare the two facing contact planes on a flat
surface to expose doubled squareness error.

Clock and install the carriers on the hubs with the existing axle nuts. Their
hex seating faces must make full contact; the nut must have full thread
engagement. Tighten consistently and check that the axle still turns normally.
Use the narrow bosses on the rear hubs. Support the vehicle while changing
fixtures, then lower it onto all four stands. Feed each base tongue through its
carriage tunnel. No chassis support remains under the vehicle during readings.

## Establish the chassis centerline and qualify the station

Use two longitudinally separated pairs of matching chassis mounting holes,
one near the front and one near the rear. Determine the midpoint of each pair;
the line through those midpoints is the chassis centerline. Position the frame
so its front and rear **middle-crossbar marks** lie on that line. Check equal
left/right rail distances to the matching chassis features with the caliper.
Use the chassis geometry, not the bumper outline or wheel headings, to establish
this direction. A measurement session is valid only while this registration is
maintained; check it at **every command and before recording a reading**, as well as after
steering sweeps. If the chassis yaws or shifts relative to the frame, realign the
frame to both chassis datums and settle the car before recording that sample.

For a 258 mm datum separation, 1 mm of registration error is about 0.22°. Keep
front/rear centerline disagreement comfortably below 1 mm. Align the frame on
the table without clamping the hubs or loading the carriages. Verify each base
rests flat and the tongue has vertical clearance. The verified spindle-to-rail separation range is 130–165 mm. Default neutral
separations are about 140 mm front and 148 mm rear, providing about 10 mm front
outward travel and 25 mm inward travel. Check actual engagement and clearance
throughout the vehicle's safe steering range. Stop before the tongue
runs out of the sleeve or its root contacts the carriage. The CAD tests cover
−20 to +15 mm changes in rail-to-stand separation.

With the servo holding neutral, gently settle the suspension, release it, and
read all four wheels. Repeat five times. Then move each base slightly along both
slide directions and settle it again without applying steering torque. The
readings must return within the observed one-division repeatability target.
Check the loaded chassis heights, frame registration, axle-nut seating, pointer
clamps and bearing preload. If readings depend on pushing a carriage against
one side, the guide fit is dominating the measurement.

For a mounting repeatability check, remove and refit one carrier at the same
neutral command three times. A shift larger than your repeatability target
requires fixing the hex fit, seating face, nut clamp or printed carrier before
collecting a servo map. Recheck camber zero with the printed square off the car.

## Practical measurements

Read square-on to the scale face, at the needle tip, without pressing on the
stand. Record to the nearest 0.5° unless repeated readings demonstrate useful
interpolation. Horizontal angles always retain the same positive-left convention
on both sides. Camber is positive outward on either side.

### Individual toe and camber, all four wheels

Power the steering at its normal operating voltage and command neutral. Set the traction drive to coast and disable
traction commands; the axle must be free to clock the carrier. Settle the loaded car and read FL, FR, RL and RR horizontal
angles and all four camber needles. These horizontal readings are the individual
wheel headings relative to the chassis, including neutral steering offset.

For an axle, signed toe-in is `−left_heading` on the left and `+right_heading` on
the right. Total toe-in is `right_heading − left_heading`. The mean rear heading
is the approximate rear thrust angle. Correct a rear thrust offset before
assuming a front-steered bicycle model. Keep raw individual angles in the log,
even when reporting total toe.

### Steering range, symmetry and Ackermann

Starting at neutral, advance the servo command in small steps to each usable
endpoint. At every step record **both** front angles, the command, and its
approach direction. The printed ±75° range is an instrument limit, not permission
to drive the robot into a mechanical stop. Watch the tie rods, servo, knuckles,
base tongues and carriages throughout the sweep.

Compare equal and opposite turns using the left/right swapped wheel angles:
`δL(left command) + δR(right command)` and
`δR(left command) + δL(right command)`. Both approach zero for symmetric absolute
steering. Record neutral offsets separately; subtracting them can help compare
linkage travel, but those subtracted values are not absolute odometry angles.

For a turn, the inside wheel should normally have the larger magnitude. Away
from straight ahead, ideal Ackermann gives
`cot(|δouter|) − cot(|δinner|) = front_track / wheelbase` when both front wheel
centers share an axle line. Use rolling wheel-center track, not hex-face spacing.
Near zero, use the curvature calculation below; cotangents become unstable and
toe can put the wheels on opposite sides of zero. An Ackermann discrepancy is a
measured property of the mechanism, not automatically a scale error.

### Backlash, hysteresis and return to center

At a fixed powered servo command, apply a small, alternating hand force at the
same point on one carrier. Stop increasing force when the elastic resistance
rises; do not use enough force to wind up the tires' equivalent load path or the
servo saver. Record the two released/just-taken-up angle limits for each wheel.
This gives a practical system free-play interval, including servo gears, saver,
linkage and fixture. Repeat off the car to bound the fixture's own play. The
force is not calibrated, so do not label this a torque-stiffness measurement.

For hysteresis, measure the same command once while increasing the command and
once while decreasing it. Start far enough away to take up the linkage in the
chosen direction. Record the difference independently for FL and FR. Use the
same settling delay and payload throughout.

For return to center, perform at least five neutral → left → neutral and five
neutral → right → neutral cycles. Read both wheels after each return with the
same delay. Report each wheel's full range and the difference between returns
from the two sides. A consistent neutral offset can be trimmed; a direction-
dependent offset calls for a mechanical or control-system fix before calibration.

### Servo map and bicycle-model steering for odometry

Use at least nine command levels across the safe operating range, including
neutral. Take every level on an increasing-command sweep and a decreasing-command
sweep, then repeat both sweeps: **36 paired front-wheel readings** for a nine-level
map. Add the ten neutral return readings described above. Add closer-spaced
levels around neutral if that is where the heading problem appears. A new level
can be appended without repeating the complete map if the hardware, payload,
voltage and centerline registration are unchanged.

Measure wheelbase `L` from the rear-axle midpoint to the front-axle midpoint, and
front wheel-center track `T`. Wheel-center locations include the rim offset from
the hex face. The rear-axle midpoint is the odometry origin; +X is right and +Y
is forward. For a front wheel at `(x,y)` with measured heading `δ`:

```text
κwheel = tan(δ) / (y − x tan(δ))
κfit   = (κleft + κright) / 2
δbike  = atan(L κfit)
```

Use radians in software trig functions. For nominal axle-line coordinates,
`left=(-T/2,L)` and `right=(+T/2,L)`. If measured steering-induced translation is
large enough to matter, supply each sample's actual `front_xy_mm`. The mechanical
angle reading itself remains valid as the hubs translate. A single common
curvature exists only when the two wheels agree; report their discrepancy along
with the equal-weight fit. Tire scrub, compliance and rear thrust still limit a
bicycle model. At vehicle speed `v`, yaw rate is `v × κfit`; reverse changes the
sign of `v`, not the meaning of the measured steering angle.

Create a data file:

```sh
python3 tools/mechanical_setup_calibration.py --template \
  --output build/setup-station-mechanical/measurements.json
```

Fill in measured geometry, the actual neutral command, rear headings and samples.
This illustrates the schema with one **synthetic** reading:

```json
{
  "wheelbase_mm": 258,
  "front_track_mm": 184,
  "neutral_command": 1500,
  "rear_heading_deg": [0, 0],
  "reading_tolerance_deg": 0.5,
  "samples": [
    {"command": 1600, "approach": "increasing",
     "left_deg": 15, "right_deg": 12.5}
  ]
}
```

Command units can be servo microseconds, controller counts or another consistent
unit. Increasing/decreasing refers to command value, independent of turn sign.
Optional `front_xy_mm` is `[[left_x,left_y],[right_x,right_y]]` per sample.

```sh
python3 tools/mechanical_setup_calibration.py \
  build/setup-station-mechanical/measurements.json \
  --output build/setup-station-mechanical/calibration.json
```

The report contains every raw wheel angle, both individual curvatures, fitted
bicycle angles, equivalent-angle Ackermann disagreement, per-command branch
means/ranges, branch hysteresis and neutral repeatability. Keep the two command
branches separate when they differ. Piecewise interpolation within a measured,
monotonic branch is appropriate; do not extrapolate past measured endpoints or
average away backlash. Validate the resulting map on repeated low-speed forward
and reverse runs before using it as odometry calibration.

## Start with the forward/reverse heading deviation

First establish rear thrust, then log both front headings at the same neutral
servo command after approaching from each steering direction. A repeatable
neutral difference points toward backlash, a servo saver, binding or a control
trim; inspect the two wheels separately. Compare gentle fore/aft carrier loading
to see whether suspension or tie-rod play changes toe. Keep the frame registered
and distinguish fixture movement from wheel movement.

With traction output disabled, check whether selecting forward versus reverse
changes the steering command or measured neutral headings. Do not run the drive
motor with hub carriers installed. If the geometry and command remain stable,
continue with the drivetrain, unequal rolling distances, controller sign/trim,
and heading estimation on the floor. An 8° change in vehicle heading does not
identify an 8° toe error; traveled distance, steering history and wheel slip also
matter. Use repeated forward/reverse ground runs to validate any adjustment.

## CAD preview and optional advanced measurements

In `scad/rc_robot_assembly.scad`:

```scad
show_setup_station = true;
setup_station_design = "mechanical";
show_setup_targets = true;          // Hub carriers, yokes and needles.
show_setup_platforms = true;        // Floating graduated bases.
show_setup_reference_frame = true;  // Frame and slide carriages.
show_setup_hardware = true;
steering_servo_angle = 12;
```

`steering_servo_angle` is the existing CAD bellcrank input, not a measured servo
command conversion. The suspension solver sets independent front arm angles to
keep hub height constant. Neutral can display nonzero wheel headings because
neutral toe comes from the actual configured linkage. The robot's chassis length
and mounting geometry are retained. The rear axle CAD currently specifies zero
camber; the physical stands can measure nonzero rear camber.

The optional `setup_station_design="advanced"` selects the
[probe-based setup station](setup-station.md), including its bump-steer and
camber-gain procedure. For suspension-travel work, unload/disconnect the springs
as that guide specifies and control hub height; a fixed-height mechanical stand
represents one loaded ride-height condition.

The repository's suspension model reports its own shock/dogbone fit constraints.
A CAD preview is a packaging and interference check. Check the actual HSP parts,
loaded heights, guide travel and repeatability during assembly; physical fit and
measurement repeatability require the printed station and robot.

To reproduce the complete views with OpenSCAD nightly:

```sh
openscad --preview --backend=Manifold --enable=textmetrics --enable=roof \
  --projection=ortho --colorscheme=Tomorrow --imgsize=1800,1400 \
  --camera=700,-1088,1115,0,-108,65 -D 'steering=12' \
  -o "$PWD/build/setup-station-mechanical/steering.png" \
  scad/setup_station/mechanical/preview.scad
```

Use `steering=0` for the neutral view. `view="corner"`, `heading=20` and
`camber=-3` select an isolated stand for checking scale readability and assembly.
Use `view="split"` to inspect the locating joints and separate components.
