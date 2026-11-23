import math
import unittest

from assetgarden import cover, sections
from assetgarden.sections import Prop, Section, Surface

ALL = {"grass_tuft_01", "grass_tuft_02", "moss_01", "flowers_wild_01", "tree_oak_01", "boulder_01"}
SIZES = {"tree_oak_01": 9.0, "boulder_01": 2.2, "grass_tuft_01": 0.45}


def woods(**kw) -> Section:
    base = dict(name="test_woods", theme="woods",
                surfaces=[Surface(name="track", kind="dirt", width=6, points=[(-24, 0), (24, 0)])],
                props=[Prop(id="tree_oak_01", x=10, z=10), Prop(id="boulder_01", x=-10, z=-10)],
                walk=[(-24, 0), (24, 0)])
    base.update(kw)
    return Section(**base)


class CoverTest(unittest.TestCase):
    def test_same_section_same_cover(self):
        a = cover.scatter(woods(), SIZES, ALL)
        self.assertEqual(a, cover.scatter(woods(), SIZES, ALL))
        self.assertNotEqual(a, cover.scatter(woods(name="other_woods"), SIZES, ALL))

    def test_keeps_off_roads_and_props(self):
        pts = [p for ps in cover.scatter(woods(), SIZES, ALL).values() for p in ps]
        self.assertGreater(len(pts), 500)
        for x, z, _, _ in pts:
            self.assertGreaterEqual(abs(z), 3 + cover.ROAD_MARGIN_M)
            self.assertGreaterEqual(math.hypot(x - 10, z - 10), cover.MAX_CLEAR_M)
            self.assertGreaterEqual(math.hypot(x + 10, z + 10), 1.1)
            self.assertTrue(-24 < x < 24 and -24 < z < 24)

    def test_theme_and_imported(self):
        self.assertEqual(cover.scatter(woods(theme="street"), SIZES, ALL), {})
        self.assertEqual(set(cover.scatter(woods(theme="countryside, woods"), SIZES, ALL)),
                         {"grass_tuft_01", "grass_tuft_02", "flowers_wild_01"})
        self.assertEqual(set(cover.scatter(woods(), SIZES, {"flowers_wild_01"})), {"flowers_wild_01"})

    def test_scene_has_woods_floor_and_cover(self):
        text = sections.build_tscn(woods(), {"west": "countryside", "north": "woods"}, SIZES)
        self.assertIn(f"kind = {sections.WOODS_FLOOR}", text)
        self.assertIn("grass_edges = Vector4(0, 0, 0, 1)", text)  # north, east, south, west
        if cover.imported() >= {m[0] for m in cover.MIXES["woods"]}:
            self.assertIn('[node name="GroundCover"', text)
        plain = sections.build_tscn(woods(theme="countryside"), {}, SIZES)
        self.assertNotIn("GroundCover", plain)
        self.assertNotIn("grass_edges", plain)
        self.assertIn("kind = 0", plain)


if __name__ == "__main__":
    unittest.main()
