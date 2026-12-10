"""Terrain: the height of the ground everywhere in the world, so sections can have hills (and, later, mountain
tops and valley lakes).

There is one height function for the whole world, in Godot's world frame (x east, z south, metres). Each
section samples it, and neighbouring tiles therefore always meet without a step. It is made of:

- **Tile heights** from world.yaml's `terrain.heights`: the ground height at the centre of a grid cell, with or
  without a section on it. Cells not listed take `terrain.base`. A smooth (Catmull-Rom) surface passes through
  every cell centre, so a high cell is a hilltop and a low one a valley.
- **Relief**: rolling bumps a few metres high, on top everywhere. `terrain.relief` sets how high; a cell can
  set its own (a flat village green, rugged hills), blended smoothly between cells.
- **Levelling**: roads and paths are level across their width (they still climb and fall along their length),
  and each building stands on a level plot. The ground eases back to the hills over a few metres.
  Roads of the neighbouring tiles are levelled too, so the levelling matches across tile edges.

- **Lakes** (`terrain.lakes`): a water level and a cell in the basin. The water fills the hollow round that cell
  up to the level (found by flooding outward on a 2 m grid); it must be enclosed by higher ground, or the
  lake would spill and `ag world` says so.

`ag world` samples the function on a 1 m grid for each section (sections.build_tscn puts it in the scene:
the ground mesh, the collision floor and the props all follow it) and on a coarse grid for the hills beyond
the built world (world.json). Conventions: docs/sections.md.
"""
from __future__ import annotations

import math
from dataclasses import dataclass, field

from pydantic import BaseModel, Field, field_validator

TILE_M = 48.0
HALF = TILE_M / 2
GRID_STEP_M = 0.5                      # section height grid: one sample every half metre (fine enough for a
                                       # stream's banks)...
GRID_N = int(TILE_M / GRID_STEP_M) + 1  # ...97 x 97 per tile, edges included (shared with the neighbours)
RELIEF_WAVE_M = 42.0                   # size of the rolling bumps
ROAD_SHOULDER_M = 0.75                 # level ground beside a road's edge...
ROAD_EASE_M = 6.0                      # ...then back to the hills over this distance (narrower roads: less, see ease)
PLOT_MARGIN_M = 1.5                    # level ground round a building...
PLOT_EASE_M = 5.0                      # ...easing back over this distance


LAKE_STEP_M = 2.0       # flood-fill grid for finding a lake's extent
LAKE_REACH_M = 300.0    # a lake that reaches this far from its cell spills: refuse it
WADE_DEPTH_M = 0.5      # the walker wades at most this deep (a hidden floor under the water)

STREAM_DEPTH_M = 0.7     # a stream's bed lies this far below the ground along its line...
STREAM_WATER_M = 0.3     # ...with this much water over it
STREAM_BANK_SLOPE = 0.7  # its banks rise this many metres per metre out from the bed
STREAM_REACH_M = 10.0    # a bank stops cutting this far out from the bed's edge
STREAM_WET_M = 1.5       # stream_level answers this far out from the bed's edge (shore cover, the editor)
STREAM_JOIN_M = 0.5      # a stream ending this close to where another starts flows on into it
STREAM_MIDDLE_M = 0.3    # in_stream_bed: inside the bed by at least this much (clear of its edges)


class Lake(BaseModel):
    """A body of water: `level` (metres) and `at`, a grid cell [column, row] whose centre is under water.
    `salt`: the sea, where no reeds grow along the edge and no lilies float (sections' ground cover)."""
    name: str = Field(pattern=r"^[a-z][a-z0-9_]*$")
    at: tuple[int, int]
    level: float
    salt: bool = False


class Terrain(BaseModel):
    """world.yaml `terrain:`. heights: [column, row, metres] or [column, row, metres, relief metres]."""
    base: float = 0.0
    relief: float = Field(1.5, ge=0)
    heights: list[tuple[int, int, float] | tuple[int, int, float, float]] = []
    lakes: list[Lake] = []

    @field_validator("heights")
    @classmethod
    def _unique(cls, v):
        cells = [(h[0], h[1]) for h in v]
        dupes = sorted({c for c in cells if cells.count(c) > 1})
        if dupes:
            raise ValueError(f"terrain.heights lists a cell twice: {[list(c) for c in dupes]}")
        return v


# ---------------------------------------------------------------------------------------------- noise

def _hash(ix: int, iz: int) -> float:
    """A repeatable pseudo-random value in [0, 1) for a lattice point."""
    h = (ix * 374761393 + iz * 668265263) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFFFF) / float(1 << 24)


def _value_noise(x: float, z: float) -> float:
    ix, iz = math.floor(x), math.floor(z)
    fx, fz = x - ix, z - iz
    ux, uz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
    a, b = _hash(ix, iz), _hash(ix + 1, iz)
    c, d = _hash(ix, iz + 1), _hash(ix + 1, iz + 1)
    return (a + (b - a) * ux) + ((c + (d - c) * ux) - (a + (b - a) * ux)) * uz


def relief_noise(x: float, z: float) -> float:
    """Rolling bumps about -1..1, in world metres."""
    p, q = x / RELIEF_WAVE_M, z / RELIEF_WAVE_M
    v = _value_noise(p, q) + 0.45 * _value_noise(p * 2.13 + 17.3, q * 2.13 - 5.1) \
        + 0.18 * _value_noise(p * 4.37 - 3.7, q * 4.37 + 11.9)
    return (v / 1.63) * 2 - 1


def _catmull(p0: float, p1: float, p2: float, p3: float, t: float) -> float:
    return 0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)


def _smooth(t: float) -> float:
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------------------------------- the world

@dataclass
class Leveller:
    """Something that levels the ground: a road (centre line + half width) or a building plot (rectangle)."""
    kind: str                           # "road" or "plot"
    points: list[tuple[float, float]]   # road: centre line, world frame
    half_w: float = 0.0                 # road: half width
    shoulder: float = ROAD_SHOULDER_M   # road: level ground beside it...
    ease: float = ROAD_EASE_M           # ...then back to the hills over this distance
    centre: tuple[float, float] = (0, 0)  # plot
    axes: tuple[tuple[float, float], tuple[float, float]] = ((1, 0), (0, 1))  # plot: unit width / depth axes
    half: tuple[float, float] = (0, 0)  # plot: half width, half depth
    margin: float = PLOT_MARGIN_M       # plot: level ground round the rectangle...
    plot_ease: float = PLOT_EASE_M      # ...then back to the hills over this distance (a prop's pad: less)
    bank: float | None = None           # plot: if set, widen the ease so the bank is no steeper than this (rise
                                        # per metre), however much ground the plot cuts or fills


@dataclass
class StreamLine:
    """A stream as a section draws it: its centre line in the world frame, flowing from the first point."""
    name: str
    points: list[tuple[float, float]]
    half_w: float  # half the bed's width


@dataclass
class StreamBed:
    """A stream as it lies in the ground: its line every metre or so, with the height of its bed there. The bed
    only ever runs downhill (or level) from the source, so the water always has somewhere to go."""
    name: str
    half_w: float
    xs: list[float]
    zs: list[float]
    beds: list[float]

    def __post_init__(self):
        pad = self.half_w + STREAM_REACH_M
        self.box = (min(self.xs) - pad, min(self.zs) - pad, max(self.xs) + pad, max(self.zs) + pad)

    def nearest(self, x: float, z: float, reach: float = math.inf) -> tuple[float, float] | None:
        """(distance from the centre line, bed height there) at the nearest point within `reach`, else None."""
        x0, z0, x1, z1 = self.box
        if not (x0 <= x <= x1 and z0 <= z <= z1):
            return None
        best, bed = reach, None
        for k in range(len(self.xs) - 1):
            ax, az, bx, bz = self.xs[k], self.zs[k], self.xs[k + 1], self.zs[k + 1]
            if min(ax, bx) - best > x or max(ax, bx) + best < x or min(az, bz) - best > z or max(az, bz) + best < z:
                continue
            dx, dz = bx - ax, bz - az
            L2 = dx * dx + dz * dz
            t = 0.0 if L2 == 0 else max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / L2))
            d = math.hypot(x - ax - t * dx, z - az - t * dz)
            if d < best:
                best, bed = d, self.beds[k] + (self.beds[k + 1] - self.beds[k]) * t
        return None if bed is None else (best, bed)


BUCKET_M = 12.0  # World's spatial index: square buckets this size


def _leveller_box(lv: Leveller) -> tuple[float, float, float, float]:
    """(x0, z0, x1, z1) outside which `lv` does not pull the ground at all."""
    if lv.kind == "road":
        if not lv.points:
            return math.inf, math.inf, -math.inf, -math.inf  # pulls nowhere: in no bucket
        reach = lv.half_w + lv.shoulder + lv.ease
        xs, zs = [p[0] for p in lv.points], [p[1] for p in lv.points]
        return min(xs) - reach, min(zs) - reach, max(xs) + reach, max(zs) + reach
    r = math.hypot(*lv.half) + lv.margin + lv.plot_ease
    return lv.centre[0] - r, lv.centre[1] - r, lv.centre[0] + r, lv.centre[1] + r


def _index(boxes: list[tuple[tuple[float, float, float, float], int]]) -> dict[tuple[int, int], list[int]]:
    """{bucket: indices of the boxes overlapping it, in their original order}."""
    out: dict[tuple[int, int], list[int]] = {}
    for (x0, z0, x1, z1), k in boxes:
        if not x0 <= x1:
            continue
        for i in range(math.floor(x0 / BUCKET_M), math.floor(x1 / BUCKET_M) + 1):
            for j in range(math.floor(z0 / BUCKET_M), math.floor(z1 / BUCKET_M) + 1):
                out.setdefault((i, j), []).append(k)
    return out


def streams_for(section, origin: tuple[float, float]) -> list[StreamLine]:
    """The streams of a section whose centre is at `origin` (world frame)."""
    ox, oz = origin
    return [StreamLine(st.name, [(ox + x, oz + z) for x, z in st.points], st.width / 2)
            for st in getattr(section, "streams", [])]


def chain_streams(lines: list[StreamLine]) -> list[StreamLine]:
    """Join stream lines that run on from one another (one ends within STREAM_JOIN_M of where the next starts,
    as a stream does crossing from one section into the next), so each is cut as one stream."""
    lines = [StreamLine(ln.name, list(ln.points), ln.half_w) for ln in lines]
    joined = True
    while joined:
        joined = False
        for a in lines:
            b = next((b for b in lines if b is not a and math.dist(a.points[-1], b.points[0]) <= STREAM_JOIN_M), None)
            if b is not None:
                a.points += b.points[1:]
                a.half_w = max(a.half_w, b.half_w)
                lines.remove(b)
                joined = True
                break
    return lines


@dataclass
class World:
    terrain: Terrain
    levellers: list[Leveller] = field(default_factory=list)
    streams: list[StreamLine] = field(default_factory=list)

    def __post_init__(self):
        self._cells = {(h[0], h[1]): (h[2], h[3] if len(h) > 3 else self.terrain.relief) for h in self.terrain.heights}
        for lv in self.levellers:
            if lv.kind == "plot" and lv.bank:
                lv.plot_ease = max(lv.plot_ease, self._plot_drop(lv) / lv.bank)
        self.beds = [self._bed(ln) for ln in chain_streams(self.streams)]
        # height() only looks at the levellers and beds whose reach overlaps the sample's bucket: without this
        # every sample visits every road and building in the world, and building it grows with its square
        self._lv_index = _index([(_leveller_box(lv), k) for k, lv in enumerate(self.levellers)])
        self._bed_index = _index([(b.box, k) for k, b in enumerate(self.beds)])

    def _plot_drop(self, lv: Leveller) -> float:
        """How far the natural ground round a plot's edge lies from its level (the height at its centre)."""
        level = self.natural(*lv.centre)
        (ax, az), (bx, bz) = lv.axes
        reach = (lv.half[0] + lv.margin, lv.half[1] + lv.margin)
        return max(abs(self.natural(lv.centre[0] + u * reach[0] * ax + v * reach[1] * bx,
                                    lv.centre[1] + u * reach[0] * az + v * reach[1] * bz) - level)
                   for u in (-1, 0, 1) for v in (-1, 0, 1))

    def _bed(self, line: StreamLine) -> StreamBed:
        """A stream's bed: STREAM_DEPTH_M under the natural ground along its line, but never rising."""
        xs, zs = [line.points[0][0]], [line.points[0][1]]
        for (ax, az), (bx, bz) in zip(line.points, line.points[1:]):
            n = max(1, math.ceil(math.dist((ax, az), (bx, bz))))
            for k in range(1, n + 1):
                xs.append(ax + (bx - ax) * k / n)
                zs.append(az + (bz - az) * k / n)
        beds, low = [], math.inf
        for x, z in zip(xs, zs):
            low = min(low, self.natural(x, z) - STREAM_DEPTH_M)
            beds.append(round(low, 3))
        return StreamBed(line.name, line.half_w, xs, zs, beds)

    def stream_level(self, x: float, z: float) -> float | None:
        return stream_level(self.beds, x, z)


    def _cell(self, c: int, r: int) -> tuple[float, float]:
        return self._cells.get((c, r), (self.terrain.base, self.terrain.relief))

    def natural(self, x: float, z: float) -> float:
        """The ground before levelling: tile heights plus relief."""
        u, v = x / TILE_M, -z / TILE_M  # cell coordinates: columns east, rows north
        i, j = math.floor(u), math.floor(v)
        fu, fv = u - i, v - j
        rows = [_catmull(*(self._cell(i + a, j + b)[0] for a in (-1, 0, 1, 2)), fu) for b in (-1, 0, 1, 2)]
        base = _catmull(*rows, fv)
        # relief blends linearly (smoothed) between the four nearest cell centres
        su, sv = _smooth(fu), _smooth(fv)
        r00, r10 = self._cell(i, j)[1], self._cell(i + 1, j)[1]
        r01, r11 = self._cell(i, j + 1)[1], self._cell(i + 1, j + 1)[1]
        relief = (r00 + (r10 - r00) * su) * (1 - sv) + (r01 + (r11 - r01) * su) * sv
        return base + relief * relief_noise(x, z)

    def height(self, x: float, z: float) -> float:
        """The ground, levelled under roads and buildings."""
        h = self.natural(x, z)
        total_w = best_w = 0.0
        acc = 0.0
        key = (math.floor(x / BUCKET_M), math.floor(z / BUCKET_M))
        for k in self._lv_index.get(key, ()):
            w, level = self._pull(self.levellers[k], x, z)
            if w > 0:
                total_w += w
                acc += w * level
                best_w = max(best_w, w)
        if total_w > 0:
            h += (acc / total_w - h) * best_w
        for k in self._bed_index.get(key, ()):  # streams cut through everything, roads included (a ford)
            b = self.beds[k]
            hit = b.nearest(x, z, b.half_w + STREAM_REACH_M)
            if hit is not None:
                h = min(h, hit[1] + max(0.0, hit[0] - b.half_w) * STREAM_BANK_SLOPE)
        return h

    def _pull(self, lv: Leveller, x: float, z: float) -> tuple[float, float]:
        """(weight 0..1, level height) that `lv` pulls the ground at (x, z) towards."""
        if lv.kind == "road":
            reach = lv.half_w + lv.shoulder + lv.ease
            best, qx, qz = math.inf, 0.0, 0.0
            for (ax, az), (bx, bz) in zip(lv.points, lv.points[1:]):
                if min(ax, bx) - reach > x or max(ax, bx) + reach < x or min(az, bz) - reach > z or max(az, bz) + reach < z:
                    continue
                dx, dz = bx - ax, bz - az
                L2 = dx * dx + dz * dz
                t = 0.0 if L2 == 0 else max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / L2))
                px, pz = ax + t * dx, az + t * dz
                d = math.hypot(x - px, z - pz)
                if d < best:
                    best, qx, qz = d, px, pz
            if best >= reach:
                return 0.0, 0.0
            w = 1.0 - _smooth((best - lv.half_w - lv.shoulder) / lv.ease)
            return w, self.natural(qx, qz)
        # plot: distance outside the rectangle
        rx, rz = x - lv.centre[0], z - lv.centre[1]
        a = abs(rx * lv.axes[0][0] + rz * lv.axes[0][1]) - lv.half[0]
        b = abs(rx * lv.axes[1][0] + rz * lv.axes[1][1]) - lv.half[1]
        out = math.hypot(max(a, 0.0), max(b, 0.0))
        if out >= lv.margin + lv.plot_ease:
            return 0.0, 0.0
        return 1.0 - _smooth((out - lv.margin) / lv.plot_ease), self.natural(*lv.centre)


def stream_level(beds: list[StreamBed], x: float, z: float) -> float | None:
    """The water surface of a stream at (x, z) in the world frame, if (x, z) is in it or on its banks (within
    STREAM_WET_M of the bed's edge), else None. Whether it is wet there is ground < level."""
    best = None
    for b in beds:
        hit = b.nearest(x, z, b.half_w + STREAM_WET_M)
        if hit is not None:
            level = hit[1] + STREAM_WATER_M
            best = level if best is None else max(best, level)
    return best


def in_stream_bed(beds: list[StreamBed], x: float, z: float) -> bool:
    """True if (x, z) (world frame) is well inside a stream's bed, clear of its edges by STREAM_MIDDLE_M."""
    return any(b.nearest(x, z, b.half_w - STREAM_MIDDLE_M) is not None for b in beds)


def levellers_for(section, origin: tuple[float, float]) -> list[Leveller]:
    """The roads, building plots and props' level pads (seating.py) of a section whose centre is at `origin`
    (world frame)."""
    ox, oz = origin
    out = []
    for s in section.surfaces:
        # a footpath disturbs less ground than a cart road: shoulder and ease grow with the width, up to a 6 m road's
        out.append(Leveller("road", [(ox + x, oz + z) for x, z in s.points], half_w=s.width / 2,
                            shoulder=min(ROAD_SHOULDER_M, s.width / 8), ease=min(ROAD_EASE_M, 1.5 * s.width)))
    for b in section.buildings:
        r = math.radians(b.turn)
        # a building's width runs along its local x, its depth along z; turned like _xform in sections.py
        ax, az = (math.cos(r), -math.sin(r)), (math.sin(r), math.cos(r))
        out.append(Leveller("plot", [], centre=(ox + b.at[0], oz + b.at[1]), axes=(ax, az),
                            half=(b.size[0] / 2, b.size[2] / 2)))
    from . import seating
    for x, z, turn, hw, hd in seating.pads(section):
        r = math.radians(turn)
        ax, az = (math.cos(r), -math.sin(r)), (math.sin(r), math.cos(r))
        out.append(Leveller("plot", [], centre=(ox + x, oz + z), axes=(ax, az), half=(hw, hd),
                            margin=seating.PAD_MARGIN_M, plot_ease=seating.PAD_EASE_M, bank=seating.PAD_BANK))
    return out


@dataclass
class TileGround:
    """A section's ground: heights on its GRID_STEP_M grid (row by row from the north edge, west to east), in the
    section's own frame. Godot draws and collides with exactly this grid, so `at` (bilinear between the
    samples, as Godot interpolates them) puts props on the ground you see."""
    heights: list[float]

    def at(self, x: float, z: float) -> float:
        gx = max(0.0, min(GRID_N - 1.0, (x + HALF) / GRID_STEP_M))
        gz = max(0.0, min(GRID_N - 1.0, (z + HALF) / GRID_STEP_M))
        i, j = min(int(gx), GRID_N - 2), min(int(gz), GRID_N - 2)
        fx, fz = gx - i, gz - j
        h = self.heights
        a, b = h[j * GRID_N + i], h[j * GRID_N + i + 1]
        c, d = h[(j + 1) * GRID_N + i], h[(j + 1) * GRID_N + i + 1]
        return (a + (b - a) * fx) * (1 - fz) + (c + (d - c) * fx) * fz


def sample_tile(world: World, origin: tuple[float, float]) -> TileGround:
    ox, oz = origin
    hs = []
    for j in range(GRID_N):
        z = -HALF + j * GRID_STEP_M
        for i in range(GRID_N):
            hs.append(round(world.height(ox - HALF + i * GRID_STEP_M, oz + z), 3))
    return TileGround(hs)


# ------------------------------------------------------------------------------------------------ lakes

@dataclass
class LakeArea:
    """Where a lake lies: its level and the box (world frame, x0, z0, x1, z1) round everything it floods;
    `salt` for the sea (no reeds or lilies)."""
    name: str
    level: float
    rect: tuple[float, float, float, float]
    salt: bool = False

    def covers(self, x: float, z: float) -> bool:
        x0, z0, x1, z1 = self.rect
        return x0 <= x <= x1 and z0 <= z <= z1


def flood(world: World, lake: Lake) -> LakeArea:
    """Flood outward from the lake's cell over ground below its level. Raises ValueError if the cell is dry
    or the water spills further than LAKE_REACH_M (the basin is not closed)."""
    sx, sz = lake.at[0] * TILE_M, -lake.at[1] * TILE_M
    if world.height(sx, sz) >= lake.level:
        raise ValueError(f"lake {lake.name}: the ground at the centre of cell {list(lake.at)} "
                         f"({world.height(sx, sz):.1f} m) is not below its level ({lake.level:g} m)")
    reach = int(LAKE_REACH_M / LAKE_STEP_M)
    seen = {(0, 0)}
    todo = [(0, 0)]
    while todo:
        i, j = todo.pop()
        for a, b in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
            if (a, b) in seen:
                continue
            if world.height(sx + a * LAKE_STEP_M, sz + b * LAKE_STEP_M) < lake.level:
                if max(abs(a), abs(b)) >= reach:
                    raise ValueError(f"lake {lake.name} spills: the ground round cell {list(lake.at)} does not rise "
                                     f"above {lake.level:g} m within {LAKE_REACH_M:g} m (raise the cells round it, "
                                     "or lower the level)")
                seen.add((a, b))
                todo.append((a, b))
    xs = [i for i, _ in seen]
    zs = [j for _, j in seen]
    pad = LAKE_STEP_M * 1.5  # the shore lies between the last wet and the first dry sample
    return LakeArea(lake.name, lake.level, (sx + min(xs) * LAKE_STEP_M - pad, sz + min(zs) * LAKE_STEP_M - pad,
                                           sx + max(xs) * LAKE_STEP_M + pad, sz + max(zs) * LAKE_STEP_M + pad),
                    lake.salt)


STREAM_INTO_LAKE_M = 2.0  # a stream line running further than this under a lake's surface gets a warning


def streams_into_lakes(world: World, lakes: list[LakeArea],
                       limit: float = STREAM_INTO_LAKE_M) -> list[tuple[str, str, float, tuple[float, float]]]:
    """(stream, lake, metres, its end (world frame)) for each stream line that runs more than `limit` m on where
    the ground (levelled under roads, but not cut by the streams) lies under a lake's level. Out in the lake it shows as a dark tongue in the water
    (Kingfisher Pool, the Washland until its brook was cut back): end the line at the shore."""
    out = []
    dry = World(world.terrain, world.levellers, [])  # the shore as it lies without the stream beds
    for b in world.beds:
        under: dict[str, float] = {}
        for k in range(1, len(b.xs)):
            (x0, z0), (x1, z1) = (b.xs[k - 1], b.zs[k - 1]), (b.xs[k], b.zs[k])
            for lk in lakes:
                if not lk.covers(x1, z1):
                    continue
                d0, d1 = dry.height(x0, z0) - lk.level, dry.height(x1, z1) - lk.level
                if d1 < 0:  # from the shore crossing, where it lies between the two samples
                    wet = 1.0 if d0 < 0 else -d1 / (d0 - d1)
                    under[lk.name] = under.get(lk.name, 0.0) + wet * math.dist((x0, z0), (x1, z1))
        out += [(b.name, name, m, (b.xs[-1], b.zs[-1])) for name, m in under.items() if m > limit]
    return out


def water_level(lakes: list[LakeArea], x: float, z: float) -> float | None:
    """The water surface over (x, z) in the world frame (if any lake's box covers it), else None.
    Whether it is wet there is ground < level."""
    levels = [lk.level for lk in lakes if lk.covers(x, z)]
    return max(levels) if levels else None


def salt_water(lakes: list[LakeArea], x: float, z: float) -> bool:
    """Whether the highest water over (x, z) (the one water_level gives) is the sea."""
    over = [lk for lk in lakes if lk.covers(x, z)]
    return bool(over) and max(over, key=lambda lk: lk.level).salt
