"""Export both encoder mount parts and check modeled hardware clearances.

Run: python3 tests/check_gearmotor_encoder_mesh.py
Requires OpenSCAD; uses only the Python standard library.
"""

import struct
import subprocess
import tempfile
from pathlib import Path

from scad_test_support import OPENSCAD

ROOT = Path(__file__).resolve().parents[1]


def connected_components(path):
    data = path.read_bytes()
    count = struct.unpack_from("<I", data, 80)[0]
    assert len(data) == 84 + 50 * count
    parent = {}

    def find(v):
        parent.setdefault(v, v)
        if parent[v] != v:
            parent[v] = find(parent[v])
        return parent[v]

    for row in struct.iter_unpack("<12fH", data[84:]):
        vertices = [
            tuple(round(v, 5) for v in row[start : start + 3]) for start in (3, 6, 9)
        ]
        a, b, c = map(find, vertices)
        parent[b] = a
        parent[c] = a
    return len({find(v) for v in parent})


def mesh_volume(path):
    volume = 0.0
    for t in struct.iter_unpack("<12fH", path.read_bytes()[84:]):
        a, b, c = t[3:6], t[6:9], t[9:12]
        volume += (
            sum(
                a[i]
                * (b[(i + 1) % 3] * c[(i + 2) % 3] - b[(i + 2) % 3] * c[(i + 1) % 3])
                for i in range(3)
            )
            / 6
        )
    return abs(volume)


def main() -> None:
    common = f"""
use <{ROOT}/scad/motor_brackets/rc/gearbox_bracket.scad>
use <{ROOT}/scad/motor_brackets/rc/gearmotor_encoder_bracket.scad>
use <{ROOT}/scad/placeholders/motors/rc/gearmotor.scad>
use <{ROOT}/scad/motor_brackets/rc/util.scad>
use <{ROOT}/scad/lib/plist.scad>
use <{ROOT}/scad/motor_brackets/rc/driveshaft_magnet_sleeve.scad>
use <{ROOT}/scad/motor_brackets/rc/gearbox_boss.scad>
p=gearmotor_bracket_compute_params(use_boss_pockets=true);
p_flat = gearmotor_bracket_compute_params(use_boss_pockets=false);
e=plist_get("encoder_mount",p);
assert(plist_get("pcb_back",e)[0] == motor_encoder_x_offset);
e_zero=gearmotor_encoder_params(plist_get("motor",p),
  plist_get("bracket_thickness",p),
  chassis_holes=plist_get("chassis_holes",e), x_offset=0);
p_zero=plist_put("encoder_mount",e_zero,p);
module base(params=p) {{
  gearmotor_bracket(params=params, anchor=[0,0,1], show_gearbox=false, show_motor=false,
    show_bearing=false, show_drive_shaft=false, show_mount_bolts=false, show_nuts=false,
    show_shaft_seeve=false, show_extra_drive_shaft=false,
    show_encoder_bracket=false, show_encoder=false, show_encoder_magnet=false,
    show_encoder_sleeve=false, show_gearbox_bosses=false);
}}
module mount(params=e) {{ gearmotor_encoder_bracket(params); }}
module symmetric_difference() {{
  difference() {{ children(0); children(1); }}
  difference() {{ children(1); children(0); }}
}}
module sleeve(magnet=false, body=true) {{
  translate(plist_get("sleeve_origin",e)) {{
    rotate(plist_get("sleeve_rotation",e)) {{
      driveshaft_magnet_sleeve(params=plist_get("sleeve",e),
        show_sleeve=body, show_magnet=magnet);
    }}
  }}
}}
module bosses() {{ gearbox_bosses(params=p); }}
module boss_seat_probe() {{
  xy = plist_get("gearbox_hole_positions", p)[0];
  depth = plist_get("boss_pocket_depth", p);
  translate(concat(xy, [plist_get("bracket_thickness", p) - depth / 2])) {{
    difference() {{
      cylinder(d=4.4, h=depth / 4, $fn=48);
      translate([0, 0, -0.1]) {{
        cylinder(d=4, h=depth / 4 + 0.2, $fn=48);
      }}
    }}
  }}
}}
module hole_probe() {{
  tip=plist_get("shaft_tip",e);
  shaft=plist_get("drive_shaft",plist_get("motor",p));
  translate(tip-[0,plist_get("hole_edge_dist",shaft)+plist_get("hole_d",shaft)/2,0]) {{
    cylinder(d=plist_get("hole_d",shaft)-0.02, h=12, center=true, $fn=48);
  }}
}}
module hardware() {{
  gearmotor(plist_get("motor",p), parent_thickness=plist_get("bracket_thickness",p));
}}
module electronics() {{
  gearmotor_encoder_bracket(e, show_bracket=false, show_encoder=true,
                            show_mount_bolts=false);
}}
module fasteners() {{
  gearmotor_encoder_bracket(e, show_bracket=false, show_encoder=true,
                            show_mount_bolts=true);
}}
"""
    cases = [
        ("base", "base();", False),
        ("mount", "mount();", False),
        ("sleeve", "sleeve();", False),
        ("front-boss", 'gearbox_boss("front",params=p,anchor=[0,0,1]);', False),
        ("rear-boss", 'gearbox_boss("rear",params=p,anchor=[0,0,1]);', False),
        ("flat-base", "base(p_flat);", False),
        ("flat-front-boss", 'gearbox_boss("front",params=p_flat,anchor=[0,0,1]);', False),
        ("flat-rear-boss", 'gearbox_boss("rear",params=p_flat,anchor=[0,0,1]);', False),
        ("flat-boss-slots", "gearbox_bosses(params=p_flat,slot_mode=true);", True),
        ("flat-boss-base", "intersection() { gearbox_bosses(params=p_flat); base(p_flat); }", True),
        ("flat-boss-hardware", "intersection() { gearbox_bosses(params=p_flat); hardware(); }", True),
        ("flat-boss-seat", "intersection() { base(p_flat); boss_seat_probe(); }", False),
        ("pocket-boss-seat", "intersection() { base(); boss_seat_probe(); }", True),
        ("sleeve-shaft", "intersection() { sleeve(); hardware(); }", True),
        ("sleeve-magnet", "intersection() { sleeve(); sleeve(true,false); }", True),
        ("sleeve-electronics", "intersection() { sleeve(); fasteners(); }", True),
        ("sleeve-mount", "intersection() { sleeve(); mount(); }", True),
        ("sleeve-base", "intersection() { sleeve(); base(); }", True),
        ("sleeve-hole", "intersection() { sleeve(); hole_probe(); }", True),
        ("shaft-hole", "intersection() { hardware(); hole_probe(); }", True),
        ("boss-base", "intersection() { bosses(); base(); }", True),
        ("boss-hardware", "intersection() { bosses(); hardware(); }", True),
        ("separate-parts", "intersection() { base(); mount(); }", True),
        ("motor-mount", "intersection() { hardware(); mount(); }", True),
        ("motor-pcb", "intersection() { hardware(); electronics(); }", True),
        ("motor-fasteners", "intersection() { hardware(); fasteners(); }", True),
        ("pcb-mount", "intersection() { electronics(); mount(); }", True),
        ("base-fasteners", "intersection() { base(); fasteners(); }", True),
        ("mount-fasteners", "intersection() { mount(); fasteners(); }", True),
    ]
    offset_cases = [
        ("offset-mount", "mount();", False),
        ("offset-base-interface", "symmetric_difference() { base(); base(p_zero); }", True),
        (
            "offset-slots",
            "symmetric_difference() {"
            " gearmotor_encoder_bracket(e, slot_mode=true, anchor=[0,0,1]);"
            " gearmotor_encoder_bracket(e_zero, slot_mode=true, anchor=[0,0,1]); }",
            True,
        ),
        (
            "offset-foot",
            "intersection() { symmetric_difference() { mount(); mount(e_zero); }"
            ' translate([-100,-100,plist_get("base_h",e)])'
            ' { cube([200,200,plist_get("bottom_thickness",e)]); } }',
            True,
        ),
        ("offset-pcb-mount", "intersection() { electronics(); mount(); }", True),
        ("offset-fasteners", "intersection() { fasteners(); mount(); }", True),
    ]
    runs = [(label, call, empty, 0.0) for label, call, empty in cases]
    runs.extend(
        (f"{label}-{offset:+g}", call, empty, offset)
        for offset in (-0.5, 0.5)
        for label, call, empty in offset_cases
    )
    with tempfile.TemporaryDirectory(prefix="gearmotor-encoder-") as folder:
        source = Path(folder) / "fixture.scad"
        for label, call, empty, offset in runs:
            source.write_text(common + call + "\n")
            mesh = Path(folder) / f"{label}.stl"
            result = subprocess.run(
                [
                    OPENSCAD,
                    "--backend=Manifold",
                    "--enable=textmetrics",
                    "--hardwarnings",
                    "-D",
                    f"motor_encoder_x_offset={offset}",
                    "--export-format",
                    "binstl",
                    "-o",
                    str(mesh),
                    str(source),
                ],
                text=True,
                capture_output=True,
            )
            log = result.stdout + result.stderr
            assert "WARNING:" not in log and "ERROR:" not in log, log
            if empty:
                # Manifold can export zero-volume contact faces at the foot/base
                # seating plane; these are contact, not material interference.
                if "Current top level object is empty" not in log:
                    assert result.returncode == 0 and mesh_volume(mesh) < 0.000001, (
                        label,
                        mesh_volume(mesh),
                        log,
                    )
            else:
                assert result.returncode == 0, log
                assert connected_components(mesh) == 1, (label, "disconnected print")
            print(
                f"PASS {label}: {'no interference' if empty else 'one connected printable solid'}",
                flush=True,
            )


if __name__ == "__main__":
    main()
