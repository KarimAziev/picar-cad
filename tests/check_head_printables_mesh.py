"""Validate raised head lettering and the individual printable entry points.

Author: Karim Aziiev <karim.aziiev@gmail.com>
License: GPL-3.0-or-later
"""
from pathlib import Path
import tempfile

from check_head_mount_mesh import ROOT, no_overlap, render


def main() -> None:
    with tempfile.TemporaryDirectory(prefix="head-printables-") as directory:
        folder = Path(directory)
        # The full fit rectangles must avoid openings even with zero padding.
        for params in [{}, {"head_front_width": 46}, {"head_front_height": 40}]:
            no_overlap(folder, """
linear_extrude(height=1) {
  difference() {
    for (tilted=[false, true]) {
      zone = head_side_text_zone(tilted);
      translate(plist_get("center", zone)) {
        rotate(plist_get("angle", zone)) {
          square(plist_get("size", zone), center=true);
        }
      }
    }
    head_side_panel_profile();
  }
}
""", params)
        # Raised lettering must fuse to the outward face without bridging holes.
        for horn in ["false", "true"]:
            labeled = f"head_side_panel_printable(with_horn_mount={horn})"
            plain = f"head_side_panel_printable(with_horn_mount={horn}, show_text=false)"
            no_overlap(folder, f"""
difference() {{
  translate([0, 0, -0.6]) {{
    difference() {{ {labeled}; {plain}; }}
  }}
  {plain};
}}
""")
            relief = render(folder, f"difference() {{ {labeled}; {plain}; }}")
            assert relief is not None and relief.volume > 1
            assert abs(float(relief.bounds[0][2]) - 4.5) < 0.00001
            assert abs(float(relief.bounds[1][2]) - 5.1) < 0.00001
        for left in ["false", "true"]:
            no_overlap(folder, f"""
intersection() {{
  head_side_panel_assembled(is_left={left});
  translate([-head_front_width / 2 + 0.01, -100, -100]) {{
    cube([head_front_width - 0.02, 200, 200]);
  }}
}}
""")
        print("PASS: lettering is supported by both outward faces in print and assembly",
              flush=True)
        custom_labels = """
main = plist_merge(head_side_text_default_spec,
                   ["text", "Rover 01", "size", 2, "spacing", 1.2,
                    "font", "Liberation Sans:style=Italic", "color", "red"]);
tilted = plist_merge(head_side_tilted_text_default_spec,
                     ["text", "Built to discover the world", "spacing", 1.3]);
labels = ["main", main, "tilted", tilted];
head_side_panel_printable(with_horn_mount=false, texts=labels);
"""
        mesh = render(folder, custom_labels)
        assert mesh is not None and mesh.is_watertight and len(mesh.split()) == 1
        hidden_labels = [('["enabled", false]', '["enabled", false]'),
                         ('["text", ""]', '["text", "   "]')]
        for main_override, tilted_override in hidden_labels:
            no_overlap(folder, f"""
labels = ["main", plist_merge(head_side_text_default_spec, {main_override}),
          "tilted", plist_merge(head_side_tilted_text_default_spec, {tilted_override})];
difference() {{
  head_side_panel_printable(with_horn_mount=false, texts=labels);
  head_side_panel_printable(with_horn_mount=false, show_text=false);
}}
""")
        no_overlap(folder, """
difference() {
  head_side_panel_printable(with_horn_mount=false);
  head_side_panel_printable(with_horn_mount=false, show_text=false);
}
""", {"head_side_text_enabled": False})
        no_overlap(folder, """
difference() {
  head_side_panel(with_horn_mount=true, slot_mode=true, show_text=true);
  head_side_panel(with_horn_mount=true, slot_mode=true, show_text=false);
}
""")
        print("PASS: custom labels, explicit size, automatic fit, empty/disabled text and slot mode",
              flush=True)
        for entry in sorted((ROOT / "scad/head/printable").glob("*.scad")):
            mesh = render(folder, f"include <{entry}>\n")
            assert mesh is not None, entry
            # Binary STL rounding can leave isolated zero-area facets.
            parts = [part for part in mesh.split(only_watertight=False)
                     if part.area > 0.000001]
            assert all(part.is_watertight and part.is_volume for part in parts), entry
            assert len(parts) == (4 if entry.stem == "head_printable" else 1), entry
            assert abs(float(mesh.bounds[0][2])) < 0.00001, entry
        print("PASS: every head printable entry exports connected parts on Z=0", flush=True)


if __name__ == "__main__":
    main()
