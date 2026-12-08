"""Roughness and metallic for the baked ORM texture (blender/clean_asset.py).

Image-to-3D (TRELLIS.2) guesses a metallic map that is often nonsense: fur, grass, wood and stone come back
mostly metallic (squirrel_01 0.97, a grass tuft 0.85, the jetty 0.87), and some surfaces nearly mirror-smooth
(sheep_01's roughness 0.02). Metal takes no diffuse light, so those surfaces go black wherever the sun is behind
them. So an asset is matte unless its manifest says `metal: true`: metallic 0, roughness at least
MIN_ROUGHNESS. A metal asset keeps the model's maps as they are.

Pure numpy, unit-tested outside Blender (tests/test_surface.py).
"""
from __future__ import annotations

import numpy as np

MIN_ROUGHNESS = 0.45  # nothing in the world but metal, glass and water is shinier than this


def surface(roughness: np.ndarray, metallic: np.ndarray, metal: bool) -> tuple[np.ndarray, np.ndarray]:
    """(roughness, metallic) to bake into the ORM texture, from the model's own maps."""
    if metal:
        return roughness, metallic
    return np.maximum(roughness, MIN_ROUGHNESS), np.zeros_like(metallic)
