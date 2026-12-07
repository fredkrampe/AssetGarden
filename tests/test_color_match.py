"""Colour match (blender/color_match.py) and its manifest field and hash tier.

Run from the project root:  uv run python -m unittest discover -s tests -v
"""
from __future__ import annotations

import sys
import unittest
from pathlib import Path

import numpy as np
import pydantic

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "blender"))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import color_match as cm  # noqa: E402
from test_hashes import GOLDEN, hashes, single  # noqa: E402
from assetgarden.manifest import Asset, ColorMatchRule  # noqa: E402


def fur(base, n=4000, seed=1) -> np.ndarray:
    """A noisy patch of one colour, as rgba rows."""
    rng = np.random.default_rng(seed)
    rgb = np.clip(np.asarray(base) + rng.normal(0, 0.04, (n, 3)), 0, 1)
    return np.hstack([rgb, np.ones((n, 1))]).astype(np.float32)


RED = (0.62, 0.30, 0.16)        # the concept's red squirrel
PALE = (0.70, 0.60, 0.53)       # what image-to-3D made of it


class Lab(unittest.TestCase):
    def test_round_trip(self):
        rgb = np.random.default_rng(0).random((500, 3))
        self.assertLess(np.abs(cm.lab_to_srgb(cm.srgb_to_lab(rgb)) - rgb).max(), 1e-6)

    def test_known_values(self):
        lab = cm.srgb_to_lab(np.array([[1.0, 1.0, 1.0], [0.0, 0.0, 0.0], [1.0, 0.0, 0.0]]))
        np.testing.assert_allclose(lab[0], [100, 0, 0], atol=0.01)
        np.testing.assert_allclose(lab[1], [0, 0, 0], atol=0.01)
        np.testing.assert_allclose(lab[2], [53.24, 80.09, 67.20], atol=0.05)


class Match(unittest.TestCase):
    def test_pale_texture_takes_the_concepts_colour(self):
        target = cm.lab_stats(fur(RED, seed=2))
        out = cm.match(fur(PALE), target)
        got = cm.lab_stats(out)
        np.testing.assert_allclose(got["mean"], target["mean"], atol=1.0)
        np.testing.assert_allclose(np.asarray(out[:, :3]).mean(axis=0), RED, atol=0.02)

    def test_lightness_detail_is_kept(self):
        """Only L's mean moves: the texture's own light and dark spread stays."""
        src = fur(PALE)
        before = cm.lab_stats(src)["std"][0]
        after = cm.lab_stats(cm.match(src, cm.lab_stats(fur((0.3, 0.3, 0.3), seed=3))))["std"][0]
        self.assertAlmostEqual(after, before, delta=0.3)

    def test_strength_blends(self):
        src, target = fur(PALE), cm.lab_stats(fur(RED, seed=2))
        np.testing.assert_array_equal(cm.match(src, target, 0.0), src)
        half = cm.lab_stats(cm.match(src, target, 0.5))["mean"]
        mid = (np.asarray(cm.lab_stats(src)["mean"]) + np.asarray(target["mean"])) / 2
        np.testing.assert_allclose(half, mid, atol=1.5)

    def test_background_and_alpha_are_left_alone(self):
        px = np.vstack([fur(PALE, n=100), np.zeros((50, 4), np.float32)])
        px[:, 3] = 0.25
        out = cm.match(px, cm.lab_stats(fur(RED)))
        np.testing.assert_array_equal(out[100:], px[100:])
        np.testing.assert_array_equal(out[:, 3], px[:, 3])

    def test_grey_texture_is_not_blown_into_noise(self):
        grey = fur((0.5, 0.5, 0.5))
        grey[:, :3] = grey[:, :1]          # exactly grey: no a/b spread at all
        out = cm.match(grey, cm.lab_stats(fur(RED)))
        self.assertTrue(np.isfinite(out).all())
        self.assertLess(cm.lab_stats(out)["std"][1], 1e-3)


class Manifest(unittest.TestCase):
    def test_field(self):
        a = Asset(id="sq", category="prop_small", prompt="x", size_m=0.4, color_match={})
        self.assertEqual(a.color_match.strength, 1.0)
        with self.assertRaises(pydantic.ValidationError):
            Asset(id="sq", category="prop_small", prompt="x", size_m=0.4, color_match={"strength": 2})
        with self.assertRaises(pydantic.ValidationError):
            Asset(id="sq", category="prop_small", prompt="x", size_m=0.4, color_match={"strenght": 1})

    def test_only_reruns_clean(self):
        plain = hashes(single())
        self.assertEqual(plain, GOLDEN["single"])   # unset: no hash moves
        on = hashes(single().model_copy(update={"color_match": ColorMatchRule()}))
        self.assertEqual(on["concept"], plain["concept"])
        self.assertEqual(on["mesh"], plain["mesh"])
        self.assertNotEqual(on["clean"], plain["clean"])


if __name__ == "__main__":
    unittest.main()
