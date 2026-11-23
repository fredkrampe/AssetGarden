"""`ag new`: a section beside an existing one, on the right grid cell, with connectors facing the neighbour's."""
import tempfile
import unittest
from pathlib import Path

from assetgarden import sections, world


class NewSection(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self.tmp.name)
        base = sections.Section(name="farm", connectors=[
            sections.Connector(name="East", at=(24, 6), width=6, kind="road"),
            sections.Connector(name="North", at=(0, -24), width=6, kind="road"),
            sections.Connector(name="Lane", at=(24, -10), width=2, kind="path")])
        sections.save(base, self.dir / "farm.yaml")
        self.w = world.World(sections=[world.SectionEntry(name="farm", grid=(0, -1)),
                                       world.SectionEntry(name="town", grid=(0, 0))])

    def tearDown(self):
        self.tmp.cleanup()

    def test_east_mirrors_the_east_edge(self):
        entry, sec = world.new_section(self.w, "woods", "farm", "east", "woods", sections_dir=self.dir)
        self.assertEqual(entry.grid, (1, -1))
        got = {(c.name, c.at, c.width, c.kind) for c in sec.connectors}
        self.assertEqual(got, {("West", (-24, 6), 6, "road"), ("WestLane", (-24, -10), 2, "path")})
        self.assertTrue(all(c.edge() == "west" for c in sec.connectors))
        self.assertEqual(sec.theme, "woods")

    def test_north_flips_z(self):
        w = world.World(sections=[world.SectionEntry(name="farm", grid=(0, -1))])
        entry, sec = world.new_section(w, "fields", "farm", "north", sections_dir=self.dir)
        self.assertEqual(entry.grid, (0, 0))
        self.assertEqual([(c.name, c.at) for c in sec.connectors], [("South", (0, 24))])

    def test_refuses_a_taken_cell_or_name(self):
        with self.assertRaisesRegex(ValueError, "taken by town"):
            world.new_section(self.w, "x", "farm", "north", sections_dir=self.dir)
        with self.assertRaisesRegex(ValueError, "already a section"):
            world.new_section(self.w, "town", "farm", "east", sections_dir=self.dir)
        with self.assertRaisesRegex(ValueError, "side must be"):
            world.new_section(self.w, "x", "farm", "up", sections_dir=self.dir)

    def test_world_yaml_line_is_appended(self):
        (self.dir / "world.yaml").write_text("# map\ntile_m: 48\nsections:\n  - { name: farm, grid: [0, -1] }\n", "utf-8")
        world.add_to_world_yaml(world.SectionEntry(name="woods", grid=(1, -1), description='a "wood"'), root=self.dir)
        w = world.load_world(self.dir)
        self.assertEqual([(s.name, s.grid, s.description) for s in w.sections][-1], ("woods", (1, -1), "a 'wood'"))
        self.assertTrue((self.dir / "world.yaml").read_text("utf-8").startswith("# map\n"))


if __name__ == "__main__":
    unittest.main()
