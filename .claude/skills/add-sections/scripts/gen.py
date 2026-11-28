"""Helpers to lay out a world section: scatter props clear of paths, buildings, streams and water.

A section script imports this (`from gen import *`), builds a Layout, calls ground() (saves the skeleton YAML and
loads the world's ground with it), places props with put()/scatter()/cluster(), then save(). Run it from the repo
root with this folder on the path:
    PYTHONPATH=.claude/skills/add-sections/scripts uv run python path/to/my_section.py
See examples/ (reed_lough: lake, jetty, boat, bridge, building; manor_garden: buildings, boundaries, rows of props;
fairy_ring: a ring of props, hovering props).
"""
import math, random, sys
from pathlib import Path
sys.path.insert(0, '.')
from assetgarden import world as W, sections as S, terrain as T, footprint as F

SINK = {'boulder_01': 0.48, 'boulder_03': 0.44, 'boulder_02': 0.21, 'stones_01': 0.15}
_base = {}


def radius(a):
    if a not in _base:
        b = F.base(Path(f'godot/assets/{a}.glb'))
        _base[a] = max(b['bw'], b['bd']) / 2
    return _base[a]


def seg_dist(p, line):
    return S._line_dist(p, line)[0] if len(line) > 1 else math.dist(p, line[0])


class Layout:
    def __init__(self, name, theme, surfaces, connectors, walk, walks=(), streams=(), buildings=(), boundaries=(),
                 lake=None, seed=1):
        self.name = name
        self.sec = S.Section(name=name, theme=theme, surfaces=list(surfaces), connectors=list(connectors),
                             walk=walk, walks=list(walks), streams=list(streams), buildings=list(buildings),
                             boundaries=list(boundaries), props=[])
        self.lake = lake  # water level, or None
        self.rng = random.Random(seed)
        self.placed = []  # (x, z, r)
        self.props = []
        self.path = W.section_file(name)

    def ground(self):
        """Save the skeleton and load the world's ground with it."""
        S.save(self.sec, self.path)
        wd = W.load_world()
        self.g = W.terrain_world(wd, W.load_sections(wd))
        e = next(s for s in wd.sections if s.name == self.name)
        self.ox, self.oz = W.origin(e)

    def h(self, x, z):
        return self.g.height(self.ox + x, self.oz + z)

    def clear(self, x, z, r, walk_m=1.2, edge=23.6, wet=False, lake_margin=0.12, others=True, gap=0.0):
        if abs(x) > edge - r or abs(z) > edge - r:
            return False
        for ln in [self.sec.walk] + self.sec.walks:
            if seg_dist((x, z), ln) < r + walk_m:
                return False
        for s in self.sec.surfaces:
            if seg_dist((x, z), s.points) < r + s.width / 2 + 0.3:
                return False
        for st in self.sec.streams:
            if seg_dist((x, z), st.points) < r + st.width / 2 + 1.0:
                return False
        for b in self.sec.buildings:
            w, _, d = b.size
            a = math.radians(b.turn)
            dx, dz = x - b.at[0], z - b.at[1]
            lx = dx * math.cos(a) - dz * math.sin(a)
            lz = dx * math.sin(a) + dz * math.cos(a)
            if abs(lx) < w / 2 + 1.5 + r and abs(lz) < d / 2 + 1.5 + r:
                return False
        for bd in self.sec.boundaries:
            if seg_dist((x, z), bd.points) < r + 0.8:
                return False
        if self.lake is not None and not wet and self.h(x, z) < self.lake + lake_margin:
            return False
        if others:
            for px, pz, pr in self.placed:
                if math.dist((x, z), (px, pz)) < max(gap, r + pr):
                    return False
        return True

    def put(self, a, x, z, turn=0.0, scale=1.0, y=None, r=None):
        if y is None:
            y = -SINK.get(a, 0) * scale
        self.props.append([a, round(x, 2), round(z, 2), round(turn, 1), round(scale, 2), round(y, 2)])
        self.placed.append((x, z, (radius(a) if r is None else r) * scale))

    def scatter(self, ids, n, area=None, scale=(0.8, 1.2), gap=1.0, tries=60, **kw):
        """n props from `ids` (list or {id: weight}) at random spots in `area` (x0, z0, x1, z1) or a predicate."""
        if isinstance(ids, dict):
            pool = [a for a, w in ids.items() for _ in range(w)]
        else:
            pool = list(ids)
        area = area or (-23.5, -23.5, 23.5, 23.5)
        done = 0
        for _ in range(n):
            a = self.rng.choice(pool)
            for _ in range(tries):
                if callable(area):
                    x, z = self.rng.uniform(-23.5, 23.5), self.rng.uniform(-23.5, 23.5)
                    if not area(x, z):
                        continue
                else:
                    x, z = self.rng.uniform(area[0], area[2]), self.rng.uniform(area[1], area[3])
                s = self.rng.uniform(*scale)
                if self.clear(x, z, radius(a) * s, gap=gap, **kw):
                    self.put(a, x, z, self.rng.uniform(-180, 180), s)
                    done += 1
                    break
        return done

    def cluster(self, ids, n, cx, cz, spread, **kw):
        return self.scatter(ids, n, (cx - spread, cz - spread, cx + spread, cz + spread), **kw)

    def save(self):
        self.sec = self.sec.model_copy(update={'props': [S.Prop(id=p[0], x=p[1], z=p[2], turn=p[3], scale=p[4],
                                                                y=p[5]) for p in self.props]})
        S.save(self.sec, self.path)
        print(self.name, len(self.props), 'props')


def surf(name, width, pts, kind='dirt', ruts=False):
    return S.Surface(name=name, kind=kind, width=width, ruts=ruts, points=pts)


def conn(name, at, width=2, kind='path'):
    return S.Connector(name=name, at=at, width=width, kind=kind)


def turn_along(a, b):
    return math.degrees(math.atan2(-(b[1] - a[1]), b[0] - a[0]))


def face(frm, to):
    """turn so an asset at `frm` faces `to` (assets face +z at turn 0)."""
    return math.degrees(math.atan2(to[0] - frm[0], to[1] - frm[1]))
