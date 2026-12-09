"""Where a section is bare: tall props per 8 m square, flagging open land with nothing tall on it.

    uv run python .claude/skills/add-sections/scripts/fill.py NAME [NAME ...] [--cell 8] [--tall 2.0]

For each section it prints a grid of squares (rows north to south, columns west to east). Each square shows
`tall/low`: props at least --tall m high (trees, buildings, big statues; a building counts as one) and props
0.7 m to that height (bushes, rocks, gravestones). A square mostly water shows `~~`, mostly paths, yards, streams
or buildings `==`. On mostly open land, a square with nothing tall or low is marked `!` (bare) and listed below the
grid with its centre: that's the empty patch a render shows as bald ground. One with only low props is marked
`.` (thin): fine on a heath or a lawn, a gap in a wood. Small cover (grass, flowers) is not counted: it doesn't
show from a distance.

Heights come from each asset's GLB times the prop's scale. Run it after generating, before rendering.
"""
import argparse, math, sys
from pathlib import Path
sys.path.insert(0, '.')
from assetgarden import world as W, sections as S, terrain as T, footprint as F

LOW_M = 0.7
_height = {}


def height(a):
    if a not in _height:
        p = Path(f'godot/assets/{a}.glb')
        try:
            ys = [v[1] for v in F.points(p)]
            _height[a] = max(ys) - min(ys) if ys else 0.0
        except (OSError, ValueError):
            _height[a] = 0.0
    return _height[a]


def in_building(b, x, z, pad=0.0):
    w, _, d = b.size
    a = math.radians(b.turn)
    dx, dz = x - b.at[0], z - b.at[1]
    lx = dx * math.cos(a) - dz * math.sin(a)
    lz = dx * math.sin(a) + dz * math.cos(a)
    return abs(lx) < w / 2 + pad and abs(lz) < d / 2 + pad


def report(name, sec, ground, lakes, ox, oz, cell, tall_m):
    n = int(round(48 / cell))
    tall = [[0] * n for _ in range(n)]
    low = [[0] * n for _ in range(n)]

    def square(x, z):
        return min(n - 1, max(0, int((z + 24) // cell))), min(n - 1, max(0, int((x + 24) // cell)))

    for p in sec.props:
        h = height(p.id) * p.scale
        r, c = square(p.x, p.z)
        if h >= tall_m:
            tall[r][c] += 1
        elif h >= LOW_M:
            low[r][c] += 1
    for b in sec.buildings:
        r, c = square(*b.at)
        tall[r][c] += 1

    lines = [sec.walk] + sec.walks
    bare = []
    thin = 0
    rows = []
    for r in range(n):
        out = []
        for c in range(n):
            x0, z0 = -24 + c * cell, -24 + r * cell
            wet = taken = total = 0
            for i in range(int(cell)):
                for j in range(int(cell)):
                    x, z = x0 + i + 0.5, z0 + j + 0.5
                    total += 1
                    wx, wz = ox + x, oz + z
                    lv = T.water_level(lakes, wx, wz)
                    if lv is not None and ground.height(wx, wz) < lv:
                        wet += 1
                    elif (any(S._line_dist((x, z), s.points)[0] < s.width / 2 + 0.3 for s in sec.surfaces
                              if len(s.points) > 1)
                          or any(S._line_dist((x, z), st.points)[0] < st.width / 2 + 0.5 for st in sec.streams
                                 if len(st.points) > 1)
                          or any(len(w) > 1 and S._line_dist((x, z), w)[0] < 1.0 for w in lines)
                          or any(in_building(b, x, z, 0.5) for b in sec.buildings)):
                        taken += 1
            if wet / total > 0.5:
                out.append('   ~~   ')
            elif (wet + taken) / total > 0.5:
                out.append('   ==   ')
            elif tall[r][c] == 0 and low[r][c] == 0:
                out.append('!  0/0  ')
                bare.append((x0 + cell / 2, z0 + cell / 2, 1 - (wet + taken) / total))
            elif tall[r][c] == 0:
                out.append(f'.{0:>3}/{low[r][c]:<2} ')
                thin += 1
            else:
                out.append(f' {tall[r][c]:>3}/{low[r][c]:<2} ')
        rows.append(f'  z {-24 + r * cell:>+4.0f} ' + ''.join(out))

    print(f'{name}: tall (>= {tall_m:g} m) / low per {cell:g} m square (x, z: its west and north edges)')
    print('     x   ' + ''.join(f'{-24 + c * cell:>+4.0f}    ' for c in range(n)))
    print('\n'.join(rows))
    print(f'  {len(bare)} bare, {thin} thin (low props only)')
    for x, z, op in bare:
        print(f'    bare [{x:+.0f}, {z:+.0f}]  x {x - cell / 2:+.0f}..{x + cell / 2:+.0f}, z {z - cell / 2:+.0f}..'
              f'{z + cell / 2:+.0f}: nothing tall or low on {op:.0%} open land')
    return bare


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('names', nargs='+')
    ap.add_argument('--cell', type=float, default=8.0, help='square size in metres (48 / cell squares a side)')
    ap.add_argument('--tall', type=float, default=2.0, help='height in metres that counts as tall')
    a = ap.parse_args()
    wd = W.load_world()
    loaded = W.load_sections(wd)
    ground = W.terrain_world(wd, loaded)
    lakes = W.lake_areas(wd, ground)
    entries = {e.name: e for e in wd.sections}
    for k, name in enumerate(a.names):
        if name not in entries:
            sys.exit(f'{name}: not in world.yaml')
        ox, oz = W.origin(entries[name])
        if k:
            print()
        report(name, loaded[name], ground, lakes, ox, oz, a.cell, a.tall)


if __name__ == '__main__':
    main()
