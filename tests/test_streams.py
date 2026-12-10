import unittest

import yaml

from assetgarden import cover, sections, terrain
from assetgarden.sections import Section, Stream, Surface
from assetgarden.terrain import STREAM_BANK_SLOPE, STREAM_DEPTH_M, STREAM_WATER_M, Terrain


def bumpy(lines=(), levellers=()) -> terrain.World:
    # high in the east, low in the west, with rolling relief: a stream from east to west has bumps to cut through
    return terrain.World(Terrain(base=0, relief=2.0, heights=[(0, 0, 4), (1, 0, 10), (-1, 0, -2)]),
                         list(levellers), list(lines))


def brook(points=((20, 5), (0, 0), (-20, 4)), width=2.0, name="brook") -> Stream:
    return Stream(name=name, width=width, points=list(points))


class StreamBedTest(unittest.TestCase):
    def test_bed_runs_downhill_under_the_ground(self):
        w = bumpy(terrain.streams_for(Section(name="a", streams=[brook()]), (0, 0)))
        (bed,) = w.beds
        self.assertTrue(all(b2 <= b1 for b1, b2 in zip(bed.beds, bed.beds[1:])))
        for x, z, b in zip(bed.xs, bed.zs, bed.beds):
            self.assertLessEqual(b, w.natural(x, z) - STREAM_DEPTH_M + 1e-3)
        self.assertAlmostEqual(bed.beds[0], w.natural(20, 5) - STREAM_DEPTH_M, places=2)

    def test_ground_is_cut_to_the_bed_with_banks(self):
        w = bumpy(terrain.streams_for(Section(name="a", streams=[brook(points=((20, 0), (-20, 0)))]), (0, 0)))
        bed = w.beds[0].nearest(0, 0)[1]
        self.assertAlmostEqual(w.height(0, 0), bed, places=6)
        self.assertAlmostEqual(w.height(0, 0.9), bed, places=6)  # the bed is flat across its width
        self.assertAlmostEqual(w.height(0, 2.0), min(w.natural(0, 2.0), bed + 1.0 * STREAM_BANK_SLOPE), places=6)
        self.assertAlmostEqual(w.height(0, 20), w.natural(0, 20), places=6)  # far off, untouched
        self.assertAlmostEqual(w.stream_level(0, 0.5), bed + STREAM_WATER_M, places=6)
        self.assertIsNone(w.stream_level(0, 10))

    def test_cuts_through_a_road_as_a_ford(self):
        road = Section(name="r", surfaces=[Surface(name="lane", width=4, points=[(0, -20), (0, 20)])])
        w = bumpy(terrain.streams_for(Section(name="a", streams=[brook(points=((20, 0), (-20, 0)))]), (0, 0)),
                  terrain.levellers_for(road, (0, 0)))
        self.assertAlmostEqual(w.height(0, 0), w.beds[0].nearest(0, 0)[1], places=6)
        self.assertGreater(w.height(0, 8), w.height(0, 0) + 0.5)

    def test_a_stream_runs_on_into_the_next_section(self):
        upper = Section(name="upper", streams=[brook(points=((10, 10), (0, 24)))])
        lower = Section(name="lower", streams=[brook(points=((0, -24), (-10, -10)))])
        lines = terrain.streams_for(upper, (0, 0)) + terrain.streams_for(lower, (0, 48))
        w = bumpy(lines)
        self.assertEqual(len(w.beds), 1)  # one stream, levelled as one: no step at the tile edge
        self.assertEqual((w.beds[0].xs[0], w.beds[0].zs[0]), (10, 10))
        self.assertEqual((w.beds[0].xs[-1], w.beds[0].zs[-1]), (-10, 38))


class StreamFileAndSceneTest(unittest.TestCase):
    def test_yaml_round_trip(self):
        sec = Section(name="a", streams=[brook()])
        text = sections.dump(sec)
        self.assertIn("streams:", text)
        self.assertEqual(Section(**yaml.safe_load(text)).streams, sec.streams)
        self.assertNotIn("streams", sections.dump(Section(name="a")))

    def test_scene_has_the_water_and_the_bed(self):
        sec = Section(name="a", streams=[brook(points=((20, 0), (-20, 0)))])
        w = bumpy(terrain.streams_for(sec, (0, 0)))
        text = sections.build_tscn(sec, sizes={}, tile_ground=terrain.sample_tile(w, (0, 0)), streams=w.beds)
        self.assertIn('path="res://world/stream_water.gd"', text)
        self.assertIn('[node name="Brook" type="Node3D" parent="Streams"]', text)
        self.assertIn('[node name="BrookBed1" type="Node3D" parent="Ground"]', text)
        self.assertNotIn("stream_water.gd", sections.build_tscn(Section(name="b"), sizes={}))

    def test_water_stops_at_a_lake(self):
        sec = Section(name="a", streams=[brook(points=((20, 0), (-20, 0)))])
        w = bumpy(terrain.streams_for(sec, (0, 0)))
        lake = terrain.LakeArea("pond", w.beds[0].beds[20] + STREAM_WATER_M + 0.01, (-30, -10, 0.5, 10))
        text = sections.build_tscn(sec, sizes={}, tile_ground=terrain.sample_tile(w, (0, 0)), lakes=[lake], streams=w.beds)
        pts = text.split("points = PackedVector3Array(")[1].split(")")[0].split(", ")
        self.assertLessEqual(len(pts) // 3, 22)  # from the source to just inside the lake

    def test_a_stream_running_on_into_a_lake_is_found(self):
        w = bumpy(terrain.streams_for(Section(name="a", streams=[brook(points=((20, 0), (-20, 0)))]), (0, 0)))
        under = [x for x in w.beds[0].xs if w.natural(x, 0) < w.natural(-12, 0)]
        self.assertGreater(len(under), 3)  # the west end lies below the level picked
        lake = terrain.LakeArea("pond", w.natural(-12, 0), (-30, -10, 30, 10))
        ((stream, name, metres, end),) = terrain.streams_into_lakes(w, [lake])
        self.assertEqual((stream, name, end), ("brook", "pond", (-20, 0)))
        self.assertGreater(metres, terrain.STREAM_INTO_LAKE_M)
        far = terrain.LakeArea("far", lake.level, (100, 100, 120, 120))  # its box covers none of the stream
        self.assertEqual(terrain.streams_into_lakes(w, [far]), [])

    def test_land_cover_keeps_out_and_reeds_line_it(self):
        sec = Section(name="a", theme="countryside", walk=[(-24, 20), (24, 20)],
                      streams=[brook(points=((24, 0), (-24, 0)), width=3)])
        w = bumpy(terrain.streams_for(sec, (0, 0)))
        tile = terrain.sample_tile(w, (0, 0))
        out = cover.scatter(sec, {}, {"grass_tuft_01", "reeds_01"}, ground=tile.at,
                            water=lambda x, z: terrain.stream_level(w.beds, x, z))
        for x, z, *_ in out["grass_tuft_01"]:
            level = w.stream_level(x, z)
            self.assertTrue(level is None or tile.at(x, z) >= level)
        self.assertGreater(len(out.get("reeds_01", [])), 3)
        self.assertTrue(all(abs(z) < 6 for _, z, *_ in out["reeds_01"]))


if __name__ == "__main__":
    unittest.main()
