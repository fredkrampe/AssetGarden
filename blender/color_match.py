"""Colour match: shift a baked albedo's colour towards the concept image it was meshed from.

Image-to-3D (TRELLIS.2) returns textures paler than its input image: about half the saturation, and lighter
(a red squirrel comes out grey-pink). This moves the texture's colour statistics towards the concept's,
in CIE Lab, keeping the texture's own pattern:
  * a and b (the colour): mean and spread both matched (Reinhard transfer), so washed-out colour regains
    its strength and hue;
  * L (lightness): only the mean is matched, so the texture keeps its own light and dark detail.
`strength` blends between the original (0) and the full match (1). Spread ratios are clamped, so a
near-grey texture is not blown up into noise.

Pure numpy, unit-tested outside Blender (tests/test_color_match.py). Pixels are sRGB-encoded floats 0..1,
rows of [r, g, b] or [r, g, b, a].
"""
from __future__ import annotations

import numpy as np

MAX_SPREAD_RATIO = 3.0   # a/b spread may grow at most 3x (and shrink at most to a third)
_WHITE = np.array([0.95047, 1.0, 1.08883])
_M = np.array([[0.4124564, 0.3575761, 0.1804375],
               [0.2126729, 0.7151522, 0.0721750],
               [0.0193339, 0.1191920, 0.9503041]])


def srgb_to_lab(rgb: np.ndarray) -> np.ndarray:
    rgb = np.clip(rgb, 0, 1)
    lin = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
    xyz = lin @ _M.T / _WHITE
    f = np.where(xyz > (6 / 29) ** 3, np.cbrt(xyz), xyz / (3 * (6 / 29) ** 2) + 4 / 29)
    return np.stack([116 * f[:, 1] - 16, 500 * (f[:, 0] - f[:, 1]), 200 * (f[:, 1] - f[:, 2])], axis=1)


def lab_to_srgb(lab: np.ndarray) -> np.ndarray:
    fy = (lab[:, 0] + 16) / 116
    f = np.stack([fy + lab[:, 1] / 500, fy, fy - lab[:, 2] / 200], axis=1)
    xyz = np.where(f > 6 / 29, f ** 3, 3 * (6 / 29) ** 2 * (f - 4 / 29)) * _WHITE
    lin = np.clip(xyz @ np.linalg.inv(_M).T, 0, 1)
    return np.where(lin <= 0.0031308, lin * 12.92, 1.055 * lin ** (1 / 2.4) - 0.055)


def lab_stats(rgb: np.ndarray) -> dict:
    """Mean and spread of L, a, b for rows of sRGB colour (the pixels to match from or to)."""
    lab = srgb_to_lab(np.asarray(rgb, dtype=np.float64)[:, :3])
    return {"mean": lab.mean(axis=0).tolist(), "std": lab.std(axis=0).tolist()}


def used_texels(px: np.ndarray) -> np.ndarray:
    """Texels a bake wrote: anything but the cleared black background."""
    return px[:, :3].sum(axis=1) > 0.02


def match(px: np.ndarray, target: dict, strength: float = 1.0, mask: np.ndarray | None = None) -> np.ndarray:
    """px with its masked texels' colour moved towards `target` (lab_stats of the concept). Unmasked texels
    and any alpha channel are left as they are. Returns a new float32 array."""
    px = np.asarray(px, dtype=np.float32)
    out = px.copy()
    mask = used_texels(px) if mask is None else mask
    if strength <= 0 or not mask.any():
        return out
    lab = srgb_to_lab(px[mask, :3].astype(np.float64))
    mean, std = lab.mean(axis=0), lab.std(axis=0)
    t_mean, t_std = np.asarray(target["mean"]), np.asarray(target["std"])
    new = lab.copy()
    new[:, 0] = lab[:, 0] - mean[0] + t_mean[0]
    for c in (1, 2):
        ratio = np.clip(t_std[c] / max(std[c], 1e-6), 1 / MAX_SPREAD_RATIO, MAX_SPREAD_RATIO)
        new[:, c] = (lab[:, c] - mean[c]) * ratio + t_mean[c]
    new = lab + (new - lab) * min(strength, 1.0)
    out[mask, :3] = lab_to_srgb(new).astype(np.float32)
    return out
