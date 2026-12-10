"""Ground cover: grass tufts and wildflowers scattered over a section by its theme, so nobody places
them by hand. They are not in the section's YAML: `sections.build_tscn` scatters them each time it builds
the scene, seeded by the section's name, so the same section always gets the same cover. In Godot they are
drawn as MultiMeshes (godot/world/ground_cover.gd), a few thousand instances in a handful of draw calls.

Cover keeps off roads and paths, hedges, walls and fences, buildings, and out from under the props, gathers into clearings (grass needs light),
wildflowers grow in drifts rather than evenly, and taller plants (cow parsley, foxgloves) line the verges of
the roads and paths and grow at the foot of hedges, walls and fences. Wherever a lake reaches into a section, whatever its theme,
reeds grow along the edge of the water and water lilies float on the deeper water (WATER_MIX), except in the
sea (a lake with `salt: true`); the other cover stays out of the water.
"""
from __future__ import annotations

import math
import random
import zlib
from functools import lru_cache

from .sections import BOUNDARY_KINDS

HALF = 24.0

# theme -> (asset id, instances per square metre, how it spreads). Spreads:
#   "open":   thicker away from trees (grass in the clearings and along the track, thin under the canopy)
#   "drifts": in a few patches a few metres across
#   "verge":  in loose groups along the roads and paths and the boundaries (hedges, walls, fences), within
#             VERGE_M of their edge; the density is per square metre of that strip, not of the whole tile
MIXES: dict[str, list[tuple[str, float, str]]] = {
    "woods": [
        ("grass_tuft_01", 1.0, "open"),
        ("grass_tuft_02", 0.3, "open"),
        ("flowers_wild_01", 0.06, "drifts"),
        ("flowers_foxglove_01", 0.2, "verge"),
    ],
    "mystic": [  # listed first ("mystic, woods"): thin grass, ferns, glowing toadstools and flowers
        ("grass_tuft_02", 0.35, "open"),
        ("fern_01", 0.16, "drifts"),
        ("mushrooms_glow_01", 0.03, "drifts"),
        ("flower_glow_01", 0.012, "drifts"),
        ("flowers_foxglove_01", 0.10, "verge"),
    ],
    "countryside": [  # fields, verges, the village's corners
        ("grass_tuft_01", 0.35, "open"),
        ("grass_tuft_02", 0.25, "open"),
        ("flowers_meadow_01", 0.08, "drifts"),
        ("flowers_daisy_01", 0.08, "drifts"),
        ("flowers_clover_01", 0.10, "drifts"),
        ("flowers_poppy_01", 0.05, "drifts"),
        ("flowers_parsley_01", 0.12, "verge"),
    ],
    "moor": [  # listed first ("moor, countryside"): open wild hill, no meadow flowers
        ("grass_tuft_02", 0.4, "open"),
        ("grass_tuft_01", 0.12, "open"),
        ("heather_01", 0.16, "drifts"),
        ("fern_01", 0.05, "drifts"),
        ("cotton_grass_01", 0.05, "drifts"),
    ],
}
# by water depth (metres below the surface; negative = above it), in any section a lake reaches into:
#   "shore": the shallows and the wet margin; "water": floating on deeper water
WATER_MIX: list[tuple[str, float, str]] = [
    ("reeds_01", 0.12, "shore"),
    ("water_lily_01", 0.25, "water"),
]
SHORE_DEPTH_M = (-0.15, 0.45)
MID_STREAM_DEPTH_M = 0.55  # the depth a stream's middle passes for (sections.build_tscn): no reeds, no lilies
LILY_DEPTH_M = (0.6, 3.0)
DRY_M = 0.1           # land cover keeps this far above the water
ROAD_MARGIN_M = 0.3   # keep this far off a road's edge...
WALL_MARGIN_M = 0.3   # ...and a building's walls
MAX_CLEAR_M = 1.2     # props keep cover off out to half their size; a tree only this far (its trunk, not its crown)
TREE_SHADE_M = 4.0    # "open" cover thins within this distance of a tree
DRIFT_R_M = 2.5       # spread of a wildflower drift
REED_CLUMP_M = 1.2    # spread of a clump of reeds
VERGE_M = 2.5         # verge plants grow out to this far beyond a road's edge...
VERGE_GROUP_M = 1.5   # ...in groups spread this far along it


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


def scatter(section, sizes: dict[str, float] | None = None, available: set[str] | None = None,
            ground=None, water=None, salt=None) -> dict[str, list[tuple[float, float, float, float, float]]]:
    """{asset id: [(x, z, turn, scale, lift), ...]} for the section's theme and its water; {} if none.
    `lift` raises an instance above the ground (lilies float at the surface). `ground(x, z)` and `water(x, z)`
    (the water level there, or None) are in the section's frame; without them the section is flat and dry.
    `salt(x, z)` is true where that water is the sea: no reeds or lilies there.
    Only assets in `available` (default: those imported into Godot) are scattered."""
    available = imported() if available is None else available
    ground = ground or (lambda x, z: 0.0)
    water = water or (lambda x, z: None)
    salt = salt or (lambda x, z: False)

    def depth(x: float, z: float) -> float | None:
        lv = water(x, z)
        return None if lv is None else lv - ground(x, z)

    wet_tile = any((d := depth(x, z)) is not None and d > SHORE_DEPTH_M[0]
                   for x in range(-24, 25, 4) for z in range(-24, 25, 4))
    mix = [m for m in mix_for(section.theme) + (WATER_MIX if wet_tile else []) if m[0] in available]
    if not mix:
        return {}
    sizes = asset_sizes() if sizes is None else sizes
    rnd = random.Random(zlib.crc32(section.name.encode()))
    roads = [(s.width / 2 + ROAD_MARGIN_M, list(zip(s.points, s.points[1:]))) for s in section.surfaces]
    roads += [(BOUNDARY_KINDS[b.kind][2] / 2 + ROAD_MARGIN_M, list(zip(b.points, b.points[1:])))
              for b in section.boundaries]
    verges = [(a, b, hw, math.dist(a, b)) for hw, segs in roads for a, b in segs if a != b]
    verge_len = sum(v[3] for v in verges)
    clear = [(p.x, p.z, sizes.get(p.id, 1.0) * p.scale / 2) for p in section.props]
    clear = [(x, z, min(r, MAX_CLEAR_M) if p.id.startswith("tree_") else r) for (x, z, r), p in zip(clear, section.props)]
    trees = [(p.x, p.z) for p in section.props if p.id.startswith("tree_")]
    houses = []  # (x, z, cos, sin, half width, half depth), turned like sections._xform
    for b in section.buildings:
        r = math.radians(b.turn)
        houses.append((b.at[0], b.at[1], math.cos(r), math.sin(r),
                       b.size[0] / 2 + WALL_MARGIN_M, b.size[2] / 2 + WALL_MARGIN_M))

    # a coarse grid of the props, so each candidate checks only its neighbours
    cell = max([2 * MAX_CLEAR_M] + [2 * r for _, _, r in clear])
    grid: dict[tuple[int, int], list] = {}
    for c in clear:
        grid.setdefault((int(c[0] // cell), int(c[1] // cell)), []).append(c)

    def free(x: float, z: float) -> bool:
        for bx, bz, c, s_, hw, hd in houses:
            dx, dz = x - bx, z - bz
            if abs(dx * c - dz * s_) < hw and abs(dx * s_ + dz * c) < hd:
                return False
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
    out: dict[str, list[tuple[float, float, float, float, float]]] = {}
    for asset_id, per_m2, spread in mix:
        if spread == "verge":
            if not verges:
                continue
            want = round(per_m2 * verge_len * 2 * (VERGE_M - ROAD_MARGIN_M))
            # group centres: (segment, distance along it, side), placed by length so long roads get more
            centres = []
            for _ in range(max(1, want // 6)):
                r = rnd.uniform(0, verge_len)
                for v in verges:
                    if r <= v[3]:
                        break
                    r -= v[3]
                centres.append((v, r, rnd.choice((-1, 1))))
        else:
            want = round(per_m2 * area)
        pts: list[tuple[float, float, float, float, float]] = []
        if spread == "drifts":
            centres = [(rnd.uniform(-HALF, HALF), rnd.uniform(-HALF, HALF)) for _ in range(max(1, want // 12))]
        if spread == "shore":  # reeds in clumps along the edge, gaps between them to see the water through
            band = [(x, z) for x, z in ((rnd.uniform(-HALF, HALF), rnd.uniform(-HALF, HALF)) for _ in range(4000))
                    if (d := depth(x, z)) is not None and SHORE_DEPTH_M[0] <= d <= SHORE_DEPTH_M[1]
                    and not salt(x, z)]
            centres = band[:max(1, want // 25)]
        for _ in range(want):
            if spread == "shore" and centres:
                cx, cz = rnd.choice(centres)
                x, z = rnd.gauss(cx, REED_CLUMP_M), rnd.gauss(cz, REED_CLUMP_M)
            elif spread == "drifts":
                cx, cz = rnd.choice(centres)
                x, z = rnd.gauss(cx, DRIFT_R_M), rnd.gauss(cz, DRIFT_R_M)
            elif spread == "verge":
                ((ax, az), (bx, bz), hw, L), along, side = rnd.choice(centres)
                t = min(1.0, max(0.0, (along + rnd.gauss(0, VERGE_GROUP_M)) / L))
                off = side * (hw + rnd.uniform(0.0, VERGE_M - ROAD_MARGIN_M))
                ux, uz = (bx - ax) / L, (bz - az) / L
                x, z = ax + (bx - ax) * t - uz * off, az + (bz - az) * t + ux * off
            else:  # "open", "shore", "water"
                x, z = rnd.uniform(-HALF, HALF), rnd.uniform(-HALF, HALF)
            if max(abs(x), abs(z)) > HALF - 0.05 or not free(x, z):  # inside the tile, also once rounded
                continue
            d = depth(x, z)
            lift = 0.0
            if spread == "shore":
                if d is None or not SHORE_DEPTH_M[0] <= d <= SHORE_DEPTH_M[1] or salt(x, z):
                    continue
            elif spread == "water":
                if d is None or not LILY_DEPTH_M[0] <= d <= LILY_DEPTH_M[1] or salt(x, z):
                    continue
                lift = d
            elif d is not None and d > -DRY_M:
                continue  # land cover stays out of the water
            if spread == "open" and rnd.random() > openness(x, z):
                continue
            pts.append((round(x, 2), round(z, 2), round(rnd.uniform(-180, 180), 1), round(rnd.uniform(0.8, 1.25), 2),
                        round(lift, 3)))
        out[asset_id] = pts
    return out
