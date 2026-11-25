import math
import unittest

from assetgarden import sections, terrain
from assetgarden.sections import Building, Prop, Section, Surface
from assetgarden.terrain import GRID_N, Terrain


def hilly(levellers=()) -> terrain.World:
    return terrain.World(Terrain(base=0, relief=2.0, heights=[(0, 0, 0, 0), (1, 0, 12), (0, -1, -6), (1, -1, 4)]),
                         list(levellers))


class TerrainTest(unittest.TestCase):
    def test_cell_centres_hit_their_height(self):
        w = hilly()
        self.assertAlmostEqual(w.natural(0, 0), 0.0, places=6)  # relief 0 there
        self.assertAlmostEqual(w.natural(48, 0), 12.0, delta=2.0 + 1e-6)  # within the relief

    def test_neighbouring_tiles_share_their_edge(self):
        road = Section(name="a", surfaces=[Surface(name="r", width=6, points=[(-24, 5), (24, -3)])])
        w = hilly(terrain.levellers_for(road, (0, 0)))
        west, east = terrain.sample_tile(w, (0, 0)), terrain.sample_tile(w, (48, 0))
        for j in range(GRID_N):
            self.assertEqual(west.heights[j * GRID_N + GRID_N - 1], east.heights[j * GRID_N])
        north, south = terrain.sample_tile(w, (0, -48)), west
        for i in range(GRID_N):
            self.assertEqual(north.heights[(GRID_N - 1) * GRID_N + i], south.heights[i])

    def test_road_is_level_across(self):
        road = Section(name="a", surfaces=[Surface(name="r", width=6, points=[(-24, 0), (24, 0)])])
        w = hilly(terrain.levellers_for(road, (24, -24)))  # across the middle of four cells: properly hilly
        for x in (0.0, 13.0, 31.0, 47.0):
            centre = w.height(x, -24)
            for dz in (-3.0, -1.5, 1.5, 3.0):
                self.assertAlmostEqual(w.height(x, -24 + dz), centre, places=6)
        self.assertGreater(abs(w.height(20, -24 - 20) - w.height(20, -24)), 0.1)  # but not far away

    def test_building_stands_on_a_level_plot(self):
        sec = Section(name="a", buildings=[Building(name="House", at=(30, -20), turn=30, size=(8, 6, 10))])
        w = hilly(terrain.levellers_for(sec, (0, 0)))
        r = math.radians(30)
        ax, az = (math.cos(r), -math.sin(r)), (math.sin(r), math.cos(r))
        corners = [(30 + sx * 4 * ax[0] + sz * 5 * az[0], -20 + sx * 4 * ax[1] + sz * 5 * az[1])
                   for sx in (-1, 1) for sz in (-1, 1)]
        level = w.height(30, -20)
        for x, z in corners:
            self.assertAlmostEqual(w.height(x, z), level, places=6)

    def test_duplicate_cells_rejected(self):
        with self.assertRaises(ValueError):
            Terrain(heights=[(0, 0, 1), (0, 0, 2)])

    def test_scene_puts_things_on_the_ground(self):
        sec = Section(name="a", props=[Prop(id="boulder_01", x=10, z=-7, y=0.5)], walk=[(-24, 0), (24, 0)])
        ground = terrain.sample_tile(hilly(), (48, 0))
        text = sections.build_tscn(sec, tile_ground=ground, sizes={})
        self.assertIn("heights = PackedFloat32Array(", text)
        self.assertIn("skirt = true", text)
        y = ground.at(10, -7) + 0.5
        self.assertIn(f"10, {y:.4g}, -7)", text)
        flat = sections.build_tscn(sec, sizes={})
        self.assertNotIn("heights =", flat)
        self.assertIn("10, 0.5, -7)", flat)

    def test_tile_ground_matches_samples(self):
        g = terrain.sample_tile(hilly(), (48, -48))
        self.assertEqual(len(g.heights), GRID_N * GRID_N)
        self.assertAlmostEqual(g.at(-24, -24), g.heights[0])
        self.assertAlmostEqual(g.at(24, 24), g.heights[-1])
        half = terrain.GRID_STEP_M / 2
        self.assertAlmostEqual(g.at(-24 + half, -24), (g.heights[0] + g.heights[1]) / 2)



class LakeTest(unittest.TestCase):
    def basin(self, level):
        t = Terrain(base=2, relief=0, heights=[(0, 0, -4)], lakes=[{"name": "pond", "at": (0, 0), "level": level}])
        return terrain.World(t), t.lakes[0]

    def test_floods_the_hollow(self):
        w, lake = self.basin(-1.0)
        area = terrain.flood(w, lake)
        x0, z0, x1, z1 = area.rect
        self.assertTrue(x0 < 0 < x1 and z0 < 0 < z1)
        self.assertLess(x1 - x0, 96)  # stays in the hollow
        self.assertAlmostEqual(x1 - x0, z1 - z0, delta=terrain.LAKE_STEP_M * 2)  # a round hollow: a square box
        self.assertEqual(terrain.water_level([area], 0, 0), -1.0)
        self.assertIsNone(terrain.water_level([area], 200, 0))

    def test_spilling_and_dry_lakes_are_refused(self):
        w, lake = self.basin(2.5)  # above the surrounding ground: spills
        with self.assertRaisesRegex(ValueError, "spills"):
            terrain.flood(w, lake)
        w, lake = self.basin(-5.0)  # below the bottom of the hollow
        with self.assertRaisesRegex(ValueError, "not below"):
            terrain.flood(w, lake)

    def test_footpaths_level_less_ground_than_roads(self):
        path = Section(name="a", surfaces=[Surface(name="p", width=2, points=[(-24, 0), (24, 0)])])
        lv = terrain.levellers_for(path, (0, 0))[0]
        self.assertLess(lv.ease, terrain.ROAD_EASE_M)
        road = Section(name="a", surfaces=[Surface(name="r", width=6, points=[(-24, 0), (24, 0)])])
        self.assertEqual(terrain.levellers_for(road, (0, 0))[0].ease, terrain.ROAD_EASE_M)


if __name__ == "__main__":
    unittest.main()
