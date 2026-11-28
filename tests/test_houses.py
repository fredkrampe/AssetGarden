"""Placeholder houses keep every window inside its floor, clear of the eaves and the roof
(godot/world/house_placeholder.gd, checked at every wall height by godot/tests/house_windows.gd)."""

import subprocess
import unittest

from assetgarden.manifest import load_project
from assetgarden.stages.godot_import import GODOT_PROJECT, godot_exe


def _godot() -> str | None:
    try:
        return godot_exe(load_project().config)
    except Exception:
        return None


@unittest.skipIf(_godot() is None, "Godot not found (config.yaml `godot:`)")
class HouseWindowsTest(unittest.TestCase):
    def test_no_window_comes_out_of_its_floor(self):
        res = subprocess.run([_godot(), "--headless", "--path", str(GODOT_PROJECT), "--script", "res://tests/house_windows.gd"],
                             capture_output=True, text=True, timeout=300)
        report = [line for line in res.stdout.splitlines() if line.startswith(("FAIL", "house windows"))]
        self.assertTrue(report, res.stdout[-2000:] + res.stderr[-2000:])
        self.assertEqual(res.returncode, 0, "\n".join(report))


if __name__ == "__main__":
    unittest.main()
