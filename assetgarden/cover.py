"""Ground cover: grass tufts and wildflowers scattered over a section by its theme, so nobody places
them by hand. They are not in the section's YAML: `sections.build_tscn` scatters them each time it builds
the scene, seeded by the section's name, so the same section always gets the same cover. In Godot they are
drawn as MultiMeshes (godot/world/ground_cover.gd), a few thousand instances in a handful of draw calls.

Cover keeps off roads and paths and out from under the props, gathers into clearings (grass needs light),
and wildflowers grow in drifts rather than evenly.
"""
from __future__ import annotations

import math
import random
import zlib
from functools import lru_cache

HALF = 24.0

# theme -> (asset id, instances per square metre, how it spreads). Spreads:
#   "open":   thicker away from trees (grass in the clearings and along the track, thin under the canopy)
#   "drifts": in a few patches a few metres across
MIXES: dict[str, list[tuple[str, float, str]]] = {
    "woods": [
        ("grass_tuft_01", 1.0, "open"),
        ("grass_tuft_02", 0.3, "open"),
        ("flowers_wild_01", 0.06, "drifts"),
    ],
}
ROAD_MARGIN_M = 0.3   # keep this far off a road's edge
MAX_CLEAR_M = 1.2     # props keep cover off out to half their size, at most this (a tree keeps it off its trunk)
TREE_SHADE_M = 4.0    # "open" cover thins within this distance of a tree
DRIFT_R_M = 2.5       # spread of a wildflower drift


@lru_cache(maxsize=1)
def asset_sizes() -> dict[str, float]:
    """size_m of every asset in assets/*.yaml."""
    from .manifest import load_assets
    return {a["id"]: float(a["size_m"]) for a in load_assets()}


def imported() -> set[str]:
    """Asset ids with a GLB in the Godot project; cover that is not imported yet is left out."""
    from .manifest import ROOT
    return {f.stem for f in (ROOT / "godot" / "assets").glob("*.glb")}


def mix_for(theme: str) -> list[tuple[str, float, str]]:
    """The cover mix of the first theme listed that has one ("woods, countryside" -> woods)."""
    for t in (t.strip() for t in theme.split(",")):
        if t in MIXES:
            return MIXES[t]
    return []


def _seg_dist(x: float, z: float, a, b) -> float:
    (ax, az), (bx, bz) = a, b
    dx, dz = bx - ax, bz - az
    L2 = dx * dx + dz * dz
    t = 0.0 if L2 == 0 else max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / L2))
    return math.hypot(x - ax - t * dx, z - az - t * dz)


def scatter(section, sizes: dict[str, float] | None = None,
            available: set[str] | None = None) -> dict[str, list[tuple[float, float, float, float]]]:
    """{asset id: [(x, z, turn, scale), ...]} for the section's theme; {} if the theme has no cover.
    Only assets in `available` (default: those imported into Godot) are scattered."""
    available = imported() if available is None else available
    mix = [m for m in mix_for(section.theme) if m[0] in available]
    if not mix:
        return {}
    sizes = asset_sizes() if sizes is None else sizes
    rnd = random.Random(zlib.crc32(section.name.encode()))
    roads = [(s.width / 2 + ROAD_MARGIN_M, list(zip(s.points, s.points[1:]))) for s in section.surfaces]
    clear = [(p.x, p.z, min(sizes.get(p.id, 1.0) * p.scale / 2, MAX_CLEAR_M)) for p in section.props]
    trees = [(p.x, p.z) for p in section.props if p.id.startswith("tree_")]

    # a coarse grid of the props, so each candidate checks only its neighbours
    cell = 2 * MAX_CLEAR_M
    grid: dict[tuple[int, int], list] = {}
    for c in clear:
        grid.setdefault((int(c[0] // cell), int(c[1] // cell)), []).append(c)

    def free(x: float, z: float) -> bool:
        for hw, segs in roads:
            if any(_seg_dist(x, z, a, b) < hw for a, b in segs):
                return False
        gx, gz = int(x // cell), int(z // cell)
        for i in (gx - 1, gx, gx + 1):
            for j in (gz - 1, gz, gz + 1):
                for px, pz, r in grid.get((i, j), ()):
                    if (x - px) ** 2 + (z - pz) ** 2 < r * r:
                        return False
        return True

    def openness(x: float, z: float) -> float:
        d = min((math.hypot(x - tx, z - tz) for tx, tz in trees), default=math.inf)
        return 0.25 + 0.75 * min(1.0, d / TREE_SHADE_M)

    area = (2 * HALF) ** 2
    out: dict[str, list[tuple[float, float, float, float]]] = {}
    for asset_id, per_m2, spread in mix:
        want = round(per_m2 * area)
        pts: list[tuple[float, float, float, float]] = []
        if spread == "drifts":
            centres = [(rnd.uniform(-HALF, HALF), rnd.uniform(-HALF, HALF)) for _ in range(max(1, want // 12))]
        for _ in range(want):
            if spread == "drifts":
                cx, cz = rnd.choice(centres)
                x, z = rnd.gauss(cx, DRIFT_R_M), rnd.gauss(cz, DRIFT_R_M)
            else:  # "open"
                x, z = rnd.uniform(-HALF, HALF), rnd.uniform(-HALF, HALF)
            if max(abs(x), abs(z)) > HALF - 0.05 or not free(x, z):  # inside the tile, also once rounded
                continue
            if spread == "open" and rnd.random() > openness(x, z):
                continue
            pts.append((round(x, 2), round(z, 2), round(rnd.uniform(-180, 180), 1), round(rnd.uniform(0.8, 1.25), 2)))
        out[asset_id] = pts
    return out
