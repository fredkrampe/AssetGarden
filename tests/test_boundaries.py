import math
import unittest

from assetgarden import cover, sections
from assetgarden.sections import GATE_ASSET, GATE_M, Boundary, Section


def field(**kw) -> Section:
    base = dict(name="test_field", theme="countryside", walk=[(-24, 0), (24, 0)],
                boundaries=[Boundary(name="hedge", kind="hedge", points=[(-10, 5), (10, 5), (10, 20)], gates=[25])])
    base.update(kw)
    return Section(**base)


class BoundaryLayoutTest(unittest.TestCase):
    def test_segments_fill_each_leg(self):
        pieces = sections.boundary_pieces(Boundary(name="w", kind="wall", points=[(0, 0), (10, 0)]))
        self.assertEqual(len(pieces), 5)  # 2 m segments, overlapping 2 cm at each end
        for k, (asset, x, z, turn, stretch, height) in enumerate(pieces):
            self.assertEqual(asset, "wall_stone_01")
            self.assertAlmostEqual(x, 1 + 2 * k)
            self.assertAlmostEqual(z, 0)
            self.assertAlmostEqual(turn, 0)  # its own x already runs east
            self.assertAlmostEqual(stretch, 2 / 1.96)
            self.assertEqual(height, 1.0)

    def test_turned_along_the_line_and_stretched_to_fit(self):
        pieces = sections.boundary_pieces(Boundary(name="f", kind="fence", points=[(0, 0), (0, 10.5)]))
        self.assertEqual(len(pieces), 5)  # 10.5 m of fence, posts 2 m apart: five bays of 2.1 m
        for _, x, z, turn, stretch, _ in pieces:
            r = math.radians(turn)
            self.assertAlmostEqual(math.cos(r), 0, places=6)  # own x -> (cos t, -sin t) = south (0, 1)
            self.assertAlmostEqual(-math.sin(r), 1, places=6)
            self.assertAlmostEqual(stretch, 2.1 / 2.0)

    def test_fence_posts_meet(self):
        kind = sections.BOUNDARY_KINDS["fence"]
        b = Boundary(name="f", kind="fence", points=[(0, 0), (20, 0)], gates=[10])
        posts = []
        for asset, x, _, _, stretch, _ in sections.boundary_pieces(b):
            if asset == GATE_ASSET:
                posts += [x - sections.GATE_POST_M, x + sections.GATE_POST_M]
            else:
                off = (kind.length / 2 - kind.join) * stretch
                posts += [x - off, x + off]
        posts.sort()
        # the line's two ends, then each post shared by two pieces (segment/segment or segment/gate)
        self.assertAlmostEqual(posts[0], 0)
        self.assertAlmostEqual(posts[-1], 20)
        inner = posts[1:-1]
        for a, c in zip(inner[::2], inner[1::2]):
            self.assertAlmostEqual(a, c)

    def test_hedge_varies_along(self):
        pieces = sections.boundary_pieces(Boundary(name="h", kind="hedge", points=[(0, 0), (12, 0)]))
        self.assertEqual({round(p[3]) % 360 for p in pieces}, {0, 180})
        self.assertGreater(len({p[5] for p in pieces}), 1)

    def test_gate_leaves_a_gap(self):
        b = Boundary(name="h", kind="hedge", points=[(0, 0), (20, 0)], gates=[10])
        pieces = sections.boundary_pieces(b)
        gates = [p for p in pieces if p[0] == GATE_ASSET]
        self.assertEqual(len(gates), 1)
        self.assertAlmostEqual(gates[0][1], 10)
        for asset, x, _, _, stretch, _ in pieces:
            if asset != GATE_ASSET:
                half = sections.BOUNDARY_KINDS["hedge"].length * stretch / 2
                self.assertTrue(x + half <= 10 - GATE_M / 2 + 0.1 or x - half >= 10 + GATE_M / 2 - 0.1, x)

    def test_gate_that_does_not_fit_is_a_problem(self):
        sec = field(boundaries=[Boundary(name="h", points=[(0, 0), (4, 0)], gates=[1])])
        self.assertTrue(any("gate" in p for p in sec.problems()))
        self.assertFalse(any("gate" in p for p in field().problems()))

    def test_walk_through_a_boundary_is_a_problem(self):
        wall = Boundary(name="w", kind="wall", points=[(0, -10), (0, 10)])
        probs = [p for p in field(boundaries=[wall]).problems() if "crosses boundary" in p]
        self.assertEqual(len(probs), 1)
        self.assertIn("[0.0, 0.0]", probs[0])

    def test_walk_through_a_gate_is_a_problem(self):
        # gates are closed and solid: the walker cannot go through one either
        wall = Boundary(name="w", kind="wall", points=[(0, -10), (0, 10)], gates=[10])
        probs = [p for p in field(boundaries=[wall]).problems() if "crosses boundary" in p]
        self.assertEqual(len(probs), 1)
        self.assertIn("closed gate at 10 m", probs[0])

    def test_walk_through_a_gap_is_fine(self):
        walls = [Boundary(name="n", kind="wall", points=[(0, -10), (0, -1.3)]),
                 Boundary(name="s", kind="wall", points=[(0, 1.3), (0, 10)])]
        extra = field(boundaries=walls, walks=[[(-5, -20), (-5, 20)]])
        self.assertFalse(any("crosses boundary" in p for p in extra.problems()))
        self.assertFalse(any("crosses boundary" in p for p in field().problems()))


class BoundaryFileAndSceneTest(unittest.TestCase):
    def test_yaml_round_trip(self):
        sec = field()
        text = sections.dump(sec)
        self.assertIn("boundaries:", text)
        self.assertIn("gates: [25]", text)
        import yaml
        self.assertEqual(Section(**yaml.safe_load(text)).boundaries, sec.boundaries)
        self.assertNotIn("boundaries", sections.dump(field(boundaries=[])))

    def test_scene_lays_the_pieces(self):
        text = sections.build_tscn(field(), sizes={})
        self.assertIn('[node name="Boundaries"', text)
        self.assertIn('id="a_hedge_01"', text)
        self.assertIn('id="a_gate_field_01"', text)
        self.assertIn('[node name="HedgeGate1" parent="Boundaries"', text)
        self.assertEqual(field().asset_ids(), {"hedge_01", GATE_ASSET})

    def test_cover_keeps_off_and_lines_the_foot(self):
        avail = {"grass_tuft_01", "flowers_parsley_01"}
        sec = field(boundaries=[Boundary(name="h", kind="hedge", points=[(-24, 10), (24, 10)])])
        out = cover.scatter(sec, {}, avail)
        half = sections.BOUNDARY_KINDS["hedge"][2] / 2 + cover.ROAD_MARGIN_M
        for x, z, *_ in out["grass_tuft_01"] + out["flowers_parsley_01"]:
            self.assertGreaterEqual(abs(z - 10), half - 1e-6)
        self.assertTrue(all(abs(z - 10) <= half + cover.VERGE_M for _, z, *_ in out["flowers_parsley_01"]))
        self.assertGreater(len(out["flowers_parsley_01"]), 5)


if __name__ == "__main__":
    unittest.main()
