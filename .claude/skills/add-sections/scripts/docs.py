"""Write the docs for a batch: section rows, lake entries, and the "to <name>" links on the neighbours' rows.

Run from the repo root (after the sections are generated):
    uv run python .claude/skills/add-sections/scripts/docs.py SPEC.yaml [--dry-run]

SPEC.yaml:
    rows:                      # the description column of each new section's row in "## Sections"; the grid and
      raven_tor: "a granite tor high above the barrow (`woods`, 20 m): ..."   # connectors columns are built from
      fern_cleft: "..."        # world.yaml and the section file, e.g. "south (path, 2 m, to barrow_down), east ..."
    lakes:                     # a comment for each new lake: the world.yaml entry goes into the "## Lakes" block
      mirk_pool: "Mirk Pool: a hollow at 1.5 m under the crags, ...; about 34 x 28 m, 1.2 m deep"

A row already in the table is replaced; new rows go at the end of the table. Every connector of a new section that
faces a built section gets ", to <new>" added on that neighbour's row (its "north (path, 2 m)" entry for the
facing edge), unless that entry already names somewhere. Lake comments are wrapped to the block's layout.
"""
import re
import sys
import textwrap

import yaml

DOC = 'docs/sections.md'
COL = 55  # where lake comments start in the "## Lakes" block
WIDTH = 118


def wrap(text, width):
    """Wrap a comment without splitting "[8, 8]" or "28 m" across lines."""
    nb = '\ue000'  # a private-use character: textwrap breaks on no-break spaces, not on this
    text = re.sub(r'\[[^\]]*\]', lambda m: m.group(0).replace(' ', nb), text)
    text = re.sub(r'(\d) (m|x)\b', lambda m: m.group(1) + nb + m.group(2), text)
    text = re.sub(r'\b(x) (\d)', lambda m: m.group(1) + nb + m.group(2), text)
    return [ln.replace(nb, ' ') for ln in textwrap.wrap(text, width, break_on_hyphens=False)]


def edge(at):
    x, z = at
    if x >= 24: return 'east', (1, 0), 'west'
    if x <= -24: return 'west', (-1, 0), 'east'
    if z <= -24: return 'north', (0, 1), 'south'
    return 'south', (0, -1), 'north'


def num(v):
    return f'{v:g}'


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    dry = '--dry-run' in sys.argv
    spec = yaml.safe_load(open(args[0], encoding='utf-8')) or {}
    w = yaml.safe_load(open('world.yaml', encoding='utf-8'))
    grid = {s['name']: tuple(s['grid']) for s in w['sections']}
    at = {v: k for k, v in grid.items()}
    lines = open(DOC, encoding='utf-8').read().split('\n')
    report = []

    def conns(n):
        return yaml.safe_load(open(f'godot/world/sections/{n}.yaml', encoding='utf-8')).get('connectors', [])

    def row_index(name):
        return next((i for i, l in enumerate(lines) if l.startswith(f'| `{name}` |')), None)

    # the rows
    i_sec = next(i for i, l in enumerate(lines) if l.strip() == '## Sections')
    for name, text in (spec.get('rows') or {}).items():
        c, r = grid[name]
        parts = []
        for k in conns(name):
            d, (dc, dr), _ = edge(k['at'])
            nb = at.get((c + dc, r + dr))
            parts.append(f"{d} ({k['kind']}, {num(k['width'])} m{', to ' + nb if nb else ''})")
        row = f'| `{name}` | {c}, {r} | {text.strip()} | {", ".join(parts)} |'
        k = row_index(name)
        if k is not None:
            was, lines[k] = lines[k], row
            report.append(f'row {name} ' + ('unchanged' if was == row else 'replaced'))
        else:
            last = max(i for i, l in enumerate(lines) if i > i_sec and l.startswith('| `'))
            lines.insert(last + 1, row)
            report.append(f'row {name} added')

    # the neighbours' links
    for name in (spec.get('rows') or {}):
        c, r = grid[name]
        for k in conns(name):
            d, (dc, dr), opp = edge(k['at'])
            nb = at.get((c + dc, r + dr))
            if not nb or nb in (spec.get('rows') or {}):
                continue
            i = row_index(nb)
            if i is None:
                report.append(f'!! no row for neighbour {nb}')
                continue
            plain = f"{opp} ({k['kind']}, {num(k['width'])} m)"
            if plain in lines[i]:
                lines[i] = lines[i].replace(plain, f"{opp} ({k['kind']}, {num(k['width'])} m, to {name})", 1)
                report.append(f'{nb}: {opp} now leads to {name}')
            elif f'to {name})' not in lines[i]:
                report.append(f'!! {nb}: no plain "{plain}" entry to link to {name}; check its row by hand')

    # the lakes
    lakes = {lk['name']: lk for lk in w['terrain']['lakes']}
    i_l = next(i for i, l in enumerate(lines) if l.strip() == '## Lakes')
    for name, comment in (spec.get('lakes') or {}).items():
        lk = lakes[name]
        entry = f"    - {{ name: {name}, at: [{lk['at'][0]}, {lk['at'][1]}], level: {lk['level']} }}"
        body = wrap(comment.strip(), WIDTH - COL - 2)
        block = [f'{entry:<{COL}}# {body[0]}'] + [f'{"":<{COL}}# {b}' for b in body[1:]]
        start = next(i for i in range(i_l, len(lines)) if lines[i].startswith('```yaml'))
        end = next(i for i in range(start + 1, len(lines)) if lines[i].startswith('```'))
        old = next((i for i in range(start, end) if lines[i].startswith(f'    - {{ name: {name},')), None)
        if old is not None:
            j = old + 1
            while j < end and lines[j].startswith(' ' * COL + '#'):
                j += 1
            was = lines[old:j]
            lines[old:j] = block
            report.append(f'lake {name} ' + ('unchanged' if was == block else 'replaced'))
        else:
            lines[end:end] = block
            report.append(f'lake {name} added')

    print('\n'.join(report) or 'nothing to do')
    if dry:
        print('(dry run: docs not written)')
    else:
        open(DOC, 'w', encoding='utf-8', newline='\n').write('\n'.join(lines))


if __name__ == '__main__':
    main()
