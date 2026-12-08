"""Matte surfaces (blender/surface.py) and the `metal` manifest field.

Run from the project root:  uv run python -m unittest discover -s tests -v
"""
from __future__ import annotations

import sys
import unittest
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "blender"))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import surface  # noqa: E402
from test_hashes import GOLDEN, hashes, single  # noqa: E402
from assetgarden.manifest import Asset, Part  # noqa: E402


class Surface(unittest.TestCase):
    def test_fur_called_metal_is_made_matte(self):
        rough = np.array([0.02, 0.3, 0.9], np.float32)
        metal = np.array([0.97, 0.5, 0.1], np.float32)
        r, m = surface.surface(rough, metal, metal=False)
        np.testing.assert_array_equal(m, [0, 0, 0])
        np.testing.assert_allclose(r, [surface.MIN_ROUGHNESS, surface.MIN_ROUGHNESS, 0.9])

    def test_metal_keeps_its_maps(self):
        rough = np.array([0.2, 0.35], np.float32)
        metal = np.array([0.9, 0.8], np.float32)
        r, m = surface.surface(rough, metal, metal=True)
        np.testing.assert_array_equal(r, rough)
        np.testing.assert_array_equal(m, metal)


class Manifest(unittest.TestCase):
    def test_default_is_matte_and_moves_no_hash(self):
        self.assertFalse(single().metal)
        self.assertEqual(hashes(single()), GOLDEN["single"])

    def test_metal_only_reruns_clean(self):
        plain, metal = hashes(single()), hashes(single().model_copy(update={"metal": True}))
        self.assertEqual((metal["concept"], metal["mesh"]), (plain["concept"], plain["mesh"]))
        self.assertNotEqual(metal["clean"], plain["clean"])

    def test_parts_inherit_it(self):
        a = Asset(id="lamp", category="prop_large", prompt="x", size_m=3, metal=True,
                  parts=[Part(name="post", kind="mesh", category="prop_large", size_m=3, prompt="post")])
        self.assertTrue(all(p.metal for p in a.part_assets()))


if __name__ == "__main__":
    unittest.main()
