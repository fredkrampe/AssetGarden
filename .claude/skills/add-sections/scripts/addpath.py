"""Add a footpath to an existing section, keeping the rest of its layout: surface, walk, edge connector, and the
props in its way taken out.

    uv run python .claude/skills/add-sections/scripts/addpath.py SECTION --points X,Z X,Z ... [--name NAME]
        [--width 1.6] [--kind dirt] [--ruts] [--from-head] [--dry-run]

The points run in order; each end must lie on the tile edge (|x| or |z| = 24: a connector is added there, width
2, kind path) or within 1.5 m of one of the section's walks (where the new walk joins it). Props within their
radius + half the path's width + 0.5 m of it are dropped, and listed. It refuses a path name the section already
has, unless --from-head, which starts from the committed file (git HEAD) so the script can be run again while
you move the path about.

Afterwards it prints the section's problems from the world check that concern it (walks that don't join, a
walk through a boundary), and what to run next: a neighbour that the new connector faces needs a connector at
the same place (match.py), and batch.py --no-gen checks connectors, the world and slopes.
"""
import argparse, math, re, subprocess, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, '.')
import gen
from assetgarden import world as W, sections as S

EDGE = 24.0


def pt(text):
    x, z = (float(v) for v in text.split(','))
    return [x, z]


def edge_name(p):
    x, z = p
    if abs(z + EDGE) < 1e-6:
        return 'North'
    if abs(z - EDGE) < 1e-6:
        return 'South'
    if abs(x - EDGE) < 1e-6:
        return 'East'
    if abs(x + EDGE) < 1e-6:
        return 'West'
    return None


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('section')
    ap.add_argument('--points', nargs='*', default=[], help='X,Z X,Z ... (section frame; negatives are fine)')
    ap.add_argument('--name', default=None, help='surface name (default: <first edge>_path, lower case)')
    ap.add_argument('--width', type=float, default=1.6)
    ap.add_argument('--kind', default='dirt', choices=['dirt', 'grass', 'cobbles'])
    ap.add_argument('--ruts', action='store_true', help='wheel ruts (for a track; footpaths have none)')
    ap.add_argument('--from-head', action='store_true', help='start from the committed file (git HEAD)')
    ap.add_argument('--dry-run', action='store_true', help='print what would change; write nothing')
    # take the points out first: argparse reads "-14,-2" as an option
    argv, raw = sys.argv[1:], []
    if '--points' in argv:
        k = argv.index('--points')
        j = k + 1
        while j < len(argv) and re.match(r'^-?[\d.]+,-?[\d.]+$', argv[j]):
            raw.append(argv[j])
            j += 1
        argv = argv[:k] + argv[j:]
    a = ap.parse_args(argv)
    a.points = [pt(s) for s in raw + a.points]
    if not a.points:
        sys.exit('--points X,Z X,Z ... is needed')

    path = W.section_file(a.section)
    if not path.exists():
        sys.exit(f'{a.section}: no {path}')
    if a.from_head:
        rel = path.resolve().relative_to(Path('.').resolve()).as_posix()
        text = subprocess.run(['git', 'show', f'HEAD:{rel}'], capture_output=True, text=True, encoding='utf-8',
                              check=True).stdout
        tmp = path.with_suffix('.head.yaml')
        tmp.write_text(text, encoding='utf-8', newline='\n')
        sec = S.load(tmp)
        tmp.unlink()
    else:
        sec = S.load(path)

    pts = a.points
    if len(pts) < 2:
        sys.exit('a path needs at least two points')
    walks = [sec.walk] + list(sec.walks)
    new_conns = []
    for end in (pts[0], pts[-1]):
        side = edge_name(end)
        if side:
            taken = {c.name for c in sec.connectors} | {c.name for c in new_conns}
            name = side if side not in taken else next(f'{side}{k}' for k in range(2, 9) if f'{side}{k}' not in taken)
            if any(math.dist(c.at, end) < 3 for c in sec.connectors):
                sys.exit(f'{end}: there is already a connector within 3 m')
            new_conns.append(gen.conn(name, end))
        else:
            d = min(gen.seg_dist(tuple(end), w) for w in walks if len(w) > 1)
            if d > S.JOIN_M:
                sys.exit(f'{end}: neither on the tile edge nor within {S.JOIN_M:g} m of a walk (nearest {d:.1f} m)')
    if not new_conns and not a.dry_run:
        print('note: neither end is on the edge, so no connector is added (a path between two walks)')

    name = a.name or ((edge_name(pts[-1]) or edge_name(pts[0]) or 'new').lower() + '_path')
    if any(s.name == name for s in sec.surfaces):
        sys.exit(f'{a.section} already has a surface {name!r}: pick another --name, or use --from-head to redo it')

    keep, drop = [], []
    for p in sec.props:
        r = gen.radius(p.id) * p.scale
        (drop if gen.seg_dist((p.x, p.z), pts) < r + a.width / 2 + 0.5 else keep).append(p)
    new = sec.model_copy(update={
        'surfaces': sec.surfaces + [gen.surf(name, a.width, pts, kind=a.kind, ruts=a.ruts)],
        'connectors': sec.connectors + new_conns,
        'walks': list(sec.walks) + [pts],
        'props': keep})

    print(f'{a.section}: path {name} ({a.width:g} m {a.kind}) through {len(pts)} points, '
          f'{sum(math.dist(p, q) for p, q in zip(pts, pts[1:])):.0f} m')
    for c in new_conns:
        print(f'  connector {c.name} at {c.at}')
    print(f'  dropped {len(drop)} prop(s)' + (': ' + ', '.join(f'{p.id} [{p.x:g}, {p.z:g}]' for p in drop)
                                              if drop else ''))
    mine = [q for q in new.problems() if a.section in q or 'walk' in q or 'boundary' in q]
    for q in mine:
        print(f'  !! {q}')
    if a.dry_run:
        print('  (dry run: nothing written)')
        return
    S.save(new, path)
    print(f'  wrote {path}')
    if new_conns:
        print('next: a built neighbour across that edge needs a connector at the same offset (run match.py); '
              'then `batch.py $SCRATCH --no-gen` for connectors, the world check and slopes')


if __name__ == '__main__':
    main()
