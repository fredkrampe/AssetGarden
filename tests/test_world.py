"""World map (world.yaml) validation, section asset checks and the rename hook."""
import tempfile
import unittest
from pathlib import Path

from assetgarden import world

SECTION = '''[gd_scene format=3]

[ext_resource type="Script" path="res://world/section.gd" id="section"]
[ext_resource type="PackedScene" path="res://assets/barrel_01.glb" id="a_barrel_01"]
[ext_resource type="PackedScene" path="res://assets/barrel_01_big.glb" id="a_barrel_01_big"]

[node name="Test" type="Node3D"]
script = ExtResource("section")

[node name="barrel_01" parent="." instance=ExtResource("a_barrel_01")]

[node name="barrel_01_big" parent="." instance=ExtResource("a_barrel_01_big")]
'''


class WorldMap(unittest.TestCase):
    def test_duplicate_grid_cell_is_refused(self):
        with self.assertRaisesRegex(ValueError, "both at grid"):
            world.World(sections=[{"name": "a", "grid": [0, 0]}, {"name": "b", "grid": [0, 0]}])

    def test_duplicate_name_is_refused(self):
        with self.assertRaisesRegex(ValueError, "listed twice"):
            world.World(sections=[{"name": "a", "grid": [0, 0]}, {"name": "a", "grid": [1, 0]}])

    def test_project_world_is_valid(self):
        w = world.load_world()
        self.assertTrue(w.sections)
        for s in w.sections:
            self.assertTrue(world.section_file(s.name).exists(), s.name)


class Sections(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self.tmp.name)
        (self.dir / "test.tscn").write_text(SECTION, "utf-8")
        self.w = world.World(sections=[{"name": "test", "grid": [0, 0]}, {"name": "gone", "grid": [1, 0]}])

    def tearDown(self):
        self.tmp.cleanup()

    def test_asset_refs(self):
        self.assertEqual(world.asset_refs(self.dir / "test.tscn"), ["barrel_01", "barrel_01_big"])

    def test_problems_name_missing_scene_unknown_and_unimported(self):
        found = world.problems(self.w, imported={"barrel_01"}, known={"barrel_01", "barrel_01_big"},
                               sections_dir=self.dir)
        self.assertTrue(any("gone: no scene" in p for p in found), found)
        self.assertTrue(any("barrel_01_big, which is not imported" in p for p in found), found)
        found = world.problems(self.w, imported=set(), known={"barrel_01_big"}, sections_dir=self.dir)
        self.assertTrue(any("barrel_01, which is not in assets" in p for p in found), found)

    def test_rename_touches_only_the_whole_id(self):
        changed = world.rename_asset_refs("barrel_01", "barrel_oak_01", self.dir)
        self.assertEqual([f.name for f in changed], ["test.tscn"])
        text = (self.dir / "test.tscn").read_text("utf-8")
        self.assertIn('path="res://assets/barrel_oak_01.glb" id="a_barrel_oak_01"', text)
        self.assertIn('instance=ExtResource("a_barrel_oak_01")', text)
        self.assertIn('path="res://assets/barrel_01_big.glb" id="a_barrel_01_big"', text)  # untouched
        self.assertIn('instance=ExtResource("a_barrel_01_big")', text)
        self.assertEqual(world.asset_refs(self.dir / "test.tscn"), ["barrel_01_big", "barrel_oak_01"])


if __name__ == "__main__":
    unittest.main()
