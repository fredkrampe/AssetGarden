import math
import unittest
from unittest import mock

from assetgarden import seating, terrain
from assetgarden.sections import Prop, Section
from assetgarden.terrain import Terrain

# contact footprints as footprint.contact gives them, so the tests need no imported .glb files
CONTACTS = {
    "tree_oak_01": {"bw": 0.6, "bd": 0.6, "bx": 0.0, "bz": 0.0, "lo": 0.0, "hi": 8.0},
    "bench_park": {"bw": 1.6, "bd": 0.6, "bx": 0.0, "bz": 0.0, "lo": 0.0, "hi": 0.9},
    "watermill": {"bw": 8.0, "bd": 7.5, "bx": 0.0, "bz": 0.0, "lo": 0.0, "hi": 9.0},
    "boulder_01": {"bw": 2.0, "bd": 2.0, "bx": 0.0, "bz": 0.0, "lo": 0.0, "hi": 1.2},
    "crate_01": {"bw": 0.5, "bd": 0.5, "bx": 0.0, "bz": 0.0, "lo": 0.0, "hi": 0.34},
    "rug_01": {"bw": 2.0, "bd": 2.0, "bx": 0.0, "bz": 0.0, "lo": 0.0, "hi": 0.1},
}


def slope(x, z):  # rises 0.3 m per metre east
    return 0.3 * x


class SeatingTest(unittest.TestCase):
    def setUp(self):
        p = mock.patch.object(seating, "contact", lambda a: CONTACTS.get(a))
        p.start()
        self.addCleanup(p.stop)

    def test_kinds(self):
        self.assertEqual(seating.kind("tree_oak_01"), "sink")
        self.assertEqual(seating.kind("bench_park"), "pad")
        self.assertEqual(seating.kind("watermill"), "pad")  # wide: a landmark stands on level ground
        self.assertEqual(seating.kind("boulder_01"), "tilt")
        self.assertEqual(seating.kind("crate_01", 0.34), "keep")  # stacked on another
        self.assertEqual(seating.kind("bridge_stone"), "keep")
        self.assertEqual(seating.kind("not_imported"), "keep")
        self.assertEqual(seating.kind("watermill", -1.4), "sink")  # set into the ground on purpose: no pad

    def test_upright_prop_sinks_until_no_corner_hangs(self):
        basis, y, hover = seating.seat(Prop(id="tree_oak_01", x=0, z=0), slope)
        self.assertAlmostEqual(y, -0.09, places=6)  # the downhill edge of the 0.6 m trunk is 0.09 m lower
        self.assertEqual(hover, 0.0)
        self.assertEqual(basis[1], [0.0, 1.0, 0.0])  # still upright

    def test_sinking_is_capped_by_height(self):
        _, y, hover = seating.seat(Prop(id="rug_01", x=0, z=0, turn=0), lambda x, z: 0.3 * x if x < 0 else 0)
        self.assertAlmostEqual(y, -0.035, places=6)  # at most 35% of its 0.1 m
        self.assertAlmostEqual(hover, 0.3 - 0.035, places=6)  # the rest is reported

    def test_deeper_set_height_is_kept(self):
        _, y, _ = seating.seat(Prop(id="tree_oak_01", x=0, z=0, y=-0.5), slope)
        self.assertAlmostEqual(y, -0.5)

    def test_kept_props_keep_their_height(self):
        _, y, hover = seating.seat(Prop(id="crate_01", x=2, z=0, y=0.34), slope)
        self.assertAlmostEqual(y, 0.6 + 0.34)
        self.assertEqual(hover, 0.0)

    def test_props_in_water_keep_their_height(self):
        _, y, _ = seating.seat(Prop(id="tree_oak_01", x=0, z=0), slope, water=lambda x, z: 1.0)
        self.assertAlmostEqual(y, 0.0)

    def test_rocks_lean_with_the_slope(self):
        basis, y, hover = seating.seat(Prop(id="boulder_01", x=0, z=0), slope)
        up = (basis[0][1], basis[1][1], basis[2][1])  # where the rock's own up points
        lean = math.degrees(math.acos(up[1]))
        self.assertAlmostEqual(lean, math.degrees(math.atan(0.3)), places=3)  # the ground's 16.7 degrees
        self.assertLess(up[0], 0)  # leaning back from the uphill (east) side, along the ground's normal
        self.assertEqual(hover, 0.0)
        self.assertLessEqual(y, 0.0)

    def test_tilt_is_capped(self):
        basis, _, _ = seating.seat(Prop(id="boulder_01", x=0, z=0), lambda x, z: 2.0 * x)
        self.assertAlmostEqual(math.degrees(math.acos(basis[1][1])), seating.TILT_MAX_DEG, places=3)

    def test_bench_stands_on_a_level_pad(self):
        sec = Section(name="a", props=[Prop(id="bench_park", x=4, z=2, turn=30)])
        pads = seating.pads(sec)
        self.assertEqual(len(pads), 1)
        self.assertAlmostEqual(pads[0][3], 0.8)
        hills = Terrain(base=0, relief=0, heights=[(0, 0, 0), (1, 0, 14)])  # a steady slope east
        bare = terrain.World(hills)
        w = terrain.World(hills, terrain.levellers_for(sec, (0, 0)))
        under = [w.height(4 + dx, 2 + dz) for dx in (-0.8, 0, 0.8) for dz in (-0.3, 0, 0.3)]
        self.assertLess(max(under) - min(under), 0.01)  # flat under its feet
        self.assertGreater(abs(bare.height(4.8, 2) - bare.height(3.2, 2)), 0.3)  # where the slope was not
        self.assertAlmostEqual(w.height(12, 2), bare.height(12, 2), places=6)  # and the hill beyond is untouched

    def test_a_big_cut_eases_back_over_a_wider_bank(self):
        sec = Section(name="a", props=[Prop(id="watermill", x=0, z=0)])
        hills = Terrain(base=0, relief=0, heights=[(0, 0, 0), (1, 0, 30)])  # steep: 30 m in a tile
        lv = terrain.levellers_for(sec, (0, 0))
        w = terrain.World(hills, lv)
        self.assertGreater(lv[0].plot_ease, seating.PAD_EASE_M)
        tight = terrain.levellers_for(sec, (0, 0))
        tight[0].bank = None  # the plain pad: a narrow PAD_EASE_M bank
        w_tight = terrain.World(hills, tight)

        def steepest(world):  # the steepest metre climbing out of the pad, uphill
            return max(world.height(x + 0.5, 0) - world.height(x, 0) for x in [4.4 + k * 0.5 for k in range(30)]) / 0.5

        self.assertLess(steepest(w), steepest(w_tight) * 0.75)

    def test_a_stack_sinks_together(self):
        props = [Prop(id="crate_01", x=0, z=0), Prop(id="crate_01", x=0, z=0, y=0.34),
                 Prop(id="crate_01", x=0.05, z=0, y=0.68)]
        (_, y0, _), (_, y1, _), (_, y2, _) = seating.seat_all(props, slope)
        self.assertLess(y0, 0.0)  # the bottom crate sank on the slope...
        self.assertAlmostEqual(y1 - y0, 0.34, places=6)  # ...and the ones on it came down with it
        self.assertAlmostEqual(y2 - y0, 0.015 + 0.68, places=6)  # (the top one is 5 cm uphill)

    def test_a_bale_across_two_follows_the_one_that_holds_it(self):
        props = [Prop(id="crate_01", x=-0.3, z=0), Prop(id="crate_01", x=0.3, z=0),
                 Prop(id="crate_01", x=0, z=0, y=0.34)]
        (_, a, _), (_, b, _), (_, top, _) = seating.seat_all(props, lambda x, z: 0.3 * x if x < 0 else 0)
        self.assertLess(a, -0.05)  # the west one stands on the slope and sank
        self.assertAlmostEqual(b, 0.0)  # the east one is on the flat
        self.assertAlmostEqual(top, 0.34)  # the top one stays on the east one

    def test_something_hanging_in_the_air_alone_keeps_its_height(self):
        props = [Prop(id="tree_oak_01", x=5, z=5), Prop(id="crate_01", x=0, z=0, y=1.5)]
        self.assertAlmostEqual(seating.seat_all(props, slope)[1][1], 1.5)


if __name__ == "__main__":
    unittest.main()
