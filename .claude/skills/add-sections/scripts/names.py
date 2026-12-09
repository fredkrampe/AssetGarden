"""Check planned names against the world before settling them: sections, assets, events and interaction kinds.

Run from the repo root:
    uv run python .claude/skills/add-sections/scripts/names.py [NAME ...] [SPEC.yaml ...] [--asset ID ...]

A bare NAME is a planned section (cider_orchard). A SPEC.yaml is read for what it plans: register.py's spec
(`sections:` with their titles), wire.py's spec (`events:`, `photos:`, `interactions:`) or an asset list
(`assets:` entries with `id`, as in assets/*.yaml). --asset ID checks a planned asset id.

Each finding is graded:
    !!  taken: the name, title or id is already used (a section, an asset, an event, a kind, an album shot)
    ~~  near: an existing one shares a distinctive word (fairy_bridge for fairy_glen); look before settling
    ..  mentioned: an existing section's description already names it (a dovecote in Dovecote Farm's yard)
Names planned twice in the same run are flagged too. Exits 1 when anything is taken.
"""
import re
import sys
from collections import defaultdict
from pathlib import Path

import yaml

# place words too common to call two names near (a wood, a green and a farm turn up everywhere)
GENERIC = set('''
the of old new great little high low upper lower north south east west far near end side top
wood woods copse grove holt carr field fields meadow meadows close closes garth yard ground green common heath moor
moss fen bog marsh hill hills knoll knowe rise down downs fell fells edge ridge crag crags scar tor dell dale vale
valley glen cleft hollow combe pit pits pool pond mere lake tarn water beck brook burn stream lode ford bridge weir
lane road street way walk track path cross corner gate end farm house hall cottage cottages croft mill barn church
chapel well spring stone stones walls wall court garden gardens orchard park place pasture rest view watch fold
beds bed works shed sheds row rows log logs pile piles pole poles post posts heap
'''.split())


def words(name):
    """The distinctive words of a name or title: lower case, no digits, no generic place words."""
    ws = re.split(r'[^a-z]+', name.lower().replace("'s", ''))
    return {stem(w) for w in ws if len(w) > 2 and w not in GENERIC}


def stem(w):
    for suf in ('ies', 'es', 's'):
        if w.endswith(suf) and len(w) - len(suf) >= 4:
            return w[:-len(suf)] + ('y' if suf == 'ies' else '')
    return w


def shared(a, b):
    """The words of set a that match one in b: the same stem, or one starting the other when the shorter has
    5 letters or more (heron and heronry, hermit and hermitage)."""
    return {x for x in a for y in b if x == y or (min(len(x), len(y)) >= 5 and (x.startswith(y) or y.startswith(x)))}


def title_of(sec):
    return sec.get('title') or sec['name'].replace('_', ' ').title()


def load_world():
    w = yaml.safe_load(Path('world.yaml').read_text(encoding='utf-8'))
    return w['sections']


def load_assets():
    ids = {}
    for f in sorted(Path('assets').glob('*.yaml')):
        for m in re.finditer(r'^\s*-\s*\{\s*id:\s*([\w]+)', f.read_text(encoding='utf-8'), re.M):
            ids[m.group(1)] = f.name
    for f in Path('godot/assets').glob('*.glb'):
        ids.setdefault(f.stem, 'godot/assets')
    return ids


def gd_keys(path, opener, row=r'^\t"([^"]+)":'):
    s = Path(path).read_text(encoding='utf-8')
    i = s.index(opener)
    j = s.index('\n}\n' if opener.endswith('{') else '\n]\n', i)
    return set(re.findall(row, s[i:j], re.M))


def load_game():
    w = 'godot/world/'
    return {
        'event': gd_keys(w + 'events.gd', 'const EVENTS := [', r'^\t\{"id": "([^"]+)"'),
        'album shot': gd_keys(w + 'photos.gd', 'const SHOTS := [', r'^\t\["([^"]+)"'),
        'talk': gd_keys(w + 'talk.gd', 'const EVENT_TALK := {'),
        'kind': gd_keys(w + 'interactions.gd', 'const LINES := {'),
        'asset with a kind': set(re.findall(r'"(\w+)": "\w+"', Path(w + 'interactions.gd').read_text(
            encoding='utf-8').split('const KINDS := {')[1].split('\n}\n')[0])),
        'section kinds': gd_keys(w + 'interactions.gd', 'const SECTION_KINDS := {'),
    }


def plan_from(args):
    """What the run plans: {'section': [(name, title)], 'asset': [id], 'event': [...], 'kind': [...], ...}"""
    plan = defaultdict(list)
    it = iter(args)
    for a in it:
        if a == '--asset':
            plan['asset'].append(next(it))
        elif a.endswith(('.yaml', '.yml')):
            spec = yaml.safe_load(Path(a).read_text(encoding='utf-8')) or {}
            for s in spec.get('sections') or []:
                plan['section'].append((s['name'], title_of(s)))
            for e in spec.get('events') or []:
                plan['event'].append(e['id'])
            for p in spec.get('photos') or []:
                plan['album shot'].append(p.get('id', p['prop']))
            inter = spec.get('interactions') or {}
            for t in inter.get('things') or []:
                plan['kind'].append(t['kind'])
            for asset in (inter.get('kinds') or {}):
                plan['asset with a kind'].append(asset)
            for sec in (inter.get('section_kinds') or {}):
                plan['section kinds'].append(sec)
            for x in spec.get('assets') or []:
                plan['asset'].append(x['id'])
        elif a.startswith('-'):
            sys.exit(__doc__)
        else:
            plan['section'].append((a, a.replace('_', ' ').title()))
    return plan


def main(argv):
    if not argv:
        sys.exit(__doc__)
    plan = plan_from(argv)
    secs = load_world()
    out, taken = [], False

    def say(grade, text):
        nonlocal taken
        out.append(f'{grade} {text}')
        taken = taken or grade == '!!'

    # planned twice in this run
    for kind, items in plan.items():
        names = [i[0] if isinstance(i, tuple) else i for i in items]
        for n in sorted({n for n in names if names.count(n) > 1}):
            say('!!', f'{kind} {n} is planned twice')

    # sections
    by_name = {s['name']: s for s in secs}
    by_title = {title_of(s).lower(): s['name'] for s in secs}
    planned = {n for n, _ in plan['section']}
    for name, title in plan['section']:
        if name in by_name:
            say('!!', f'section {name} exists ({by_name[name]["grid"]}): {by_name[name]["description"][:90]}')
            continue
        if title.lower() in by_title:
            say('!!', f'section {name}: the title "{title}" is taken by {by_title[title.lower()]}')
        mine = words(name) | words(title)
        for s in secs:
            if s['name'] in planned:
                continue
            common = shared(mine, words(s['name']) | words(title_of(s)))
            if common:
                say('~~', f'section {name} shares "{", ".join(sorted(common))}" with {s["name"]} ({title_of(s)})')
        phrase = title.lower().replace("'s", '')
        for s in secs:
            d = s.get('description', '').lower().replace("'s", '')
            if s['name'] not in planned and re.search(r'\b' + re.escape(phrase) + r's?\b', d):
                say('..', f'section {name}: "{title}" is in {s["name"]}\'s description: {s["description"][:90]}')

    # assets
    if plan['asset']:
        assets = load_assets()
        for a in plan['asset']:
            if a in assets:
                say('!!', f'asset {a} exists ({assets[a]})')
                continue
            mine = words(a)
            near = sorted(x for x in assets if shared(mine, words(x)))
            if near:
                say('~~', f'asset {a} shares a word with {", ".join(near[:8])}' + (' ...' if len(near) > 8 else ''))

    # events, album shots, kinds
    game_kinds = [k for k in ('event', 'album shot', 'kind', 'asset with a kind', 'section kinds') if plan[k]]
    if game_kinds:
        game = load_game()
        for k in game_kinds:
            for n in plan[k]:
                if n in game[k]:
                    say('!!', f'{k} {n} is already in the game')
                elif k == 'event' and n in game['talk']:
                    say('!!', f'event {n} already has villager talk')

    n = sum(len(v) for v in plan.values())
    print('\n'.join(out) if out else f'all {n} names are clear')
    if out:
        print(f'({n} names checked: {sum(o.startswith("!!") for o in out)} taken, '
              f'{sum(o.startswith("~~") for o in out)} near, {sum(o.startswith("..") for o in out)} mentioned)')
    sys.exit(1 if taken else 0)


if __name__ == '__main__':
    main(sys.argv[1:])
