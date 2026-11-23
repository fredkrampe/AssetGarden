"""The generated stress section for `ag bench`: dense, repeatable, and clear of its path and the tile edge."""
import unittest

from assetgarden import bench, sections
from assetgarden.sections import HALF


class StressSection(unittest.TestCase):
    def test_same_seed_same_woods(self):
        self.assertEqual(bench.stress_section().props, bench.stress_section().props)

    def test_dense_and_mixed(self):
        s = bench.stress_section()
        self.assertGreater(len(s.props), 400)
        ids = {p.id for p in s.props}
        self.assertTrue({"tree_fir_01", "fern_01", "boulder_01"} <= ids)
        self.assertGreater(len(bench.stress_section(scale=2).props), len(s.props))

    def test_inside_the_tile_and_off_the_path(self):
        s = bench.stress_section()
        self.assertEqual(s.problems(), [])
        for p in s.props:
            self.assertLess(max(abs(p.x), abs(p.z)), HALF)
        # the path's middle segment runs from (-10, -3) to (6, 4): nothing stands on it
        for t in (0.0, 0.25, 0.5, 0.75, 1.0):
            x, z = -10 + 16 * t, -3 + 7 * t
            for p in s.props:
                self.assertGreater(((p.x - x) ** 2 + (p.z - z) ** 2) ** 0.5, bench.PATH_HALF_W)

    def test_builds_a_scene(self):
        text = sections.build_tscn(bench.stress_section(scale=0.1))
        self.assertIn('section_name = "bench_woods"', text)
        self.assertIn('[node name="WalkPath" type="Path3D" parent="."]', text)


if __name__ == "__main__":
    unittest.main()
