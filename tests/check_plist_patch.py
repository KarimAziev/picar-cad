"""Module: Validate explicit plist paths and rejection of invalid patches.

Author: Karim Aziiev <karim.aziiev@gmail.com>
License: GPL-3.0-or-later
"""

from pathlib import Path
import subprocess
import tempfile

from scad_test_support import OPENSCAD

ROOT = Path(__file__).resolve().parents[1]
COMMON = f'''
use <{ROOT}/scad/lib/plist.scad>
base = ["insert", ["d", 4, "h", 6],
        "size", [10, 20, 30],
        "optional", undef,
        "empty", []];
'''


def run(source: Path, output: Path) -> str:
    result = subprocess.run(
        [OPENSCAD, "--enable=textmetrics", "--hardwarnings",
         "-o", str(output), str(source)], capture_output=True, text=True,
        check=False,
    )
    log = result.stdout + result.stderr
    assert "WARNING:" not in log, log
    assert result.returncode == 0 or "ERROR: Assertion" in log, log
    return log


def main() -> None:
    cases = [
        ('plist_patch(undef, [])', "base must be a plist"),
        ('plist_patch(3, [])', "base must be a plist"),
        ('plist_patch(["a"], [])', "base must be a plist"),
        ('plist_patch([1, 2], [])', "base must be a plist"),
        ('plist_patch(base, undef)', "patches must be a list"),
        ('plist_patch(base, "insert")', "patches must be a list"),
        ('plist_patch(base, [undef])', "patch 0 must be [path, value]"),
        ('plist_patch(base, [[["insert"]]])', "patch 0 must be [path, value]"),
        ('plist_patch(base, [[["insert"], 1, 2]])', "patch 0 must be [path, value]"),
        ('plist_patch(base, [[[], 1]])', "patch 0 path must be a nonempty list"),
        ('plist_patch(base, [["insert", 1]])', "patch 0 path must be a nonempty list"),
        ('plist_patch(base, [[undef, 1]])', "patch 0 path must be a nonempty list"),
        ('plist_patch(base, [[["size", 0], 1]])', "patch 0 path keys must be strings"),
        ('plist_patch(base, [[[undef], 1]])', "patch 0 path keys must be strings"),
        ('plist_patch([], [[["missing"], 1]])', "missing key 'missing' at depth 0"),
        ('plist_patch(base, [[["missing", "d"], 1]])', "missing key 'missing' at depth 0"),
        ('plist_patch(base, [[["insert", "diamter"], 1]])',
         'missing key \'diamter\' at depth 1 for path ["insert", "diamter"]'),
        ('plist_patch(base, [[["empty", "d"], 1]])', "missing key 'd' at depth 1"),
        ('plist_patch(base, [[["size", "d"], 1]])', "expected a plist at depth 1"),
        ('plist_patch(base, [[["optional", "d"], 1]])', "expected a plist at depth 1"),
        ('plist_patch(base, [[["insert", "d", "x"], 1]])',
         "expected a plist at depth 2"),
        ('plist_patch(["a", ["b"], "a", ["b", 2]], [[["a", "b"], 3]])',
         "expected a plist at depth 1"),
        ('plist_patch(["a", [], "a", ["b", 2]], [[["a", "b"], 3]])',
         "missing key 'b' at depth 1"),
        ('plist_patch(base, [[["insert"], undef], [["insert", "d"], 1]])',
         "expected a plist at depth 1"),
        ('plist_patch(base, [[["insert"], ["h", 8]], [["insert", "d"], 1]])',
         "missing key 'd' at depth 1"),
        ('plist_patch(base, [[["optional"], false], [["insert"], 1, 2]])',
         "patch 1 must be [path, value]"),
        ('plist_patch(base, [[["insert", "missing"], 1], [["insert"], []]])',
         "missing key 'missing' at depth 1"),
    ]
    with tempfile.TemporaryDirectory(prefix="plist-patch-") as folder:
        source = Path(folder) / "fixture.scad"
        output = Path(folder) / "fixture.csg"
        log = run(ROOT / "tests/test_plist.scad", output)
        assert "ERROR:" not in log and "FAIL:" not in log, log
        assert "PASS: patch nested paths preserves siblings and key order" in log, log
        print("PASS plist helpers and explicit nested patch semantics", flush=True)
        for expression, message in cases:
            source.write_text(COMMON + f"echo(result={expression});\n")
            log = run(source, output)
            assert "ERROR: Assertion" in log and message in log, (expression, log)
        print(f"PASS {len(cases)} invalid plist patches rejected with clear assertions",
              flush=True)


if __name__ == "__main__":
    main()
