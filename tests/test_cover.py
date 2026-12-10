import math
import unittest

from assetgarden import cover, sections, terrain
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
        for x, z, _, _, _ in pts:
            self.assertGreaterEqual(abs(z), 3 + cover.ROAD_MARGIN_M)
            self.assertGreaterEqual(math.hypot(x - 10, z - 10), cover.MAX_CLEAR_M)
            self.assertGreaterEqual(math.hypot(x + 10, z + 10), 1.1)
            self.assertTrue(-24 < x < 24 and -24 < z < 24)

    def test_theme_and_imported(self):
        self.assertEqual(cover.scatter(woods(theme="street"), SIZES, ALL), {})
        self.assertEqual(set(cover.scatter(woods(theme="street, woods"), SIZES, ALL)),  # first theme with a mix
                         {"grass_tuft_01", "grass_tuft_02", "flowers_wild_01"})
        self.assertEqual(set(cover.scatter(woods(), SIZES, {"flowers_wild_01"})), {"flowers_wild_01"})

    def test_scene_has_woods_floor_and_cover(self):
        text = sections.build_tscn(woods(), {"west": "countryside", "north": "woods"}, SIZES)
        self.assertIn(f"kind = {sections.WOODS_FLOOR}", text)
        self.assertIn("grass_edges = Vector4(0, 0, 0, 1)", text)  # north, east, south, west
        if cover.imported() >= {m[0] for m in cover.MIXES["woods"]}:
            self.assertIn('[node name="GroundCover"', text)
        plain = sections.build_tscn(woods(theme="street"), {}, SIZES)
        self.assertNotIn("GroundCover", plain)
        self.assertNotIn("grass_edges", plain)
        self.assertIn("kind = 0", plain)


class WaterCoverTest(unittest.TestCase):
    def test_reeds_at_the_edge_lilies_on_deep_water_grass_on_land(self):
        sec = woods(surfaces=[], props=[])
        ground = lambda x, z: x / 4  # rises east: water (level 0) to the west
        water = lambda x, z: 0.0
        avail = ALL | {"reeds_01", "water_lily_01"}
        out = cover.scatter(sec, SIZES, avail, ground=ground, water=water)
        for x, z, _, _, lift in out["reeds_01"]:
            self.assertTrue(cover.SHORE_DEPTH_M[0] <= -ground(x, z) <= cover.SHORE_DEPTH_M[1])
            self.assertEqual(lift, 0)
        self.assertTrue(out["water_lily_01"])
        for x, z, _, _, lift in out["water_lily_01"]:
            self.assertAlmostEqual(ground(x, z) + lift, 0.0, places=2)  # floats at the surface
        for x, z, *_ in out["grass_tuft_01"]:
            self.assertGreater(ground(x, z), cover.DRY_M - 0.01)

    def test_sea_has_no_reeds_or_lilies_and_land_cover_stays_dry(self):
        sec = woods(surfaces=[], props=[])
        ground = lambda x, z: x / 4
        out = cover.scatter(sec, SIZES, ALL | {"reeds_01", "water_lily_01"}, ground=ground,
                            water=lambda x, z: 0.0, salt=lambda x, z: True)
        self.assertFalse(out.get("reeds_01"))
        self.assertFalse(out.get("water_lily_01"))
        for x, z, *_ in out["grass_tuft_01"]:
            self.assertGreater(ground(x, z), cover.DRY_M - 0.01)

    def test_salt_water_is_the_highest_lake_over_a_point(self):
        sea = terrain.LakeArea("sea", -1.0, (-10, -10, 10, 10), True)
        pond = terrain.LakeArea("pond", 0.5, (0, 0, 5, 5))
        self.assertTrue(terrain.salt_water([sea, pond], -5, -5))
        self.assertFalse(terrain.salt_water([sea, pond], 2, 2))
        self.assertFalse(terrain.salt_water([sea], 20, 20))

    def test_no_water_no_water_plants(self):
        out = cover.scatter(woods(), SIZES, ALL | {"reeds_01", "water_lily_01"})
        self.assertNotIn("reeds_01", out)


class BuildingCoverTest(unittest.TestCase):
    def test_keeps_out_of_buildings(self):
        from assetgarden.sections import Building
        sec = woods(theme="countryside", props=[], surfaces=[],
                    buildings=[Building(name="Barn", at=(5, -5), turn=30, size=(10, 6, 8))])
        pts = [p for ps in cover.scatter(sec, SIZES, ALL | {"flowers_meadow_01", "flowers_daisy_01"}).values() for p in ps]
        self.assertGreater(len(pts), 300)
        c, s = math.cos(math.radians(30)), math.sin(math.radians(30))
        for x, z, *_ in pts:
            dx, dz = x - 5, z + 5
            inside = abs(dx * c - dz * s) < 5 and abs(dx * s + dz * c) < 4
            self.assertFalse(inside, (x, z))


class VergeCoverTest(unittest.TestCase):
    def test_lines_both_sides_of_the_road(self):
        pts = cover.scatter(woods(props=[]), SIZES, ALL | {"flowers_foxglove_01"})["flowers_foxglove_01"]
        self.assertGreater(len(pts), 10)
        for x, z, *_ in pts:
            self.assertTrue(3 + cover.ROAD_MARGIN_M <= abs(z) <= 3 + cover.VERGE_M + 1e-6, (x, z))
        self.assertTrue(any(z > 0 for _, z, *_ in pts) and any(z < 0 for _, z, *_ in pts))

    def test_no_roads_no_verge(self):
        out = cover.scatter(woods(surfaces=[]), SIZES, ALL | {"flowers_foxglove_01"})
        self.assertNotIn("flowers_foxglove_01", out)
        self.assertIn("grass_tuft_01", out)


if __name__ == "__main__":
    unittest.main()
