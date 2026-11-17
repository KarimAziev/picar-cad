"""Check rear supply routing, terminal passages and the reversed case rails.

Author: Karim Aziiev <karim.aziiev@gmail.com>
License: GPL-3.0-or-later
"""
from pathlib import Path
import subprocess
import tempfile

from scad_test_support import OPENSCAD
from check_gearmotor_encoder_mesh import mesh_volume

ROOT = Path(__file__).resolve().parents[1]
COMMON = f'''
include <{ROOT}/scad/suspension/rear_chassis/computed_params.scad>
use <{ROOT}/scad/suspension/rear_chassis/rear_power_wiring.scad>
use <{ROOT}/scad/suspension/rear_chassis/rear_equipment.scad>
use <{ROOT}/scad/suspension/rear_chassis/rear_chassis_frame.scad>
use <{ROOT}/scad/suspension/rear_chassis/rear_chassis_slots.scad>
use <{ROOT}/scad/lipo_pack_case/lid_wiring.scad>
use <{ROOT}/scad/lipo_pack_case/multi_lipo_pack_case.scad>
use <{ROOT}/scad/lipo_pack_case/multi_lipo_pack_lid.scad>
use <{ROOT}/scad/placeholders/crimp_terminals/ring_terminal.scad>
use <{ROOT}/scad/placeholders/step-down-voltage-d24vxf5.scad>
use <{ROOT}/scad/lib/wire.scad>
l=rear_chassis_layout(equipment=[["kind", "step_down",
  "component", step_down_voltage_plist, "rotation", -90,
  "zone", "auto", "position", undef, "count", 1]]);
payload=plist_get("power_case",l); pl=plist_get("plist",payload);
config=plist_merge(rear_power_wiring,["enabled",true,"fuse_outlet",false]);
p=rear_power_wiring_props(l,config);
assert(plist_get("enabled",p));
assert(len(plist_get("holes",p)) == 4);
assert(len(plist_get("holes",plist_get("fuse_passages",p))) == 1);
// The optional harness crosses the solid frame/suspension connection.
module harness_deck() {{
 difference() {{
  rear_chassis_frame(layout=l, front_joint=false, suspension_joint=false,
                     show_rear_suspension_mount=true);
  rear_chassis_slots(layout=l);
  rear_power_harness(l,slot_mode=true,config=config);
 }}
}}
paths=concat(plist_get("feeds",p),[plist_get("converter_path",p)]);
module case_body() {{
 translate(plist_get("pos",payload)) {{
  multi_lipo_pack_case(pl,anchor=[0,0,1],target_h=plist_get("target_h",payload),
                      show_standoffs=false,show_packs=false,show_rail_bolts=false);
 }}
}}
module lid_body() {{
 translate(plist_get("pos",payload)+[0,0,plist_get("mount_z",payload)]) {{
  multi_lipo_pack_lid_on_case(pl,show_lidar=false,show_equipment=false,
                             show_adapter=false,show_wago_brackets=false);
 }}
}}
module lead(path) {{
 wire_path(path,d=plist_get("d",p),cut_len=undef,mode="none");
}}
module fuse_passages() {{
 difference() {{
  rear_power_harness(l,slot_mode=true,config=config);
  rear_power_harness(l,slot_mode=true,config=plist_merge(config,
      ["fuse_hole_columns",0,"fuse_outlet",false]));
 }}
}}
'''


def main() -> None:
    with tempfile.TemporaryDirectory(prefix="rear-power-wiring-") as folder:
        source = Path(folder) / "fixture.scad"
        mesh = Path(folder) / "fixture.stl"

        def volume(code: str) -> float:
            source.write_text(COMMON + code)
            result = subprocess.run(
                [OPENSCAD, "-D", "split_rear_suspension=false", "--backend=Manifold",
                 "--enable=textmetrics", "--hardwarnings",
                 "--export-format", "binstl", "-o", str(mesh), str(source)],
                capture_output=True, text=True)
            log = result.stdout + result.stderr
            assert "ERROR:" not in log and "WARNING:" not in log, log
            if "Current top level object is empty" in log:
                return 0.0
            assert result.returncode == 0, log
            return mesh_volume(mesh)

        def empty(code: str) -> None:
            actual = volume(code)
            assert actual < 0.00001, actual

        for key in ("show_terminal_vin", "show_terminal_vout"):
            assert volume(f'''difference() {{
 step_down_mount(plist_merge(plist_merge(step_down_voltage_plist,
   ["show_terminal_vin", false, "show_terminal_vout", false]), ["{key}", true]));
 step_down_mount(plist_merge(step_down_voltage_plist,
   ["show_terminal_vin", false, "show_terminal_vout", false]));
}}''') > 1, key
        assert volume('''difference() {
 step_down_voltage_regulator(step_down_voltage_plist,
                             show_terminal_vin=true, show_bolt=false);
 step_down_voltage_regulator(step_down_voltage_plist, show_bolt=false);
}''') > 1
        print("PASS explicit input/output terminal visibility changes rendered hardware", flush=True)

        for code, split, message in (
            ("echo(p);", True, "requires split_rear_suspension=false"),
            ('echo(rear_power_wiring_props(l, plist_merge(config, '
             '["entry_return_axis", "y"])));', False,
             "must fit the existing chassis outline"),
            ('echo(rear_power_wiring_props(l, plist_merge(config, '
             '["fuse_hole_rows", 2])));', False,
             "Fuse wire holes do not fit the existing chassis outline"),
        ):
            source.write_text(COMMON + code)
            result = subprocess.run(
                [OPENSCAD, "--enable=textmetrics", "--hardwarnings", "-D",
                 f"split_rear_suspension={str(split).lower()}",
                 "-o", str(source.with_suffix(".csg")), str(source)],
                capture_output=True, text=True)
            assert message in result.stderr, result.stderr
        print("PASS split-joint and out-of-outline passage configurations reject", flush=True)

        empty('''intersection() {
 harness_deck();
 fuse_passages();
}''')
        print("PASS fuse wire passages cut through the complete chassis", flush=True)
        empty('''difference() {
 intersection() {
  minkowski() {
   rear_power_harness(l,slot_mode=true,config=config);
   cylinder(r=1.99,h=0.001,$fn=64);
  }
  translate([-200,-300,0.01]) {cube([400,600,plist_get("size",l)[2]-0.02]);}
 }
 union() {harness_deck(); rear_power_harness(l,slot_mode=true,config=config);}
}''')
        print("PASS all five passages retain 2 mm lands on the unsplit equipment deck", flush=True)
        empty('''intersection() {
 rear_power_harness(l,config=config);
 union() {harness_deck(); case_body(); lid_body();}
}''')
        print("PASS rear wires and ring clear the chassis, case and closed lid", flush=True)
        empty('''union() {
 for(i=[0:len(paths)-2],j=[i+1:len(paths)-1]) {
  intersection() {lead(paths[i]); lead(paths[j]);}
 }
 intersection() {
  rear_power_harness(l,config=config);
  translate(plist_get("pos",payload)+[0,0,plist_get("mount_z",payload)]) {
   lid_wiring(pl);
  }
 }
}''')
        print("PASS distribution wires stay separate and clear the battery harness", flush=True)
        empty('''intersection() {
 harness_deck();
 for(h=plist_get("holes",p)) {
  translate(h+[0,0,-5]) {ring_terminal(plist_get("ring_terminal",p));}
 }
}''')
        print("PASS complete insulated ring terminals pass through all four chassis holes", flush=True)
        empty('''intersection() {rear_power_harness(l,config=config); rear_equipment(l);}''')
        print("PASS ring terminal rests above the converter PCB and clears its components", flush=True)
        empty('''intersection() {case_body(); lid_body();}''')
        print("PASS reversed case rails fit the unchanged lid frame", flush=True)


if __name__ == "__main__":
    main()
