"""Fill the bare squares fill.py finds: add a scatter block for them to a section script, before its L.save().

Run from the repo root, after generating the section:
    uv run python .claude/skills/add-sections/scripts/fillin.py $SCRATCH/bNN/s_NAME.py \
        --trees tree_oak_01,tree_oak_02 --bushes bush_01,bush_hawthorn [--per 2,4] [--skip "X,Z;..."] [--dry-run]

It runs fill.py's check on the section the script makes (s_NAME.py makes NAME), then writes, before the
script's one `L.save()` line, a loop over the bare squares' corners that scatters --per trees and bushes in each
(defaults 2 trees, 4 bushes; trees first, so bushes don't take their room). Regenerate the section (batch.py) and
run fill.py again: a square scatter could not fill (a path or a pond in it, or inside a closed fence or wall,
where scatter never places) stays bare, so look at it by hand.
Each run adds its own block, so a second run fills only what the first left bare. --skip "X,Z;X,Z" leaves the
squares centred there open (a green, a yard, a fair ground): give the centres fill.py prints in its bare list.
fill.py counts an asset not imported yet as 0 m tall, so a square holding one shows bare until it is imported.
"""
import argparse
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
sys.path.insert(0, '.')
import fill  # noqa: E402
from assetgarden import world as W  # noqa: E402


def join_skip(argv):
    """`--skip -4,-4;...` as `--skip=-4,-4;...`: argparse takes a value starting with '-' for an option."""
    out = list(argv)
    for i, arg in enumerate(out[:-1]):
        if arg == '--skip':
            out[i:i + 2] = [f'--skip={out[i + 1]}']
            break
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('script', type=Path)
    ap.add_argument('--trees', required=True, help='asset ids, comma separated')
    ap.add_argument('--bushes', default='', help='asset ids, comma separated')
    ap.add_argument('--per', default='2,4', help='trees,bushes per square (default 2,4)')
    ap.add_argument('--cell', type=float, default=8.0)
    ap.add_argument('--skip', default='', help='bare squares to leave open, by the centre fill.py prints: "4,12;12,12"')
    ap.add_argument('--dry-run', action='store_true')
    a = ap.parse_args(join_skip(sys.argv[1:]))

    m = re.fullmatch(r's_(\w+)\.py', a.script.name)
    if not m:
        sys.exit(f'{a.script.name}: expected a section script named s_NAME.py')
    name = m.group(1)
    src = a.script.read_text(encoding='utf-8')
    if src.count('\nL.save()') != 1:
        sys.exit(f'{a.script}: needs exactly one "L.save()" line to put the block before')
    trees = [t for t in a.trees.split(',') if t]
    bushes = [b for b in a.bushes.split(',') if b]
    for asset in trees + bushes:
        if not Path(f'godot/assets/{asset}.glb').exists():
            sys.exit(f'{asset}: not imported (godot/assets/{asset}.glb)')
    n_trees, n_bushes = (int(v) for v in a.per.split(','))

    wd = W.load_world()
    loaded = W.load_sections(wd)
    if name not in loaded:
        sys.exit(f'{name}: not generated yet (run batch.py first)')
    ground = W.terrain_world(wd, loaded)
    lakes = W.lake_areas(wd, ground)
    entry = next(e for e in wd.sections if e.name == name)
    ox, oz = W.origin(entry)
    bare = fill.report(name, loaded[name], ground, lakes, ox, oz, a.cell, 2.0)
    skip = {tuple(float(v) for v in s.split(',')) for s in a.skip.split(';') if s.strip()}
    left = [(x, z) for x, z, _ in bare if (x, z) in skip]
    unknown = skip - {(x, z) for x, z, _ in bare}
    if unknown:
        print(f'--skip: no bare square centred at {"; ".join(f"{x:g},{z:g}" for x, z in sorted(unknown))}')
    bare = [b for b in bare if (b[0], b[1]) not in skip]
    if left:
        print(f'leaving open: {"; ".join(f"{x:g},{z:g}" for x, z in left)}')
    if not bare:
        print(f'{name}: no bare squares; nothing to add')
        return
    half = a.cell / 2
    corners = ', '.join(f'({x - half:g}, {z - half:g})' for x, z, _ in bare)
    block = [f'# fill-in for the {len(bare)} bare squares fill.py found (fillin.py)',
             f'for x0, z0 in ({corners},):',
             f'    L.scatter({trees!r}, {n_trees}, (x0, z0, x0 + {a.cell:g}, z0 + {a.cell:g}), scale=(0.85, 1.2), gap=2.5)']
    if bushes and n_bushes:
        block.append(f'    L.scatter({bushes!r}, {n_bushes}, (x0, z0, x0 + {a.cell:g}, z0 + {a.cell:g}), '
                     f'scale=(0.6, 1.0), gap=1.6)')
    text = '\n'.join(block) + '\n'
    print(f'\n{a.script.name}: adding before L.save():\n{text}')
    if a.dry_run:
        print('(dry run: script not changed)')
        return
    a.script.write_text(src.replace('\nL.save()', '\n' + text + 'L.save()'), encoding='utf-8', newline='\n')
    print(f'now regenerate: uv run python .claude/skills/add-sections/scripts/batch.py {a.script.parent} {name} --no-check')


if __name__ == '__main__':
    main()
