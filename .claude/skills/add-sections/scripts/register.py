"""Add (or update) heights, lakes and sections in world.yaml from a small spec, keeping its layout and comments.

Run from the repo root: uv run python .claude/skills/add-sections/scripts/register.py SPEC.yaml [--dry-run]

SPEC.yaml (every key optional):
    heights:                       # [col, row, metres, relief?, "comment"?]; a cell already listed is updated in
      - [1, 8, 20, 2.0, "raven_tor: a granite tor"]   # place (its comment kept unless a new one is given)
    lakes:                         # a name already listed gets its level (and at) updated
      - { name: mirk_pool, at: [3, 8], level: 2.6 }
    sections:                      # refused if the name or the grid cell is taken by another section;
      - { name: raven_tor, grid: [1, 8], description: "..." }   # the same name and cell updates the description

New heights go at the end of the heights list under a "# <heading>" line (`heading:` in the spec, default "new
cells"), new lakes at the end of the lakes list, new sections at the end of the file. It writes LF line endings and
checks the result still parses and holds what the spec asked for.
"""
import json
import re
import sys

import yaml

WORLD = 'world.yaml'


def flow(d):
    """A lake or section as world.yaml writes it: { name: x, at: [3, 8], level: 2.6 }."""
    parts = []
    for k, v in d.items():
        if isinstance(v, str) and k in ('title', 'description'):
            parts.append(f'{k}: {json.dumps(v, ensure_ascii=False)}')
        elif isinstance(v, list):
            parts.append(f'{k}: [{", ".join(str(x) for x in v)}]')
        else:
            parts.append(f'{k}: {v}')
    return '{ ' + ', '.join(parts) + ' }'


def height_line(h):
    c, r, m = h[0], h[1], h[2]
    nums = [c, r, m] + ([h[3]] if len(h) > 3 and not isinstance(h[3], str) else [])
    comment = next((x for x in h[3:] if isinstance(x, str)), None)
    body = f'    - [{", ".join(str(x) for x in nums)}]'
    return body, comment


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    dry = '--dry-run' in sys.argv
    spec = yaml.safe_load(open(args[0], encoding='utf-8')) or {}
    lines = open(WORLD, encoding='utf-8').read().split('\n')
    w = yaml.safe_load('\n'.join(lines))

    def find(pred, start=0, end=None):
        for i in range(start, len(lines) if end is None else end):
            if pred(lines[i]):
                return i
        return None

    i_lakes = find(lambda l: l.rstrip() == '  lakes:')
    i_heights = find(lambda l: l.rstrip() == '  heights:')
    i_sections = find(lambda l: l.rstrip() == 'sections:')
    assert None not in (i_lakes, i_heights, i_sections), 'world.yaml layout changed: lakes/heights/sections not found'
    report = []

    # sections first: refuse before touching anything
    have = {s['name']: tuple(s['grid']) for s in w['sections']}
    cells = {tuple(s['grid']): s['name'] for s in w['sections']}
    for s in spec.get('sections', []):
        g = tuple(s['grid'])
        if s['name'] in have and have[s['name']] != g:
            sys.exit(f"refused: {s['name']} is already at {list(have[s['name']])}, not {list(g)}")
        if g in cells and cells[g] != s['name']:
            sys.exit(f"refused: cell {list(g)} already holds {cells[g]}")

    # heights: update in place, else append at the end of the heights block
    new_h = []
    for h in spec.get('heights', []):
        body, comment = height_line(h)
        pat = re.compile(rf'^    - \[{h[0]},\s*{h[1]},')
        k = find(lambda l: bool(pat.match(l)), i_heights, i_sections)
        if k is not None:
            old = lines[k]
            keep = old[old.index('#'):] if '#' in old and comment is None else (f'# {comment}' if comment else '')
            lines[k] = f'{body:<23} {keep}'.rstrip()
            report.append(f'height [{h[0]}, {h[1]}] ' + ('unchanged' if lines[k] == old else
                                                          f'updated: {old.strip()}  ->  {lines[k].strip()}'))
        else:
            new_h.append(f'{body:<23} {"# " + comment if comment else ""}'.rstrip())
            report.append(f'height [{h[0]}, {h[1]}] added')
    if new_h:
        end = i_sections
        while lines[end - 1].strip() == '':
            end -= 1
        block = [f'    # {spec.get("heading", "new cells")}'] + new_h
        lines[end:end] = block
        i_sections += len(block)

    # lakes: update level/at in place, else append after the last lake entry (and its comment lines)
    names = {lk['name'] for lk in w['terrain'].get('lakes', [])}
    for lk in spec.get('lakes', []):
        text = '    - ' + flow({'name': lk['name'], 'at': lk['at'], 'level': lk['level']})
        if lk['name'] in names:
            k = find(lambda l: l.startswith(f"    - {{ name: {lk['name']},"), i_lakes, i_heights)
            tail = lines[k][lines[k].index('}') + 1:]
            was, lines[k] = lines[k], text + tail
            report.append(f"lake {lk['name']} " + ('unchanged' if lines[k] == was else 'updated'))
        else:
            k = i_heights
            lines[k:k] = [text]
            i_heights += 1
            i_sections += 1
            report.append(f"lake {lk['name']} added")

    # sections: update the description in place, else append at the end of the file
    for s in spec.get('sections', []):
        k = find(lambda l: l.startswith(f"  - {{ name: {s['name']}, grid:"), i_sections)
        title = s.get('title')
        if title is None and k is not None:  # keep the title an existing line has
            m = re.search(r'title: ("(?:[^"\\]|\\.)*")', lines[k])
            title = json.loads(m.group(1)) if m else None
        entry = {'name': s['name'], 'grid': s['grid']}
        if title:
            entry['title'] = title
        text = '  - ' + flow(entry | {'description': s['description']})
        if k is not None:
            was, lines[k] = lines[k], text
            report.append(f"section {s['name']} " + ('unchanged' if lines[k] == was else 'updated'))
        else:
            end = len(lines)
            while end > 0 and lines[end - 1].strip() == '':
                end -= 1
            lines[end:end] = [text]
            report.append(f"section {s['name']} added")

    out = '\n'.join(lines)
    if not out.endswith('\n'):
        out += '\n'
    w2 = yaml.safe_load(out)
    hs = {(h[0], h[1]): h for h in w2['terrain']['heights']}
    for h in spec.get('heights', []):
        nums = [x for x in h if not isinstance(x, str)]
        assert list(hs[(h[0], h[1])]) == nums, ('height not as asked', h, hs[(h[0], h[1])])
    lk2 = {lk['name']: lk for lk in w2['terrain']['lakes']}
    for lk in spec.get('lakes', []):
        assert lk2[lk['name']]['level'] == lk['level'], lk
    secs = {s['name']: s for s in w2['sections']}
    for s in spec.get('sections', []):
        assert tuple(secs[s['name']]['grid']) == tuple(s['grid']), s
    print('\n'.join(report) or 'nothing to do')
    if dry:
        print('(dry run: world.yaml not written)')
    else:
        open(WORLD, 'w', encoding='utf-8', newline='\n').write(out)


if __name__ == '__main__':
    main()
