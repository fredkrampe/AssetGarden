"""Write the docs for a batch: section rows, lake entries, and the "to <name>" links on the neighbours' rows.

Run from the repo root (after the sections are generated):
    uv run python .claude/skills/add-sections/scripts/docs.py SPEC.yaml [--dry-run]
    uv run python .claude/skills/add-sections/scripts/docs.py --sweep-open [--dry-run]

SPEC.yaml:
    rows:                      # the description column of each new section's row in "## Sections"; the grid and
      raven_tor: "a granite tor high above the barrow (`woods`, 20 m): ..."   # connectors columns are built from
      fern_cleft: "..."        # world.yaml and the section file, e.g. "south (path, 2 m, to barrow_down), east ..."
    lakes:                     # a comment for each new lake: the world.yaml entry goes into the "## Lakes" block
      mirk_pool: "Mirk Pool: a hollow at 1.5 m under the crags, ...; about 34 x 28 m, 1.2 m deep"
    events_row: "the lamp at the Pest House every other evening (kind `candles`), ... and a glow down the great dene
      hole every fifth night (kind `pulse`)"   # the batch's events for the events.gd row of the table of pieces
    interactions_row: "look at the plague stone (`plague_stone`), ... and down the great dene hole (...)"
                               # the batch's things to do, for the interactions.gd row
    seasons: "Below them: the cutters take the teasels ... (kind `folk`, `work`), and ..."
                               # a sentence for the Seasons paragraph on the batch's seasonal events

A row already in the table is replaced; new rows go at the end of the table. Every connector of a new section that
faces a built section gets ", to <new>" added on that neighbour's row (its "north (path, 2 m)" entry for the
facing edge), unless that entry already names somewhere. Lake comments are wrapped to the block's layout.

events_row goes into the events.gd row before "bonfire night's fireworks" (the row's last "(kind ...) and" becomes
a comma, so write the batch's list ending "... and X (kind ...)"; text starting with ";" is joined as it is, the
"and" kept: "; below them, A, B and C"); interactions_row goes into the interactions.gd
row before "pick a cherry in the Cherry Garth"; seasons goes into the Seasons paragraph before "Out of season they
do not happen", rewrapped. Text already there is left alone, so a rerun changes nothing. The album count in the
photos.gd row is always set from the rows of photos.gd SHOTS (run it after wire.py).

When a neighbour is linked, the "(open)" of that way out in its description becomes "to the <Title>" (the
"(open)" whose clause names the direction). --sweep-open does that for every row whose connectors column already
leads somewhere, for rows linked before docs.py did it; it needs no SPEC.
"""
import re
import sys
import textwrap

import yaml

DOC = 'docs/sections.md'
COL = 55  # where lake comments start in the "## Lakes" block
WIDTH = 118
SEASONS_WIDTH = 117  # the Seasons paragraph's lines, with their two-space indent


def wrap(text, width):
    """Wrap a comment without splitting "[8, 8]" or "28 m" across lines."""
    nb = '\ue000'  # a private-use character: textwrap breaks on no-break spaces, not on this
    text = re.sub(r'\[[^\]]*\]', lambda m: m.group(0).replace(' ', nb), text)
    text = re.sub(r'(\d) (m|x)\b', lambda m: m.group(1) + nb + m.group(2), text)
    text = re.sub(r'\b(x) (\d)', lambda m: m.group(1) + nb + m.group(2), text)
    return [ln.replace(nb, ' ') for ln in textwrap.wrap(text, width, break_on_hyphens=False)]


def album_count():
    """The rows of photos.gd SHOTS: the album's size."""
    s = open('godot/world/photos.gd', encoding='utf-8').read()
    i = s.index('const SHOTS := [')
    return len(re.findall(r'^\t\["', s[i:s.index('\n]\n', i)], re.M))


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
    sweep = '--sweep-open' in sys.argv
    spec = (yaml.safe_load(open(args[0], encoding='utf-8')) or {}) if args else {}
    if not args and not sweep:
        sys.exit(__doc__)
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

    titles = {s['name']: s.get('title') or s['name'].replace('_', ' ').title() for s in w['sections']}

    doc_text = '\n'.join(lines)

    def place(name):
        """How the docs name a place after "to": "the Coin Tree" or "Wake Green", as they already write it most."""
        t = titles.get(name, name)
        if t.startswith('The '):
            return t
        with_the = len(re.findall(rf'\bthe {re.escape(t)}\b', doc_text))
        bare = len(re.findall(rf'(?<!\bthe ){re.escape(t)}\b', doc_text, flags=re.I)) - with_the
        return f'the {t}' if with_the >= bare else t

    def fix_open(i, nb, d, name, quiet=False):
        """The neighbour's description still calls the way out on edge d "(open)": now it leads to `name`. The
        "(open)" changed is the one whose nearest direction word before it (in its clause, since the last ";" or
        ":") is d, as in "runs north to south with a way east (open)"; none or more than one such, it says so and
        leaves the row alone."""
        cols = lines[i].split(' | ')
        if len(cols) != 4 or '(open)' not in cols[2]:
            return
        desc = cols[2]
        hits = []
        for m in re.finditer(r' \(open\)', desc):
            clause = desc[max(desc.rfind(';', 0, m.start()), desc.rfind(':', 0, m.start())) + 1:m.start()]
            ds = list(re.finditer(r'\b(north|south|east|west)\b', clause))
            if ds and ds[-1].group(1) == d:
                before, after = clause[:ds[-1].start()], clause[ds[-1].end():]
                # wordings "to the <Title>" can't just replace: "east and south (open)" (two ways), "... to the
                # open land (open)" (a "to" already there), "from the west edge (open)" (the way in, not out)
                if (re.search(r'\b(north|south|east|west) and $', before) or re.search(r'\bto\b', after)
                        or re.search(r'\bfrom (the )?$', before)):
                    report.append(f'!! {nb}: "...{clause[-60:].strip()} (open)" on the {d}: make it lead to '
                                  f'{place(name)} by hand')
                    continue
                hits.append(m.start())
        if len(hits) != 1:
            if quiet and not hits:
                return
            report.append(f'!! {nb}: {len(hits)} "(open)" on the {d} in its description; make it lead to {name} by hand')
            return
        to = ' to ' + place(name)
        cols[2] = desc[:hits[0]] + to + desc[hits[0] + len(' (open)'):]
        lines[i] = ' | '.join(cols)
        report.append(f'{nb}: its description\'s {d} way out now runs{to}')

    if sweep:  # every row whose connectors column leads somewhere: its "(open)" for that way out
        for i, l in enumerate(lines):
            m = re.match(r'\| `(\w+)` \|', l)
            cols = l.split(' | ')
            if not m or len(cols) != 4 or '(open)' not in cols[2]:
                continue
            for d, to in re.findall(r'\b(north|south|east|west) \([^)]*?, to (\w+)\)', cols[3]):
                fix_open(i, m.group(1), d, to, quiet=True)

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
                continue
            fix_open(i, nb, opp, name)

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

    # the table of pieces: the events.gd and interactions.gd rows, and the album count in the photos.gd row
    def row_of(path):
        return next(i for i, l in enumerate(lines) if l.startswith(f'| `{path}` |'))

    def add_to_row(path, anchor, text, replace_and):
        i = row_of(path)
        s = lines[i]
        if text in s:
            report.append(f'{path} row unchanged')
            return
        if anchor not in s:
            report.append(f'!! {path} row has no "{anchor.strip(", ")}" to add before; add it by hand')
            return
        a = s.index(anchor)
        text = text.strip().rstrip(',')
        # an earlier run's version of this text (the spec changed since): it starts the same and ends at the
        # anchor, so put the new text in its place rather than adding it beside it
        j = s.rfind(text.lstrip('; ')[:30], 0, a)
        if j >= 0:
            j = s.rfind(';', 0, j) if text.startswith(';') else s.rfind(', ', 0, j)
            if j >= 0:
                lines[i] = s[:j] + (text if text.startswith(';') else ', ' + text) + s[a:]
                report.append(f'{path} row replaced (an earlier version of the text was there)')
                return
        if text.startswith(';'):  # "; below them, ..." joins as it is, the row's last "and" kept
            lines[i] = s[:a] + text + s[a:]
            report.append(f'{path} row extended')
            return
        k = s.rfind(') and ', 0, a) if replace_and else -1
        head = s[:k + 1] + ', ' + s[k + 6:a] if k >= 0 else s[:a]
        lines[i] = head + ', ' + text + s[a:]
        report.append(f'{path} row extended')

    if spec.get('events_row'):
        add_to_row('godot/world/events.gd', ", bonfire night's fireworks", spec['events_row'], True)
    if spec.get('interactions_row'):
        add_to_row('godot/world/interactions.gd', ', pick a cherry in the Cherry Garth', spec['interactions_row'],
                   False)

    shots = album_count()
    i = row_of('godot/world/photos.gd')
    new = re.sub(r'the album of \d+ shots', f'the album of {shots} shots', lines[i], count=1)
    report.append(f'album: {shots} shots' + (' (unchanged)' if new == lines[i] else ' (updated)'))
    if 'the album of ' not in lines[i]:
        report.append('!! photos.gd row has no "the album of N shots"')
    lines[i] = new

    # the Seasons paragraph: a sentence on the batch's seasonal events, before "Out of season they do not happen"
    if spec.get('seasons'):
        text = spec['seasons'].strip()
        end = next(i for i, l in enumerate(lines) if 'villagers say so.' in l)
        start = end
        while not lines[start].startswith('- **'):
            start -= 1
        block = lines[start:end + 1]
        flat = ' '.join(l.strip() for l in block)
        if text in flat:
            report.append('Seasons paragraph unchanged')
        else:
            k = flat.index('Out of season they do not happen')
            flat = flat[:k] + text + ' ' + flat[k:]
            keep, used = [], 0  # keep the lines before the change; rewrap the rest
            for l in block:
                n = len(l.strip())
                if used + n >= k:
                    break
                keep.append(l)
                used += n + 1
            rest = textwrap.wrap(flat[used:], SEASONS_WIDTH, initial_indent='  ' if keep else '',
                                 subsequent_indent='  ', break_on_hyphens=False)
            lines[start:end + 1] = keep + rest
            report.append('Seasons paragraph extended')

    print('\n'.join(report) or 'nothing to do')
    if dry:
        print('(dry run: docs not written)')
    else:
        open(DOC, 'w', encoding='utf-8', newline='\n').write('\n'.join(lines))


if __name__ == '__main__':
    main()
