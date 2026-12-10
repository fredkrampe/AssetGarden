"""Helpers to lay out a world section: scatter props clear of paths, buildings, streams and water.

A section script imports this (`from gen import *`), builds a Layout, calls ground() (saves the skeleton YAML and
loads the world's ground with it), places props with put()/scatter()/cluster(), then save(). Run it from the repo
root with this folder on the path:
    PYTHONPATH=.claude/skills/add-sections/scripts uv run python path/to/my_section.py
See examples/ (reed_lough: lake, jetty, boat, bridge, building; manor_garden: buildings, boundaries, rows of props;
fairy_ring: a ring of props, hovering props; grey_crags: crags, dark woods).
Set pieces at the end of this file: bridge, stones_across, boardwalk, ring, reeds_along, along, crag, skirt.
"""
import math, random, sys
from pathlib import Path
sys.path.insert(0, '.')
from assetgarden import world as W, sections as S, terrain as T, footprint as F

SINK = {'boulder_01': 0.48, 'boulder_03': 0.44, 'boulder_02': 0.21, 'stones_01': 0.15}
# Small ground cover. A bigger prop (tree, bush, rock, bench) ignores these when it looks for room, so grass and
# flowers scattered first don't use up the space; cover still keeps its own spacing from other cover.
COVER = ('grass', 'flower', 'moss', 'fern', 'mushroom', 'heather', 'reeds', 'cotton_grass', 'clover')


def is_cover(a):
    return a.startswith(COVER)
_base = {}


def radius(a):
    """Half the wider side of the asset's footprint (its GLB). An asset not imported yet is guessed from the best
    thing its `ag run` has made so far (estimate()), so a section can be laid out while the GPU run goes on:
    re-run the section script once it is imported."""
    if a not in _base:
        glb = Path(f'godot/assets/{a}.glb')
        if glb.exists():
            b = F.base(glb)
            _base[a] = max(b['bw'], b['bd']) / 2
        else:
            _base[a], how = estimate(a)
            print(f'gen: {a} is not imported yet: radius {_base[a]:.2f} m from {how}; re-run once it is imported')
    return _base[a]


def _data_root():
    import yaml
    return Path((yaml.safe_load(open('config.yaml', encoding='utf-8')) or {}).get('data_root', 'D:/AssetGarden'))


def estimate(a):
    """(radius, where it came from) for an asset not imported yet, from the first of:
    - its cleaned GLB in the work folder (`clean/A.glb`: made, but QA or import not done): exact;
    - its raw mesh (`mesh/raw.glb`, unscaled), scaled so its longest side is size_m: right in proportion;
    - its concept cutouts (`concept/seed_N_cut.png`, minutes into the run), when they stand taller than wide: the
      widest of the seeds' bottom-band widths, scaled so the cutout's height is size_m, taken as square;
    - half its size_m. size_m is the longest side: right for a low, long thing (a log, a cart, a heap), whose
      longest side lies on the ground and whose depth a picture can't show, but a mast or tower 7 m tall would get
      a 3.5 m radius: that is why the cutouts are used for tall things."""
    size = manifest_size(a)
    work = _data_root() / 'assets' / a
    clean = work / 'clean' / f'{a}.glb'
    if clean.exists():
        b = F.base(clean)
        return max(b['bw'], b['bd']) / 2, 'its cleaned GLB'
    if size is None:
        raise FileNotFoundError(f'{a}: no godot/assets/{a}.glb and no size_m in assets/*.yaml: give put() an r=')
    raw = work / 'mesh' / 'raw.glb'
    if raw.exists():
        pts = F.points(raw)
        long = max(max(p[i] for p in pts) - min(p[i] for p in pts) for i in range(3))
        b = F.base(raw)
        return max(b['bw'], b['bd']) / 2 * size / long, f'its raw mesh scaled to size_m {size:g}'
    cuts = sorted((work / 'concept').glob('seed_*_cut.png'))
    widths = [w for w in (_cut_base(p) for p in cuts) if w]
    if widths:
        return max(widths) * size / 2, f'its concept cutouts scaled to size_m {size:g}'
    if cuts:
        return size / 2, f'half its size_m {size:g} (its concept is not tall, so its longest side lies on the ground)'
    return size / 2, f'half its size_m {size:g} (nothing made yet: a generous guess for a tall thing)'


def _cut_base(path):
    """The bottom-band width of a concept cutout's opaque part (10% of its height, like footprint.base), as a share
    of the part's height; None if the cutout has no alpha, nothing opaque, or is not clearly taller than wide (a
    low thing's depth can't be seen in a picture, so it is left to size_m)."""
    from PIL import Image
    im = Image.open(path)
    if im.mode != 'RGBA':
        return None
    al = im.getchannel('A').point(lambda v: 255 if v > 128 else 0)
    box = al.getbbox()
    if not box:
        return None
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    if h < 1.2 * w:
        return None
    band = al.crop((x0, y1 - max(1, h // 10), x1, y1)).getbbox()
    return (band[2] - band[0]) / h if band else None


def manifest_size(a):
    """The size_m of asset `a` in assets/*.yaml, or None."""
    import re
    for f in Path('assets').glob('*.yaml'):
        m = re.search(r'\{\s*id:\s*' + re.escape(a) + r'\s*,[^\n]*?size_m:\s*([\d.]+)', f.read_text(encoding='utf-8'))
        if m:
            return float(m.group(1))
    return None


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
        self.placed = []  # (x, z, r, is cover)
        self.props = []
        self.path = W.section_file(name)

    def ground(self):
        """Save the skeleton and load the world's ground with it."""
        S.save(self.sec, self.path)
        wd = W.load_world()
        self.g = W.terrain_world(wd, W.load_sections(wd))
        e = next(s for s in wd.sections if s.name == self.name)
        self.ox, self.oz = W.origin(e)
        self._check_lake(wd)

    def _check_lake(self, wd):
        """`lake=` only tells placement where the water is: the water itself comes from a lake in world.yaml
        (register.yaml `lakes:`). Stop if none at this level lies over the tile; warn of one it has not been told."""
        here = []
        for lk in wd.terrain.lakes:
            try:
                area = T.flood(self.g, lk)
            except ValueError:
                continue  # dry or spilling: the world check says so
            m = T.LAKE_STEP_M * 1.5  # the box's pad past the last wet sample
            x0, z0, x1, z1 = area.rect
            if x0 + m < self.ox + 24 and x1 - m > self.ox - 24 and z0 + m < self.oz + 24 and z1 - m > self.oz - 24:
                here.append(area)
        if self.lake is not None and not any(abs(a.level - self.lake) < 0.05 for a in here):
            have = ', '.join(f'{a.name} at {a.level:g} m' for a in here) or 'none'
            sys.exit(f'{self.name}: lake={self.lake:g}, but no lake in world.yaml lies over this tile at that level '
                     f'(over it: {have}). Add it under `lakes:` in register.yaml and run register.py, or the '
                     'section gets no water')
        if self.lake is None and here:
            print(f'  lake: {", ".join(a.name for a in here)} ({here[0].level:g} m) lies over this tile, but the '
                  'Layout has no lake=: props may be placed in the water')

    def h(self, x, z):
        return self.g.height(self.ox + x, self.oz + z)

    def clear(self, x, z, r, walk_m=1.2, edge=23.6, wet=False, lake_margin=0.12, others=True, gap=0.0, cover=False):
        """Whether a prop of radius r fits at (x, z). `cover`: the prop is small ground cover (see COVER); a prop that
        is not ignores the cover already placed."""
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
            for px, pz, pr, pc in self.placed:
                if pc and not cover:
                    continue
                if math.dist((x, z), (px, pz)) < max(gap, r + pr):
                    return False
        return True

    def put(self, a, x, z, turn=0.0, scale=1.0, y=None, r=None):
        if y is None:
            y = -SINK.get(a, 0) * scale
        self.props.append([a, round(x, 2), round(z, 2), round(turn, 1), round(scale, 2), round(y, 2)])
        self.placed.append((x, z, (radius(a) if r is None else r) * scale, is_cover(a)))

    def scatter(self, ids, n, area=None, scale=(0.8, 1.2), gap=1.0, tries=60, **kw):
        """n props from `ids` (list or {id: weight}) at random spots in `area` (x0, z0, x1, z1) or a predicate.
        Prints a `scatter:` warning when it places under 60% of n (batch.py shows it): the area is too full, the gap
        too wide for it, or the predicate too narrow."""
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
                if self.clear(x, z, radius(a) * s, gap=gap, cover=is_cover(a), **kw):
                    self.put(a, x, z, self.rng.uniform(-180, 180), s)
                    done += 1
                    break
        if n >= 3 and done < 0.6 * n:
            names = ', '.join(sorted(set(pool)))
            print(f'  scatter: placed {done} of {n} {names} (gap {gap:g}): too full, gap too wide or area too narrow')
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


# --- set pieces shared by many sections -------------------------------------------------------------------------

def _crossing(a, b, line):
    """The point on walk segment a-b nearest to `line` (where the walk crosses a stream)."""
    best = None
    for i in range(1, 400):
        t = i / 400
        p = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
        d = seg_dist(p, line)
        if best is None or d < best[0]:
            best = (d, p)
    return best[1]


def bridge(L, a, b, stream, asset='bridge_stone', scale=1.3):
    """A bridge where the walk segment a-b crosses `stream` (points), seated by the lower bank."""
    bx, bz = _crossing(a, b, stream)
    tb = turn_along(a, b)
    r = math.radians(tb)
    ends = [L.h(bx + k * 2.6 * math.cos(r), bz - k * 2.6 * math.sin(r)) for k in (-1, 1)]
    L.put(asset, bx, bz, tb, scale, min(ends) - L.h(bx, bz) - 0.85)
    print('  bridge at', round(bx, 2), round(bz, 2), 'ends', [round(e, 2) for e in ends], 'bed', round(L.h(bx, bz), 2))
    return bx, bz


def stones_across(L, a, b, stream, width, n=5, y=0.22, scale=1.1):
    """Stepping stones where the walk segment a-b crosses `stream`, every top at one height just out of the water."""
    cx, cz = _crossing(a, b, stream)
    d = math.dist(a, b)
    ux, uz = (b[0] - a[0]) / d, (b[1] - a[1]) / d
    span = width + 1.2
    top = L.h(cx, cz) + y
    for k in range(n):
        s = -span / 2 + span * k / (n - 1)
        x, z = cx + ux * s, cz + uz * s
        L.put('stepping_stone_01', x, z, L.rng.uniform(-180, 180), scale, max(-0.05, top - L.h(x, z)))
    print('  stepping stones at', round(cx, 2), round(cz, 2))


def boardwalk(L, line, deck=None, piece=4.0, overlap=0.3):
    """boardwalk_01 pieces end to end along `line` (a stretch of a walk), every deck at one height: by default 0.4 m
    over the lake, or (no lake) 0.45 m over the lowest ground under it. Leave the path's dirt surface off this
    stretch (docs/sections.md, "Boardwalks over marsh"). Returns the deck height."""
    spots = []
    for a, b in zip(line, line[1:]):
        n = max(1, math.ceil(math.dist(a, b) / (piece - overlap)))
        for i in range(n):
            t = (i + 0.5) / n
            spots.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, turn_along(a, b)))
    gs = [L.h(x, z) for x, z, _ in spots]
    if deck is None:
        deck = L.lake + 0.4 if L.lake is not None else min(gs) + 0.45
    for (x, z, t), g in zip(spots, gs):
        L.put('boardwalk_01', x, z, t, 1.0, min(0.0, deck - 0.49 - g))
    print('  boardwalk:', len(spots), 'pieces, deck', round(deck, 2), 'ground', round(min(gs), 2), '-', round(max(gs), 2))
    return deck


def ring(L, asset, cx, cz, r, n, start=0.0, scale=(1.0, 1.0), face_in=True, y=None, skip=None):
    """n props evenly round a circle; `skip(x, z)` leaves a spot out."""
    for i in range(n):
        a = math.radians(start + 360 * i / n)
        x, z = cx + r * math.cos(a), cz + r * math.sin(a)
        if skip and skip(x, z):
            continue
        t = math.degrees(math.atan2(cx - x, cz - z)) if face_in else L.rng.uniform(-180, 180)
        L.put(asset, x, z, t, L.rng.uniform(*scale), y)


def reeds_along(L, stream, width, walks, per=4, asset='reeds_01'):
    """Clumps of reeds just off both banks of a stream, kept off the walks."""
    off = width / 2 + 0.5
    for i, (p, q) in enumerate(zip(stream, stream[1:])):
        d = math.dist(p, q)
        n = max(1, int(per * d / 8))
        for k in range(n):
            t = (k + 0.5) / n
            x, z = p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t
            nx, nz = -(q[1] - p[1]) / d, (q[0] - p[0]) / d
            s = off if (i + k) % 2 else -off
            rx, rz = x + nx * s, z + nz * s
            if abs(rx) < 23.5 and abs(rz) < 23.5 and all(seg_dist((rx, rz), w) > 2.0 for w in walks):
                L.put(asset, rx, rz, L.rng.uniform(-180, 180), L.rng.uniform(0.9, 1.25))


def along(L, asset, line, every, side, start=0.0, y=None, scale=1.0):
    """Props every `every` metres along a polyline, `side` metres off it (alternating sides if side < 0)."""
    d_total, k, nxt = 0.0, 0, start
    for a, b in zip(line, line[1:]):
        seg = math.dist(a, b)
        ux, uz = (b[0] - a[0]) / seg, (b[1] - a[1]) / seg
        while nxt <= d_total + seg:
            t = nxt - d_total
            s = abs(side) * (1 if side > 0 or k % 2 == 0 else -1)
            x, z = a[0] + ux * t - uz * s, a[1] + uz * t + ux * s
            L.put(asset, x, z, L.rng.uniform(-180, 180), scale, y)
            k += 1
            nxt += every
        d_total += seg


def crag(L, cx, cz, r, n, scale=(2.2, 4.2), ids=('boulder_01', 'boulder_03', 'boulder_01', 'boulder_02'), walk_m=1.0,
         tries=80):
    """A crag: n great boulders crowded together (they may overlap) within r of (cx, cz), the biggest in the middle
    (up to 1.35x the scale range there), kept off walks, paths, streams and water. Scale 2-4 reads as a lone rock,
    3-6 as a crag; trees scattered later keep clear of the stones' bases."""
    done = 0
    for k in range(n):
        a = ids[k % len(ids)]
        for _ in range(tries):
            d = r * math.sqrt(L.rng.random())
            t = L.rng.uniform(0, 2 * math.pi)
            x, z = cx + d * math.cos(t), cz + d * math.sin(t)
            s = L.rng.uniform(*scale) * 1.35 * (1 - 0.35 * d / max(r, 0.01))
            if L.clear(x, z, radius(a) * s * 0.8, walk_m=walk_m, others=False):
                L.put(a, x, z, L.rng.uniform(-180, 180), s)
                done += 1
                break
    return done


def skirt(L, cx, cz, r0, r1, n, scale=(0.6, 1.6), gap=1.2):
    """Fallen boulders and stones lying round a crag, between r0 and r1 from it."""
    return L.scatter({'boulder_01': 2, 'boulder_02': 3, 'boulder_03': 2, 'stones_01': 3}, n,
                     lambda x, z: r0 < math.dist((x, z), (cx, cz)) < r1, scale=scale, gap=gap)
