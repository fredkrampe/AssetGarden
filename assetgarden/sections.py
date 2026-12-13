"""A world section as data: godot/world/sections/<name>.yaml, and the Godot scene built from it.

The YAML is the source. `ag edit <name>` edits it in a top-view editor in the browser; it can also be edited by
hand. `ag world` (and every save in the editor) builds godot/world/sections/<name>.tscn from it: ground patches
along each road and path (plus a patch at each bend), placeholder buildings, the props, the hedges, walls and
fences laid along each boundary line, the ground cover its
theme scatters (cover.py), the connectors and the walk path. Do not edit the .tscn; it is rebuilt.

Frame: the tile is centred on the origin, x runs east and z south, both from -24 to +24 m. `turn` is degrees
about the vertical; 0 faces south (+z, like the assets in the zoo), 90 east, -90 west, 180 north.
"""
from __future__ import annotations

import atexit
import math
import os
import pickle
from pathlib import Path
from typing import Literal, NamedTuple

import yaml
from pydantic import BaseModel, Field, field_validator, model_validator

from .manifest import NAME_RE

TILE_M = 48.0
HALF = TILE_M / 2
KINDS = {"grass": 0, "cobbles": 1, "dirt": 2}
WOODS_FLOOR = 3  # surface_patch.gd Kind.WOODS: the ground of a woods section (not a surface kind)
EDGES = ("north", "east", "south", "west")  # the order of surface_patch.gd grass_edges
STYLES = {"plaster": 0, "timber": 1, "stone": 2, "brick": 3, "flint": 4}  # house_placeholder.gd Style
ROOFINGS = {"auto": 0, "slate": 1, "tile": 2, "stone_slate": 3, "thatch": 4}  # house_placeholder.gd Roofing
HEX_RE = r"^#[0-9a-fA-F]{6}$"
JOIN_M = 1.5  # walk paths meet where one ends this close to another (world.gd JOIN_M)


class BoundaryKind(NamedTuple):
    """How a boundary is built from one segment asset, laid end to end along the line and stretched a little
    so a whole number fill each leg. Neighbouring segments overlap by `join` at each end (2 x join in all):
    for a fence that puts one segment's end post exactly on the next one's, so they show as one post."""
    asset: str
    length: float     # the segment asset's length along the line (its own x)
    thickness: float  # across the line
    sink: float       # how far it sinks into the ground
    join: float       # overlap at each end: from the asset's end to where the next segment takes over
    posts: bool       # it ends in posts (centred `join` in from its ends), which stand on a gate's posts


BOUNDARY_KINDS = {
    # sunk to bury most of its grass bank; overlapping well, so the leaves run on as one hedge
    "hedge": BoundaryKind("hedge_01", 2.0, 1.0, 0.2, 0.3, False),
    "wall": BoundaryKind("wall_stone_01", 2.0, 0.6, 0.05, 0.02, False),  # 2% overlap: no chink of light
    "fence": BoundaryKind("fence_rail_01", 2.5, 0.2, 0.05, 0.25, True),  # posts 1.0 m from its middle
}
GATE_ASSET, GATE_M = "gate_field_01", 3.0
GATE_POST_M = 1.4  # the gate's posts stand this far either side of its middle
HEDGE_HEIGHTS = (1.0, 1.05, 0.96, 1.03, 0.98)  # hedge segments in turn: a little height variety along it

Point = tuple[float, float]


class Surface(BaseModel):
    """A road, path or paved area: a band `width` metres wide along `points`."""
    name: str = Field(pattern=NAME_RE)
    kind: Literal["grass", "cobbles", "dirt"] = "dirt"
    width: float = Field(gt=0)
    ruts: bool = True  # dirt only: two wheel ruts along it (off for footpaths)
    points: list[Point] = Field(min_length=2)


class Boundary(BaseModel):
    """A hedge, dry-stone wall or post-and-rail fence along `points`, with a field gate at each distance in
    `gates` (metres along the line from its first point, to the gate's middle)."""
    name: str = Field(pattern=NAME_RE)
    kind: Literal["hedge", "wall", "fence"] = "hedge"
    points: list[Point] = Field(min_length=2)
    gates: list[float] = []

    def length(self) -> float:
        return sum(math.dist(a, b) for a, b in zip(self.points, self.points[1:]))


class Stream(BaseModel):
    """A stream flowing along `points` from the first to the last, in a bed `width` metres wide cut into the
    ground (terrain.py: it always runs downhill, with banks either side). A stream that runs on into the next
    section continues there as another stream starting where this one leaves the tile."""
    name: str = Field(pattern=NAME_RE)
    width: float = Field(1.4, gt=0)
    points: list[Point] = Field(min_length=2)


class Building(BaseModel):
    """A house or village building (godot/world/house_placeholder.gd). Its front, with the door, faces `turn`."""
    name: str = Field(pattern=r"^[A-Za-z][A-Za-z0-9_]*$")
    at: Point
    turn: float = 0.0
    size: tuple[float, float, float] = (8, 6, 8)  # width, wall height, depth
    style: Literal["plaster", "timber", "stone", "brick", "flint"] = "plaster"
    # the roof's covering; auto: the style's own (plaster, timber, flint: tile; stone: stone slate; brick: slate)
    roofing: Literal["auto", "slate", "tile", "stone_slate", "thatch"] = "auto"
    wall: str = Field("#d1c4a8", pattern=HEX_RE)
    roof: str = Field("#733326", pattern=HEX_RE)
    trim: str = Field("#40614d", pattern=HEX_RE)
    roof_height: float | None = None
    door_offset: float | None = Field(None, ge=-0.5, le=0.5)
    chimney: bool = False
    shop_front: bool = False
    awning: str | None = Field(None, pattern=HEX_RE)


class Prop(BaseModel):
    """An asset (by id) placed at (x, z), turned `turn` degrees, scaled `scale` (1 = as built), its base `y`
    metres above the ground (0 = standing on it; more when it rests on another prop, e.g. a stacked bale)."""
    id: str = Field(pattern=NAME_RE)
    x: float
    z: float
    turn: float = 0.0
    scale: float = Field(1.0, gt=0)
    y: float = 0.0


class Connector(BaseModel):
    """Where a road or path leaves the tile: on the edge, at the road's centre line."""
    name: str = Field(pattern=r"^[A-Za-z][A-Za-z0-9_]*$")
    at: Point
    width: float = Field(gt=0)
    kind: str = "road"

    def edge(self) -> str:
        x, z = self.at
        for name, value in (("north", -z), ("south", z), ("east", x), ("west", -x)):
            if abs(value - HALF) <= 0.05:
                return name
        return ""


class Section(BaseModel):
    name: str = Field(pattern=NAME_RE)
    theme: str = ""
    surfaces: list[Surface] = []
    boundaries: list[Boundary] = []
    streams: list[Stream] = []
    buildings: list[Building] = []
    props: list[Prop] = []
    connectors: list[Connector] = []
    walk: list[Point] = []  # the path the walker strolls, from connector to connector
    walks: list[list[Point]] = []  # more paths it may turn onto: each from a connector or a point on another
    #                                walk path to a connector or another walk path (walk_pieces)

    @field_validator("props", mode="before")
    @classmethod
    def _props_from_rows(cls, v):
        # props are written compactly, one row each: [id, x, z, turn], [id, x, z, turn, scale]
        # or [id, x, z, turn, scale, y]
        out = []
        for row in v or []:
            if isinstance(row, (list, tuple)):
                if not 3 <= len(row) <= 6:
                    raise ValueError(f"prop {row}: expected [id, x, z, turn], [id, x, z, turn, scale] "
                                     "or [id, x, z, turn, scale, y]")
                out.append(dict(zip(("id", "x", "z", "turn", "scale", "y"), row)))
            else:
                out.append(row)
        return out

    @model_validator(mode="after")
    def _check(self) -> "Section":
        for label, names in (("building", [b.name for b in self.buildings]),
                             ("surface", [s.name for s in self.surfaces]),
                             ("boundary", [b.name for b in self.boundaries]),
                             ("stream", [st.name for st in self.streams]),
                             ("connector", [c.name for c in self.connectors])):
            dupes = sorted({n for n in names if names.count(n) > 1})
            if dupes:
                raise ValueError(f"{label} name used twice: {dupes}")
        return self

    def problems(self) -> list[str]:
        """What is wrong with the section on its own (not fatal for editing, but shown by `ag world`)."""
        out = []
        for c in self.connectors:
            if not c.edge():
                out.append(f"connector {c.name} at {list(c.at)} is not on the tile edge (x or z = +-{HALF:g})")
        if len(self.walk) < 2:
            out.append("no walk path (needs at least two points)")
        ends = [tuple(c.at) for c in self.connectors]
        lines = [self.walk] + self.walks
        for k, w in enumerate(self.walks):
            if len(w) < 2:
                out.append(f"walk {k + 2} needs at least two points")
                continue
            for end in (w[0], w[-1]):
                others = [ln for j, ln in enumerate(lines) if j != k + 1 and len(ln) >= 2]
                if not any(math.dist(end, c) < JOIN_M for c in ends) \
                        and not any(_line_dist(end, ln)[0] < JOIN_M for ln in others):
                    out.append(f"walk {k + 2} ends at {list(end)}, not on a connector or another walk path")
        for b in self.boundaries:
            for g in b.gates:
                if not GATE_M / 2 <= g <= b.length() - GATE_M / 2:
                    out.append(f"boundary {b.name}: gate at {g:g} m does not fit on its {b.length():.1f} m line")
        out += self.blocked_walks()
        return out

    def blocked_walks(self) -> list[str]:
        """Walk paths that cross a hedge, wall or fence. The boundary is solid all along, gates included (a gate is
        closed: docs/sections.md "Gates"), so the walker cannot get through: leave a gap in the line instead (end
        one boundary and start another past the path)."""
        out = []
        lines = [self.walk] + self.walks
        for b in self.boundaries:
            for k, w in enumerate(lines):
                for a, c in zip(w, w[1:]):
                    for p, q in zip(b.points, b.points[1:]):
                        hit = _crossing(a, c, p, q)
                        if not hit:
                            continue
                        x, z = p[0] + (q[0] - p[0]) * hit[1], p[1] + (q[1] - p[1]) * hit[1]
                        along = _along(b.points, (x, z))
                        gate = next((g for g in b.gates if abs(g - along) <= GATE_M / 2 + 0.3), None)
                        what = f"its closed gate at {gate:g} m" if gate is not None else "it"
                        out.append(f"walk {k + 1} crosses boundary {b.name} at [{x:.1f}, {z:.1f}] through {what}: "
                                   "the walker cannot pass (leave a gap in the boundary instead)")
        return out

    def asset_ids(self) -> set[str]:
        """Every asset the section places: its props and its boundaries' segments and gates."""
        ids = {p.id for p in self.props} | {BOUNDARY_KINDS[b.kind][0] for b in self.boundaries}
        return ids | ({GATE_ASSET} if any(b.gates for b in self.boundaries) else set())


# ---------------------------------------------------------------------------------------------------- walks

def _line_dist(p: Point, line: list[Point]) -> tuple[float, int, float]:
    """(distance, segment index, t along that segment 0..1) from `p` to the nearest point of the polyline."""
    best = (math.inf, 0, 0.0)
    for i, (a, b) in enumerate(zip(line, line[1:])):
        dx, dz = b[0] - a[0], b[1] - a[1]
        d2 = dx * dx + dz * dz
        t = 0.0 if d2 == 0 else max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / d2))
        d = math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dz)
        if d < best[0]:
            best = (d, i, t)
    return best


def _along(line: list[Point], p: Point) -> float:
    """How far along the polyline (metres from its first point) its nearest point to `p` lies."""
    _, i, t = _line_dist(p, line)
    return sum(math.dist(a, b) for a, b in zip(line[:i], line[1:i + 1])) + t * math.dist(line[i], line[i + 1])


def _crossing(a: Point, b: Point, c: Point, d: Point) -> tuple[float, float] | None:
    """Where segments a-b and c-d cross, as (t on a-b, u on c-d), both strictly inside; None if they don't."""
    rx, rz, sx, sz = b[0] - a[0], b[1] - a[1], d[0] - c[0], d[1] - c[1]
    den = rx * sz - rz * sx
    if abs(den) < 1e-9:
        return None
    t = ((c[0] - a[0]) * sz - (c[1] - a[1]) * sx) / den
    u = ((c[0] - a[0]) * rz - (c[1] - a[1]) * rx) / den
    return (t, u) if 1e-6 < t < 1 - 1e-6 and 1e-6 < u < 1 - 1e-6 else None


def walk_pieces(s: "Section") -> list[list[Point]]:
    """The walk paths (`walk` and `walks`) cut into pieces at every junction, so that each junction is where
    pieces end: where one path ends on another (within JOIN_M; its end is moved exactly onto the other) and
    where two paths cross. The walker chooses its way where pieces meet (world.gd continue_from)."""
    lines = [list(map(tuple, ln)) for ln in [s.walk] + s.walks if len(ln) >= 2]
    cuts: list[list[tuple[int, float, Point]]] = [[] for _ in lines]  # per line: (segment, t, point)

    def at(line, i, t):
        a, b = line[i], line[i + 1]
        return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)

    for k, line in enumerate(lines):  # ends on another path
        for end in (0, -1):
            for j, other in enumerate(lines):
                if j == k:
                    continue
                d, i, t = _line_dist(line[end], other)
                if d >= JOIN_M:
                    continue
                p = at(other, i, t)
                if math.dist(p, other[0]) < JOIN_M or math.dist(p, other[-1]) < JOIN_M:
                    continue  # end to end: they meet already
                line[end] = p
                cuts[j].append((i, t, p))
                break
    for k in range(len(lines)):  # crossings
        for j in range(k + 1, len(lines)):
            for i, (a, b) in enumerate(zip(lines[k], lines[k][1:])):
                for m, (c, d) in enumerate(zip(lines[j], lines[j][1:])):
                    hit = _crossing(a, b, c, d)
                    if hit:
                        p = at(lines[k], i, hit[0])
                        cuts[k].append((i, hit[0], p))
                        cuts[j].append((m, hit[1], p))
    pieces = []
    for line, cs in zip(lines, cuts):
        piece = [line[0]]
        cs = sorted(cs)
        ci = 0
        for i in range(len(line) - 1):
            while ci < len(cs) and cs[ci][0] == i:
                p = cs[ci][2]
                ci += 1
                if math.dist(p, piece[-1]) > 0.05:
                    piece.append(p)
                if sum(math.dist(u, v) for u, v in zip(piece, piece[1:])) > 0.5:
                    pieces.append(piece)
                    piece = [p]
            if math.dist(line[i + 1], piece[-1]) > 0.05:
                piece.append(line[i + 1])
        if len(piece) >= 2:
            pieces.append(piece)
    return [[(round(x, 3), round(z, 3)) for x, z in pc] for pc in pieces]


# ---------------------------------------------------------------------------------------------------- files

_LOADER = getattr(yaml, "CSafeLoader", yaml.SafeLoader)  # libyaml when installed: many times faster
# Parsing every section file takes seconds (PyYAML builds its objects in Python even with libyaml), and `ag world`
# reads them all on every run. So the parsed YAML is kept against each file's (mtime_ns, size), in memory and in
# PARSED_CACHE between runs (written when the process ends, if anything new was parsed).
PARSED_CACHE = Path(__file__).resolve().parent.parent / ".cache" / "sections.pickle"
_parsed: dict[str, tuple[tuple[int, int], dict]] | None = None  # path -> ((mtime_ns, size), parsed yaml)
_parsed_dirty = False


def _parsed_cache() -> dict[str, tuple[tuple[int, int], dict]]:
    global _parsed
    if _parsed is None:
        try:
            _parsed = pickle.loads(PARSED_CACHE.read_bytes())
            if not isinstance(_parsed, dict):
                _parsed = {}
        except Exception:
            _parsed = {}
        atexit.register(_save_parsed)
    return _parsed


def _save_parsed() -> None:
    if not _parsed_dirty or _parsed is None:
        return
    try:
        PARSED_CACHE.parent.mkdir(parents=True, exist_ok=True)
        tmp = PARSED_CACHE.with_name(f"{PARSED_CACHE.name}.{os.getpid()}.tmp")
        tmp.write_bytes(pickle.dumps(_parsed, protocol=pickle.HIGHEST_PROTOCOL))
        os.replace(tmp, PARSED_CACHE)
    except OSError:
        pass  # a cache: the next run parses again


def load(path: Path) -> Section:
    """A section file. `ag world` reads each one several times, so the parsed YAML is kept until the file
    changes; every call still builds a fresh Section, so callers may change theirs."""
    global _parsed_dirty
    st = path.stat()
    stamp = (st.st_mtime_ns, st.st_size)
    cache = _parsed_cache()
    hit = cache.get(str(path))
    if hit is None or tuple(hit[0]) != stamp:
        hit = stamp, (yaml.load(path.read_text("utf-8"), Loader=_LOADER) or {})
        cache[str(path)] = hit
        _parsed_dirty = True
    return Section(**hit[1])


def _n(v: float) -> str:
    s = f"{v:.3f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def _pt(p) -> str:
    return f"[{_n(p[0])}, {_n(p[1])}]"


def _pts(ps) -> str:
    return "[" + ", ".join(_pt(p) for p in ps) + "]"


def _q(s: str) -> str:
    return yaml.safe_dump(s, default_style=None).strip().removesuffix("...").strip() if s else "''"


def dump(section: Section) -> str:
    """The section as tidy YAML: one line per prop, short flow lists for points."""
    s = section
    lines = [f"# Section {s.name}: edit with `ag edit {s.name}` (or by hand). `ag world` builds {s.name}.tscn from it.",
             "# Frame: x east, z south, both -24..24 m. turn: degrees, 0 faces south (+z), 90 east, -90 west, 180 north.",
             f"name: {s.name}", f"theme: {_q(s.theme)}", "", "surfaces:" if s.surfaces else "surfaces: []"]
    for f in s.surfaces:
        lines += [f"- name: {f.name}", f"  kind: {f.kind}", f"  width: {_n(f.width)}"]
        if not f.ruts:
            lines.append("  ruts: false")
        lines.append(f"  points: {_pts(f.points)}")
    if s.boundaries:  # hedges, walls and fences (left out of files that have none)
        lines += ["", "boundaries:"]
        for b in s.boundaries:
            lines += [f"- name: {b.name}", f"  kind: {b.kind}", f"  points: {_pts(b.points)}"]
            if b.gates:
                lines.append(f"  gates: [{', '.join(_n(g) for g in b.gates)}]")
    if s.streams:  # left out of files that have none
        lines += ["", "streams:"]
        for st in s.streams:
            lines += [f"- name: {st.name}", f"  width: {_n(st.width)}", f"  points: {_pts(st.points)}"]
    lines += ["", "buildings:" if s.buildings else "buildings: []"]
    for b in s.buildings:
        lines += [f"- name: {b.name}", f"  at: {_pt(b.at)}", f"  turn: {_n(b.turn)}",
                  f"  size: [{', '.join(_n(v) for v in b.size)}]", f"  style: {b.style}",
                  f"  wall: '{b.wall}'", f"  roof: '{b.roof}'", f"  trim: '{b.trim}'"]
        for key in ("roof_height", "door_offset"):
            if getattr(b, key) is not None:
                lines.append(f"  {key}: {_n(getattr(b, key))}")
        for key in ("chimney", "shop_front"):
            if getattr(b, key):
                lines.append(f"  {key}: true")
        if b.awning:
            lines.append(f"  awning: '{b.awning}'")
    lines += ["", "# [asset id, x, z, turn], [.., scale] or [.., scale, y] (y: base height, e.g. stacked on another prop)",
              "props:" if s.props else "props: []"]
    for p in s.props:
        row = [p.id, _n(p.x), _n(p.z), _n(p.turn)]
        if p.y:
            row += [_n(p.scale), _n(p.y)]
        elif p.scale != 1:
            row.append(_n(p.scale))
        lines.append(f"- [{', '.join(row)}]")
    lines += ["", "connectors:" if s.connectors else "connectors: []"]
    for c in s.connectors:
        lines.append(f"- {{name: {c.name}, at: {_pt(c.at)}, width: {_n(c.width)}, kind: {c.kind}}}")
    lines += ["", f"walk: {_pts(s.walk)}"]
    if s.walks:
        lines += ["walks:"] + [f"- {_pts(w)}" for w in s.walks]
    lines.append("")
    return "\n".join(lines)


def save(section: Section, path: Path) -> None:
    path.write_text(dump(section), "utf-8", newline="\n")


# ---------------------------------------------------------------------------------------------- the scene

def _g(v: float) -> str:
    return f"{v:.4g}" if abs(v) > 1e-9 else "0"


def _xform(x: float, z: float, turn: float, scale: float = 1.0, y: float = 0.0) -> str:
    # Godot's text format lists the basis row by row; a turn of t about y is rows (c,0,s), (0,1,0), (-s,0,c).
    r = math.radians(turn)
    c, s = math.cos(r) * scale, math.sin(r) * scale
    return f"Transform3D({_g(c)}, 0, {_g(s)}, 0, {_g(scale)}, 0, {_g(-s)}, 0, {_g(c)}, {_g(x)}, {_g(y)}, {_g(z)})"


def _xform_seated(p: "Prop", seated, hover_out: list | None = None) -> str:
    # a prop seated on the slope (seating.seat_all): turned, scaled, perhaps tilted, and lowered onto the ground
    from . import seating
    basis, y, hover = seated
    if hover_out is not None and hover > seating.HOVER_WARN_M:
        hover_out.append([p.id, p.x, p.z, round(hover, 2)])
    rows = ", ".join(_g(round(v, 5)) for row in basis for v in row)
    return f"Transform3D({rows}, {_g(p.x)}, {round(y, 3):.7g}, {_g(p.z)})"  # height to the mm (hills are 100 m up)


def _xform_stretched(x: float, z: float, turn: float, stretch: float, y: float = 0.0, height: float = 1.0) -> str:
    # as _xform, but stretched `stretch` times along the asset's own x (along a boundary line), `height` up
    r = math.radians(turn)
    c, s = math.cos(r), math.sin(r)
    return (f"Transform3D({_g(c * stretch)}, 0, {_g(s)}, 0, {_g(height)}, 0, {_g(-s * stretch)}, 0, {_g(c)}, "
            f"{_g(x)}, {_g(y)}, {_g(z)})")


def boundary_pieces(b: Boundary) -> list[tuple[str, float, float, float, float, float]]:
    """The assets that make up a boundary: (asset id, x, z, turn, stretch along its x, height scale). Each
    straight leg is filled with a whole number of segments, stretched to fit and overlapping by the kind's
    `join` (so a fence's posts fall on the leg's ends and on each other). A gate leaves a gap with the gate in
    it: a fence stops with its end post on the gate's post, a hedge or wall where the gate's posts end. A piece
    of leg shorter than a third of a segment is left empty. Hedge segments are turned round every other one
    and vary a little in height, so they read as one hedge rather than a row of bushes."""
    kind = BOUNDARY_KINDS[b.kind]
    asset, pitch = kind.asset, kind.length - 2 * kind.join  # pitch: from one join to the next, unstretched
    legs, start = [], 0.0
    for a, c in zip(b.points, b.points[1:]):
        length = math.dist(a, c)
        if length > 1e-6:
            legs.append((a, ((c[0] - a[0]) / length, (c[1] - a[1]) / length), start, length))
            start += length
    half_gap = GATE_POST_M if kind.posts else GATE_M / 2 + kind.join
    gaps = sorted((g - half_gap, g + half_gap) for g in b.gates)
    out, seg_k = [], 0
    for (ax, az), (ux, uz), s0, length in legs:
        # an asset's own x runs along the line: a turn of t sends it to (cos t, -sin t)
        turn = math.degrees(math.atan2(-uz, ux))
        free = [(s0, s0 + length)]
        for g0, g1 in gaps:
            free = [iv for i0, i1 in free for iv in ((i0, min(i1, g0)), (max(i0, g1), i1)) if iv[1] - iv[0] > 1e-6]
        for i0, i1 in free:
            span = i1 - i0
            if span < pitch / 3:
                continue
            n = max(1, round(span / pitch))
            for k in range(n):
                d = i0 + span / n * (k + 0.5) - s0
                t, height = turn, 1.0
                if b.kind == "hedge":
                    t, height = turn + 180 * (seg_k % 2), HEDGE_HEIGHTS[seg_k % len(HEDGE_HEIGHTS)]
                out.append((asset, ax + ux * d, az + uz * d, t, span / n / pitch, height))
                seg_k += 1
        for g in b.gates:
            if s0 <= g < s0 + length:
                out.append((GATE_ASSET, ax + ux * (g - s0), az + uz * (g - s0), turn, 1.0, 1.0))
    return out


def _color(hex_: str) -> str:
    r, g, b = (int(hex_[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return f"Color({r:.3g}, {g:.3g}, {b:.3g}, 1)"


def _camel(name: str) -> str:
    return "".join(w.capitalize() for w in name.split("_")) or "Surface"


def patches(surface: Surface, overlap: float = 1.0):
    """Rectangles that lay `surface` on the ground: one per straight stretch (lengthened by overlap/2 at each
    bend so neighbours meet) and one at each bend, turned halfway, filling its outside corner.
    Yields (kind, x, z, turn, width, length) with kind "stretch" or "bend"."""
    pts = surface.points
    angles = []
    for i, ((ax, az), (bx, bz)) in enumerate(zip(pts, pts[1:])):
        dx, dz = bx - ax, bz - az
        length = math.hypot(dx, dz)
        if length < 1e-6:
            continue
        ang = math.degrees(math.atan2(dx, dz))
        angles.append(ang)
        pre = overlap / 2 if i > 0 else 0.0
        post = overlap / 2 if i < len(pts) - 2 else 0.0
        ux, uz = dx / length, dz / length
        cx = (ax + bx) / 2 + ux * (post - pre) / 2
        cz = (az + bz) / 2 + uz * (post - pre) / 2
        yield "stretch", cx, cz, ang, surface.width, length + pre + post
    for (px, pz), a, b in zip(pts[1:-1], angles, angles[1:]):
        d = (b - a + 180) % 360 - 180  # the short way round between the two directions
        yield "bend", px, pz, a + d / 2, surface.width, surface.width / 2


def _curve(points: list[Point], y=lambda x, z: 0.0, rid: str = "walk_curve") -> list[str]:
    pts = [(x, y(x, z), z) for x, z in points]
    vec = []
    for k, p in enumerate(pts):
        if 0 < k < len(pts) - 1:
            t = [(pts[k + 1][j] - pts[k - 1][j]) / 6.0 for j in range(3)]
        else:
            t = [0.0] * 3
        vec += [-t[0], -t[1], -t[2], t[0], t[1], t[2], *p]
    return [f'[sub_resource type="Curve3D" id="{rid}"]', "_data = {",
            f'"points": PackedVector3Array({", ".join(_g(v) for v in vec)}),',
            f'"tilts": PackedFloat32Array({", ".join("0" for _ in pts)})', "}", f"point_count = {len(pts)}"]


def is_woods(theme: str) -> bool:
    return "woods" in (t.strip() for t in theme.split(","))


def build_tscn(s: Section, neighbour_themes: dict[str, str] | None = None,
               sizes: dict[str, float] | None = None, tile_ground=None, lakes=(), origin=(0.0, 0.0),
               streams=(), hover_out: list | None = None) -> str:
    """The Godot scene for a section (see the module docstring). `neighbour_themes` ({edge: theme} of the
    sections next to it) lets a woods floor fade to grass towards a neighbour that is not woods; `sizes`
    (asset id -> size_m, default from assets/*.yaml) is what keeps ground cover out from under props;
    `tile_ground` (terrain.TileGround) gives the section its hills: without it the ground is flat at 0.
    `lakes` (terrain.LakeArea, world frame) with the section's `origin` (its centre, world frame) give it water;
    `streams` (terrain.StreamBed, world frame: every stream in the world, cut into the ground already) its
    running water, where they cross the tile."""
    y = tile_ground.at if tile_ground is not None else (lambda x, z: 0.0)
    from . import cover, terrain
    ox, oz = origin
    near = [lk for lk in lakes if lk.rect[0] < ox + HALF and lk.rect[2] > ox - HALF
            and lk.rect[1] < oz + HALF and lk.rect[3] > oz - HALF]
    brooks = [b for b in streams if b.box[0] < ox + HALF and b.box[2] > ox - HALF
              and b.box[1] < oz + HALF and b.box[3] > oz - HALF]

    def water(x, z):
        lake = terrain.water_level(near, ox + x, oz + z)
        stream = terrain.stream_level(brooks, ox + x, oz + z)
        if stream is not None and terrain.in_stream_bed(brooks, ox + x, oz + z):
            # mid-stream is running water: cover sees it as too deep for reeds (they line the edges) and too
            # shallow for lilies
            stream = max(stream, y(x, z) + cover.MID_STREAM_DEPTH_M)
        return stream if lake is None else lake if stream is None else max(lake, stream)

    def salt(x, z):  # the sea: no reeds or lilies (a stream's water over it is fresh)
        return terrain.stream_level(brooks, ox + x, oz + z) is None and terrain.salt_water(near, ox + x, oz + z)

    scatter = cover.scatter(s, sizes, ground=y, water=water, salt=salt)
    ids = sorted(s.asset_ids() | set(scatter))
    out = ["[gd_scene format=3]", "",
           f"; Built by `ag world` from {s.name}.yaml. Do not edit: change the YAML (or `ag edit {s.name}`).", "",
           '[ext_resource type="Script" path="res://world/section.gd" id="section"]',
           '[ext_resource type="Script" path="res://world/surface_patch.gd" id="patch"]',
           '[ext_resource type="Script" path="res://world/house_placeholder.gd" id="house"]',
           '[ext_resource type="Script" path="res://world/ground_cover.gd" id="cover"]']
    if brooks:
        out.append('[ext_resource type="Script" path="res://world/stream_water.gd" id="stream"]')
    out += [f'[ext_resource type="PackedScene" path="res://assets/{i}.glb" id="a_{i}"]' for i in ids]
    if len(s.walk) >= 2:
        out += [""] + _curve(s.walk, y)
    pieces = walk_pieces(s)
    for k, piece in enumerate(pieces):
        out += [""] + _curve(piece, y, f"piece_curve_{k + 1}")

    out += ["", f'[node name="{_camel(s.name)}" type="Node3D"]', 'script = ExtResource("section")',
            f'section_name = "{s.name}"', f'theme = "{s.theme}"']
    if tile_ground is not None:
        out.append("heights = PackedFloat32Array(" + ", ".join(f"{h:.2f}" for h in tile_ground.heights) + ")")
    if near:  # lake boxes and levels, world frame: the ground shader turns to mud under the water
        out.append("lakes = PackedFloat32Array(" + ", ".join(_g(v) for lk in near for v in (*lk.rect, lk.level)) + ")")

    out += ["", '[node name="Ground" type="Node3D" parent="."]',
            "", '[node name="Grass" type="Node3D" parent="Ground"]', f"transform = {_xform(0, 0, 0)}",
            'script = ExtResource("patch")', f"size = Vector2({_g(TILE_M)}, {_g(TILE_M)})",
            f"kind = {WOODS_FLOOR if is_woods(s.theme) else 0}", "layer = 0", "skirt = true"]
    if is_woods(s.theme):
        edges = [1 if t is not None and not is_woods(t) else 0
                 for t in (dict(neighbour_themes or {}).get(e) for e in EDGES)]
        if any(edges):
            out.append(f"grass_edges = Vector4({', '.join(map(str, edges))})")
    for st in s.streams:  # the stream bed: mud under the water, below the roads (a ford crosses over it)
        bed = Surface(name=st.name, kind="dirt", width=st.width + 0.4, ruts=False, points=st.points)
        n_stretch = n_bend = 0
        for kind, x, z, turn, w, length in patches(bed):
            n_stretch, n_bend = (n_stretch + 1, n_bend) if kind == "stretch" else (n_stretch, n_bend + 1)
            name = f"{_camel(st.name)}Bed{n_stretch}" if kind == "stretch" else f"{_camel(st.name)}BedBend{n_bend}"
            out += ["", f'[node name="{name}" type="Node3D" parent="Ground"]', f"transform = {_xform(x, z, turn)}",
                    'script = ExtResource("patch")', f"size = Vector2({_g(w)}, {_g(length)})",
                    f"kind = {KINDS['dirt']}", "layer = 1", "ruts = false"]
    for i, surface in enumerate(s.surfaces):
        base = _camel(surface.name)
        n_stretch = n_bend = 0
        for kind, x, z, turn, w, length in patches(surface):
            if kind == "stretch":
                n_stretch += 1
                name, layer = f"{base}{n_stretch}", 2 * i + 3  # later surfaces lie on top of earlier ones
            else:                                              # (and on the stream beds, layer 1)
                n_bend += 1
                name, layer = f"{base}Bend{n_bend}", 2 * i + 2
            out += ["", f'[node name="{name}" type="Node3D" parent="Ground"]', f"transform = {_xform(x, z, turn)}",
                    'script = ExtResource("patch")', f"size = Vector2({_g(w)}, {_g(length)})",
                    f"kind = {KINDS[surface.kind]}", f"layer = {layer}"]
            if surface.kind == "dirt" and not surface.ruts:
                out.append("ruts = false")

    if brooks:  # running water: the surface along each stream where it crosses the tile, in the tile's frame
        out += ["", '[node name="Streams" type="Node3D" parent="."]']
        reach = terrain.STREAM_WATER_M / terrain.STREAM_BANK_SLOPE + 0.4  # out under the banks, which hide the edge
        for b in brooks:
            keep = [k for k in range(len(b.xs)) if abs(b.xs[k] - ox) <= HALF + 1 and abs(b.zs[k] - oz) <= HALF + 1]
            if len(keep) < 2:
                continue
            k0, k1 = max(0, keep[0] - 1), min(len(b.xs) - 1, keep[-1] + 1)
            for k in range(k0, k1 + 1):  # it ends where it runs into a lake, just under the lake's surface
                lake = terrain.water_level(lakes, b.xs[k], b.zs[k])
                if lake is not None and b.beds[k] + terrain.STREAM_WATER_M < lake:
                    k1 = k
                    break
            if k1 - k0 < 1:
                continue
            pts = [v for k in range(k0, k1 + 1) for v in (b.xs[k] - ox, b.beds[k] + terrain.STREAM_WATER_M, b.zs[k] - oz)]
            out += ["", f'[node name="{_camel(b.name)}" type="Node3D" parent="Streams"]', 'script = ExtResource("stream")',
                    f"half_width = {_g(b.half_w + reach)}",
                    "points = PackedVector3Array(" + ", ".join(_g(v) for v in pts) + ")"]

    out += ["", '[node name="Buildings" type="Node3D" parent="."]']
    for b in s.buildings:
        out += ["", f'[node name="{b.name}" type="Node3D" parent="Buildings"]', f"transform = {_xform(*b.at, b.turn, y=y(*b.at))}",
                'script = ExtResource("house")', f"size = Vector3({', '.join(_g(v) for v in b.size)})",
                f"style = {STYLES[b.style]}", f"wall_color = {_color(b.wall)}", f"roof_color = {_color(b.roof)}",
                f"trim_color = {_color(b.trim)}"]
        if b.roofing != "auto":
            out.append(f"roofing = {ROOFINGS[b.roofing]}")
        if b.roof_height is not None:
            out.append(f"roof_height = {_g(b.roof_height)}")
        if b.door_offset is not None:
            out.append(f"door_offset = {_g(b.door_offset)}")
        if b.chimney:
            out.append("chimney = true")
        if b.shop_front:
            out.append("shop_front = true")
        if b.awning:
            out.append(f"awning_color = {_color(b.awning)}")

    out += ["", '[node name="Props" type="Node3D" parent="."]']
    seen: dict[str, int] = {}
    from . import seating
    for p, seated in zip(s.props, seating.seat_all(s.props, y, water)):
        seen[p.id] = seen.get(p.id, 0) + 1
        name = p.id if seen[p.id] == 1 else f"{p.id}_{seen[p.id]}"
        out += ["", f'[node name="{name}" parent="Props" instance=ExtResource("a_{p.id}")]',
                f"transform = {_xform_seated(p, seated, hover_out)}"]

    if s.boundaries:
        out += ["", '[node name="Boundaries" type="Node3D" parent="."]']
        for b in s.boundaries:
            sink = BOUNDARY_KINDS[b.kind].sink
            seg_n = gate_n = 0
            for asset, x, z, turn, stretch, height in boundary_pieces(b):
                if asset == GATE_ASSET:
                    gate_n += 1
                    name, gy = f"{_camel(b.name)}Gate{gate_n}", y(x, z)
                else:
                    seg_n += 1
                    name, gy = f"{_camel(b.name)}{seg_n}", y(x, z) - sink
                out += ["", f'[node name="{name}" parent="Boundaries" instance=ExtResource("a_{asset}")]',
                        f"transform = {_xform_stretched(x, z, turn, stretch, gy, height)}"]

    if scatter:
        out += ["", '[node name="GroundCover" type="Node3D" parent="."]', 'script = ExtResource("cover")',
                "assets = [" + ", ".join(f'ExtResource("a_{i}")' for i in scatter) + "]",
                "points = [" + ", ".join("PackedFloat32Array(" + ", ".join(_g(v) for pt in pts for v in pt) + ")"
                                         for pts in scatter.values()) + "]"]

    out += ["", '[node name="Connectors" type="Node3D" parent="."]']
    for c in s.connectors:
        out += ["", f'[node name="{c.name}" type="Marker3D" parent="Connectors"]', f"transform = {_xform(*c.at, 0, y=y(*c.at))}",
                f"metadata/width = {float(c.width)}", f'metadata/kind = "{c.kind}"']

    out += ["", '[node name="WalkPath" type="Path3D" parent="."]']
    if len(s.walk) >= 2:
        out.append('curve = SubResource("walk_curve")')
    out += ["", '[node name="Walks" type="Node3D" parent="."]']  # the walk paths in pieces, for the walker
    for k in range(len(pieces)):
        out += ["", f'[node name="Piece{k + 1}" type="Path3D" parent="Walks"]', f'curve = SubResource("piece_curve_{k + 1}")']
    out.append("")
    return "\n".join(out)
