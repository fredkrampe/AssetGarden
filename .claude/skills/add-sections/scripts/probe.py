"""Print the ground of grid cells and flood-test lakes, with the world's current heights (world.yaml + sections).

Run from the repo root:
    uv run python .claude/skills/add-sections/scripts/probe.py 3,8 4,8 ...          height grids, every 6 m
    uv run python .claude/skills/add-sections/scripts/probe.py 3,8 --step 4         ...every 4 m
    uv run python .claude/skills/add-sections/scripts/probe.py --lake 3,8 --levels 2.4 2.6 3   flood at these levels

Grids are in the section frame: columns x = -24..24 west to east, rows z = -24..24 north to south (row 0 is the
north edge). A lake prints its extent relative to the cell's centre, its size and depth, and flags it if the water
leaves its own tile (it must stay inside -24..24) or spills. Cells may be given as "3,8" or "3,-6".
"""
import argparse
import re
import sys

sys.path.insert(0, '.')
from assetgarden import world as W, terrain as T


def cell(s):
    c, r = s.split(',')
    return int(c), int(r)


def main():
    ap = argparse.ArgumentParser()
    # cells west of the village start with a minus ("-2,-11"): let argparse take them as values, not options
    ap._negative_number_matcher = re.compile(r'^-\d+(,-?\d+)?$|^-\d*\.\d+$')
    ap.add_argument('cells', nargs='*', type=cell)
    ap.add_argument('--step', type=float, default=6)
    ap.add_argument('--lake', type=cell, help='cell to flood')
    ap.add_argument('--levels', nargs='+', type=float, default=[])
    # cells may come anywhere, even after --levels: pull them out (all but the one after --lake) and put them
    # first, with a leading space so a negative column ("-2,6") doesn't read as an option
    argv, cells_first = sys.argv[1:], []
    rest = []
    for i, s in enumerate(argv):
        if re.match(r'^-?\d+,-?\d+$', s) and not (i and argv[i - 1] == '--lake'):
            cells_first.append(' ' + s)
        else:
            rest.append(' ' + s if re.match(r'^-\d+,-?\d+$', s) else s)
    a = ap.parse_args(cells_first + rest)
    cells, levels = a.cells, a.levels
    wd = W.load_world()
    g = W.terrain_world(wd, W.load_sections(wd))
    names = {tuple(s.grid): s.name for s in wd.sections}

    if a.lake:
        c, r = a.lake
        ox, oz = c * 48, -r * 48
        print(f'lake at {list(a.lake)} ({names.get(a.lake, "no section")}); lowest ground near the centre:',
              round(min(g.height(ox + x, oz + z) for x in range(-12, 13, 2) for z in range(-12, 13, 2)), 2))
        for lvl in levels:
            try:
                ar = T.flood(g, T.Lake(name='probe', at=a.lake, level=lvl))
            except ValueError as e:
                print(f'  {lvl:5.2f}  no lake: {e}')
                continue
            x0, z0, x1, z1 = ar.rect
            rel = [x0 - ox, z0 - oz, x1 - ox, z1 - oz]
            deep = lvl - min(g.height(ox + x, oz + z) for x in range(int(rel[0]), int(rel[2]) + 1, 2)
                             for z in range(int(rel[1]), int(rel[3]) + 1, 2))
            out = ' LEAVES ITS TILE' if min(rel) < -24 or max(rel) > 24 else ''
            print(f'  {lvl:5.2f}  x {rel[0]:6.1f}..{rel[2]:5.1f}  z {rel[1]:6.1f}..{rel[3]:5.1f}  '
                  f'{x1 - x0:.0f} x {z1 - z0:.0f} m, {deep:.1f} m deep{out}')

    n = int(48 // a.step)
    for c, r in cells:
        ox, oz = c * 48, -r * 48
        print(f'{[c, r]} {names.get((c, r), "(empty)")}')
        print('   x ->    ' + ''.join(f'{-24 + i * a.step:6.0f}' for i in range(n + 1)))
        for j in range(n + 1):
            z = -24 + j * a.step
            print(f'   z {z:5.0f} ' + ''.join(f'{g.height(ox + (-24 + i * a.step), oz + z):6.1f}'
                                                   for i in range(n + 1)))


if __name__ == '__main__':
    main()
