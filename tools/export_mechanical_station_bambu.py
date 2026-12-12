#!/usr/bin/env python3
"""Module: Create an editable, sliced Bambu Studio project from the station kit.

Author: Karim Aziiev <karim.aziiev@gmail.com>
License: GPL-3.0-or-later

Uses Bambu Studio's native --load-assemble-list and --export-3mf interfaces.
The source STL meshes retain their print orientations and dimensions.
"""
from __future__ import annotations

import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
import subprocess
from typing import Any
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parents[1]
APP = Path('/Applications/BambuStudio.app/Contents')
BED_TYPES = ('Textured PEI Plate', 'High Temp Plate', 'Cool Plate')


def profile(profiles: Path, kind: str, name: str) -> dict[str, Any]:
    """Resolve the bundled preset's parent and included G-code templates."""
    data = json.loads((profiles / kind / f'{name}.json').read_text())
    result = profile(profiles, kind, data['inherits']) if data.get('inherits') else {}
    for include in data.get('include', []):
        result.update(profile(profiles, kind, include))
    result.update(data)
    result.pop('inherits', None)
    result.pop('include', None)
    return result


def assemble_list(kit: Path, bom: dict[str, Any]) -> dict[str, Any]:
    def obj(name: str, count: int = 1,
            settings: dict[str, str] | None = None) -> dict[str, Any]:
        result: dict[str, Any] = {'path': str(kit / f'{name}.stl'),
                                 'count': count, 'filaments': [1]}
        if settings:
            result['print_params'] = settings
        return result

    def plate(name: str, objects: list[dict[str, Any]],
              settings: dict[str, str] | None = None) -> dict[str, Any]:
        return {'plate_name': name, 'need_arrange': True,
                'objects': objects, 'plate_params': settings or {}}

    common = ['base', 'guide', 'yoke_bridge', 'yoke_cheek', 'yoke_scale', 'pointer']
    heights = bom.get('loaded_h_mm')
    plates = [plate(f'{corner} - ' + (f'H {heights[i]:.2f} mm' if heights else
                                    'NOMINAL height - verify'),
                    [obj(n) for n in common] + [obj(f'yoke_rotor_{corner}')])
              for i, corner in enumerate(('FL', 'FR', 'RL', 'RR'))]
    plates += [
        plate('Frame - rails and joining straps',
              [obj('rail', 4), obj('rail_splice', 4), obj('cross_splice', 4)]),
        plate('Frame - crossbars, hub carriers and square',
              [obj('crossbar', 6), obj('hub_front', 2), obj('hub_rear', 2),
               obj('zero_square')]),
        plate('Carriages - supports enabled', [obj('carriage', 4, {
            'enable_support': '1', 'support_type': 'normal(auto)',
            'support_style': 'snug', 'support_on_build_plate_only': '0',
            'support_top_z_distance': '0.2', 'support_bottom_z_distance': '0.2',
            'support_interface_top_layers': '3', 'support_threshold_angle': '30',
            'bridge_no_support': '0', 'brim_type': 'outer_only',
            'brim_width': '3', 'brim_object_gap': '0.15'})]),
        plate('Spacers - 0.10 mm layers - solid',
              [obj(f'spacer_{h}mm', count, {'layer_height': '0.1',
                   'sparse_infill_density': '100%',
                   'brim_type': 'no_brim'})
               for h, count in (('0.5', 8), ('1', 8), ('2', 8), ('4', 4))],
              {'layer_height': '0.1'})]
    expected = Counter({p['file']: p['quantity'] for p in bom['printed_parts']})
    actual: Counter[str] = Counter()
    for p in plates:
        for o in p['objects']:
            actual[Path(o['path']).name] += o['count']
    if actual != expected:
        raise ValueError(f'Plate quantities differ from BOM: {actual - expected}, {expected - actual}')
    return {'plates': plates}


def metadata(element: ET.Element) -> dict[str, str]:
    return {e.attrib['key']: e.attrib.get('value', '')
            for e in element.findall('metadata') if 'key' in e.attrib}


def inspect_project(path: Path, bom: dict[str, Any], output: Path,
                    bed_type: str) -> dict[str, Any]:
    """Validate the native project, instance inventory and per-plate toolpaths."""
    with zipfile.ZipFile(path) as archive:
        if archive.testzip() is not None:
            raise ValueError('3MF ZIP integrity check failed')
        config = json.loads(archive.read('Metadata/project_settings.config'))
        if config['printer_settings_id'] != 'Bambu Lab X1 Carbon 0.4 nozzle':
            raise ValueError('Unexpected machine profile')
        if config['nozzle_diameter'] != ['0.4'] or config['curr_bed_type'] != bed_type:
            raise ValueError('Nozzle or build plate differs from the requested profile')
        settings = ET.fromstring(archive.read('Metadata/model_settings.config'))
        source: dict[str, str] = {}
        for obj in settings.findall('object'):
            part = obj.find('part')
            if part is not None:
                source[obj.attrib['id']] = metadata(part)['source_file']
        actual: Counter[str] = Counter()
        plate_results: list[dict[str, Any]] = []
        for index, plate in enumerate(settings.findall('plate'), 1):
            data = metadata(plate)
            counts: Counter[str] = Counter()
            for instance in plate.findall('model_instance'):
                counts[source[metadata(instance)['object_id']]] += 1
            actual.update(counts)
            gcode = archive.read(data['gcode_file']).decode()
            layers = [float(z) for z in re.findall(r'^; Z_HEIGHT: (.+)$', gcode, re.M)]
            if not layers:
                raise ValueError(f'Plate {index} has no sliced layers')
            support = any('support' in f.lower()
                          for f in re.findall(r'^; FEATURE: (.+)$', gcode, re.M))
            if support != ('carriage.stl' in counts):
                raise ValueError(f'Unexpected support presence on plate {index}')
            if all(n.startswith('spacer_') for n in counts):
                if any(abs(z - (i + 1) * 0.1) > 1e-5 for i, z in enumerate(layers)):
                    raise ValueError('Spacer layers must start at 0.1 mm and remain 0.1 mm')
            thumbnail = data.get('thumbnail_file')
            if thumbnail:
                (output / f'plate-{index:02d}.png').write_bytes(archive.read(thumbnail))
            plate_results.append({'number': index, 'name': data['plater_name'],
                                  'parts': dict(counts), 'layers': len(layers),
                                  'first_layer_mm': layers[0], 'last_layer_mm': layers[-1],
                                  'supports': support})
        expected = Counter({p['file']: p['quantity'] for p in bom['printed_parts']})
        if actual != expected:
            raise ValueError(f'Saved project inventory differs from BOM: {actual}')
        return {'project': path.name, 'sha256': hashlib.sha256(path.read_bytes()).hexdigest(),
                'machine': config['printer_settings_id'], 'bed_type': bed_type,
                'filament': config['filament_settings_id'],
                'loaded_h_mm': bom['loaded_h_mm'], 'height_source': bom['height_source'],
                'part_count': sum(actual.values()), 'plates': plate_results}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--kit', type=Path, default=ROOT / 'build/setup-station-mechanical/kit')
    parser.add_argument('--output', type=Path, default=ROOT / 'build/setup-station-mechanical/bambu')
    parser.add_argument('--bed', choices=BED_TYPES, default='Textured PEI Plate')
    parser.add_argument('--bambu', type=Path, default=APP / 'MacOS/BambuStudio')
    parser.add_argument('--profiles', type=Path, default=APP / 'Resources/profiles/BBL')
    args = parser.parse_args()
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=True)
    kit = args.kit.resolve()
    bom = json.loads((kit / 'BOM.json').read_text())
    for item in bom['printed_parts']:
        if not (kit / item['file']).is_file():
            parser.error(f'Missing kit STL: {item["file"]}')
    settings = {
        'machine': profile(args.profiles, 'machine', 'Bambu Lab X1 Carbon 0.4 nozzle'),
        'process': profile(args.profiles, 'process', '0.12mm High Quality @BBL X1C'),
        'filament': profile(args.profiles, 'filament', 'Generic PLA')}
    settings['process'].update({
        'name': 'RC setup station - PLA - 0.12 mm', 'from': 'user',
        # First-layer height is global when a native project is reopened.
        # A 0.10 mm first layer preserves exact spacer thicknesses on plate 8.
        'curr_bed_type': args.bed, 'initial_layer_print_height': '0.1',
        'wall_loops': '4', 'sparse_infill_density': '30%',
        'top_shell_layers': '6', 'bottom_shell_layers': '6',
        'enable_support': '0', 'brim_type': 'no_brim', 'wall_generator': 'arachne',
        'initial_layer_speed': ['20', '20'], 'initial_layer_infill_speed': ['30', '30']})
    settings['filament']['filament_colour'] = ['#D5E0E6']
    for kind, spec in settings.items():
        (out / f'{kind}.json').write_text(json.dumps(spec, indent=2) + '\n')
    (out / 'assemble.json').write_text(json.dumps(assemble_list(kit, bom), indent=2) + '\n')
    name = 'rc-setup-station-X1C-PLA.3mf'
    command = [str(args.bambu), '--debug', '3', '--datadir', str(out / 'userdata'),
               '--load-settings', f'{out / "machine.json"};{out / "process.json"}',
               '--load-filaments', str(out / 'filament.json'),
               '--load-assemble-list', str(out / 'assemble.json'),
               '--arrange', '1', '--orient', '0', '--allow-rotations',
               '--ensure-on-bed', '--slice', '0', '--export-3mf', name,
               '--outputdir', str(out)]
    result = subprocess.run(command, cwd=out, capture_output=True, text=True)
    (out / 'export.log').write_text(result.stdout + result.stderr)
    if result.returncode:
        raise RuntimeError(f'Bambu Studio exited {result.returncode}; inspect {out / "export.log"}')
    report = inspect_project(out / name, bom, out, args.bed)
    # Reopening must retain settings used by a future GUI re-slice.
    reload_name = 'reload-check.3mf'
    reload_command = [str(args.bambu), '--debug', '3', '--datadir', str(out / 'userdata'),
                      '--arrange', '0', '--orient', '0', '--slice', '0',
                      '--export-3mf', reload_name, '--outputdir', str(out), str(out / name)]
    reloaded = subprocess.run(reload_command, cwd=out, capture_output=True, text=True)
    (out / 'reload.log').write_text(reloaded.stdout + reloaded.stderr)
    if reloaded.returncode:
        raise RuntimeError(f'Project reload failed; inspect {out / "reload.log"}')
    reload_report = inspect_project(out / reload_name, bom, out, args.bed)
    if reload_report['plates'] != report['plates']:
        raise ValueError('Plate inventory or slicing settings changed after reopening')
    report['reload_verified'] = True
    report['source_stl_sha256'] = {
        p['file']: hashlib.sha256((kit / p['file']).read_bytes()).hexdigest()
        for p in bom['printed_parts']}
    (out / 'PROJECT.json').write_text(json.dumps(report, indent=2) + '\n')
    print(json.dumps(report, indent=2))


if __name__ == '__main__':
    main()
