"""World map (world.yaml), section files (YAML -> scene), section asset checks and the rename hook."""
import math
import tempfile
import unittest
from pathlib import Path

from assetgarden import sections, world

SECTION = """name: test
surfaces:
- name: road
  kind: dirt
  width: 6
  points: [[0, -24], [0, 0], [24, 6]]
buildings:
- name: House
  at: [-10, 0]
  turn: 90
  size: [8, 6, 8]
  style: timber
  wall: '#e6dbc2'
  roof: '#733326'
  trim: '#40614d'
  chimney: true
props:
- [barrel_01, 5, 1, 0]
- [barrel_01_big, -5, 2, 90, 1.5]
connectors:
- {name: North, at: [0, -24], width: 6, kind: road}
- {name: East, at: [24, 6], width: 6, kind: road}
walk: [[0, -24], [0, 0], [24, 6]]
"""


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
            f = world.section_file(s.name)
            self.assertTrue(f.exists(), s.name)
            self.assertEqual(sections.load(f).name, s.name)


class SectionFiles(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self.tmp.name)
        (self.dir / "test.yaml").write_text(SECTION, "utf-8")
        self.w = world.World(sections=[{"name": "test", "grid": [0, 0]}, {"name": "gone", "grid": [1, 0]}])

    def tearDown(self):
        self.tmp.cleanup()

    def test_props_read_from_rows(self):
        s = sections.load(self.dir / "test.yaml")
        self.assertEqual((s.props[1].id, s.props[1].turn, s.props[1].scale), ("barrel_01_big", 90, 1.5))
        self.assertEqual(s.props[0].scale, 1.0)

    def test_saved_with_unix_line_endings(self):
        # Path.write_text would write CRLF on Windows, rewriting every line of a tracked file
        f = self.dir / "test.yaml"
        sections.save(sections.load(f), f)
        self.assertNotIn(b"\r\n", f.read_bytes())

    def test_stacked_prop_keeps_its_height(self):
        s = sections.load(self.dir / "test.yaml")
        s.props.append(sections.Prop(id="barrel_01", x=5, z=1, turn=0, y=1.2))
        sections.save(s, self.dir / "again.yaml")
        self.assertIn("- [barrel_01, 5, 1, 0, 1, 1.2]", (self.dir / "again.yaml").read_text("utf-8"))
        self.assertEqual(sections.load(self.dir / "again.yaml").props[2].y, 1.2)
        self.assertIn("Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 5, 1.2, 1)", sections.build_tscn(s))

    def test_dump_round_trips(self):
        s = sections.load(self.dir / "test.yaml")
        sections.save(s, self.dir / "again.yaml")
        self.assertEqual(sections.load(self.dir / "again.yaml"), s)
        self.assertIn("- [barrel_01_big, -5, 2, 90, 1.5]", (self.dir / "again.yaml").read_text("utf-8"))

    def test_walks_cut_into_pieces_at_junctions(self):
        s = sections.Section(name="t", walk=[(0, -24), (0, 0), (24, 6)],
                             walks=[[(-24, -5), (10, -5), (24, -10)],  # crosses the main walk at (0, -5)
                                    [(0.9, -12), (-24, -14)]])  # ends 0.9 m off it: moved onto it
        pieces = sections.walk_pieces(s)
        self.assertEqual(len(pieces), 6)
        self.assertIn([(0.0, -12.0), (0.0, -5.0)], pieces)
        self.assertIn([(-24.0, -5.0), (0.0, -5.0)], pieces)
        joint = [pc for pc in pieces if pc[-1] == (-24.0, -14.0)][0][0]
        self.assertTrue(any(pc[0] == joint or pc[-1] == joint for pc in pieces if pc[-1] != (-24.0, -14.0)))
        self.assertEqual(sections.walk_pieces(sections.Section(name="t", walk=[(0, -24), (0, 24)])),
                         [[(0.0, -24.0), (0.0, 24.0)]])

    def test_branch_walk_must_join(self):
        s = sections.load(self.dir / "test.yaml")
        s.walks = [[(5, 5), (8, 8)]]
        self.assertTrue(any("not on a connector or another walk path" in p for p in s.problems()))
        sections.save(s, self.dir / "walks.yaml")
        self.assertEqual(sections.load(self.dir / "walks.yaml").walks, s.walks)
        self.assertIn('[node name="Walks" type="Node3D" parent="."]', sections.build_tscn(s))

    def test_problems(self):
        s = sections.load(self.dir / "test.yaml")
        self.assertEqual(s.problems(), [])
        s.connectors[0].at = (0, -20)
        s.walk = []
        found = s.problems()
        self.assertTrue(any("not on the tile edge" in p for p in found), found)
        self.assertTrue(any("no walk path" in p for p in found), found)

    def test_duplicate_building_names_refused(self):
        data = sections.load(self.dir / "test.yaml").model_dump()
        data["buildings"].append(dict(data["buildings"][0]))
        with self.assertRaisesRegex(ValueError, "used twice"):
            sections.Section(**data)

    def test_scene_has_everything(self):
        text = sections.build_tscn(sections.load(self.dir / "test.yaml"))
        self.assertTrue(text.startswith("[gd_scene format=3]"))
        self.assertIn('path="res://assets/barrel_01_big.glb" id="a_barrel_01_big"', text)
        self.assertIn('section_name = "test"', text)
        self.assertEqual(text.count('parent="Props"'), 2)
        self.assertIn('[node name="Road1" type="Node3D" parent="Ground"]', text)
        self.assertIn('[node name="RoadBend1" type="Node3D" parent="Ground"]', text)
        self.assertIn('[node name="East" type="Marker3D" parent="Connectors"]', text)
        self.assertIn("point_count = 3", text)
        self.assertIn("chimney = true", text)
        # turn 90 (faces east), row-major basis: rows (0,0,1), (0,1,0), (-1,0,0); scale 1.5 multiplies it
        self.assertIn("Transform3D(0, 0, 1.5, 0, 1.5, 0, -1.5, 0, 0, -5, 0, 2)", text)

    def test_road_patches_cover_each_stretch_and_bend(self):
        s = sections.load(self.dir / "test.yaml")
        got = list(sections.patches(s.surfaces[0]))
        stretches = [g for g in got if g[0] == "stretch"]
        bends = [g for g in got if g[0] == "bend"]
        self.assertEqual((len(stretches), len(bends)), (2, 1))
        # first stretch runs north-south from the tile edge, lengthened 0.5 m past the bend only
        kind, x, z, turn, w, length = stretches[0]
        self.assertAlmostEqual(length, 24.5)
        self.assertAlmostEqual(z, -11.75)
        self.assertAlmostEqual(turn, 0.0)
        second = math.degrees(math.atan2(24, 6))
        self.assertAlmostEqual(bends[0][3], second / 2)

    def test_asset_refs(self):
        self.assertEqual(world.asset_refs(self.dir / "test.yaml"), ["barrel_01", "barrel_01_big"])

    def test_problems_name_missing_section_unknown_and_unimported(self):
        found = world.problems(self.w, imported={"barrel_01"}, known={"barrel_01", "barrel_01_big"},
                               sections_dir=self.dir)
        self.assertTrue(any("gone: no section file" in p for p in found), found)
        self.assertTrue(any("barrel_01_big, which is not imported" in p for p in found), found)
        found = world.problems(self.w, imported=set(), known={"barrel_01_big"}, sections_dir=self.dir)
        self.assertTrue(any("barrel_01, which is not in assets" in p for p in found), found)

    def test_build_scenes_writes_only_changes(self):
        w = world.World(sections=[{"name": "test", "grid": [0, 0]}])
        self.assertEqual([f.name for f in world.build_scenes(w, self.dir)], ["test.tscn"])
        self.assertEqual(world.build_scenes(w, self.dir), [])

    def test_rename_touches_only_the_whole_id(self):
        changed = world.rename_asset_refs("barrel_01", "barrel_oak_01", self.dir)
        self.assertEqual([f.name for f in changed], ["test.yaml"])
        text = (self.dir / "test.yaml").read_text("utf-8")
        self.assertIn("- [barrel_oak_01, 5, 1, 0]", text)
        self.assertIn("- [barrel_01_big, -5, 2, 90, 1.5]", text)  # untouched
        self.assertEqual(world.asset_refs(self.dir / "test.yaml"), ["barrel_01_big", "barrel_oak_01"])
        self.assertEqual(world.rename_asset_refs("nothing_here", "x", self.dir), [])


if __name__ == "__main__":
    unittest.main()
