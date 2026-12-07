"""Prop counts for a section's docs row, and a check of the row against what the section really places.

    uv run python .claude/skills/add-sections/scripts/counts.py NAME [NAME ...] [--check]

Prints each section's props by family (an id without its `_01`/`_02` number, so `tree_oak_01` and `tree_oak_02`
count together as the docs write "oaks (37)"), most first, with the ids inside a family and the scale range, and
its `Building`s. Write the row's numbers from this.

--check reads the section's row in docs/sections.md and reports:
  - `asset` ids the row names in backticks that the section doesn't place (boundary pieces, gates and the theme's
    ground cover count as placed);
  - "word (N)" counts that match no family's count (nor the total of the families the word names);
  - (as `??`, a softer warning) trees, plants and beasts the row mentions (willows, deer...) that the section has
    none of: drift, or a stand-in ("willows (birches)") or a place ("the pine moor"), which are fine.
`!!` lines are firm: fix the row (or the section). Words it can't tie to a family ("thorn scrub (43)" for bush_02) are listed as not checked: look at those by eye.
Run it on each new section before committing, and on any section whose row you rewrote.
"""
import argparse, re, sys
from collections import defaultdict
from pathlib import Path
sys.path.insert(0, '.')
from assetgarden import world as W, sections as S, cover

DOCS = Path('docs/sections.md')
ASSETS = sorted(p.stem for p in Path('godot/assets').glob('*.glb'))
# words the docs use for a family whose id says something else
SYNONYMS = {'headstone': 'gravestone', 'toadstool': 'mushrooms', 'grave': 'gravestone', 'tussock': 'grass',
            'lily': 'water_lily', 'bog cotton': 'cotton_grass', 'scots pine': 'pine', 'trunk': 'log_fallen'}
# words that cover several families
GROUPS = {'bush': ('bush', 'shrub')}
# things a row may mention by name that a reader expects to see placed
MENTIONABLE = ['oak', 'birch', 'fir', 'pine', 'willow', 'yew', 'apple', 'deer', 'sheep', 'cow', 'fox', 'duck',
               'frog', 'owl', 'rabbit', 'squirrel', 'heather', 'fern', 'reed', 'foxglove', 'poppy', 'lavender']


def family(a):
    return re.sub(r'_\d+$', '', a)


def singular(w):
    w = w.lower()
    if w.endswith('ies'):
        return w[:-3] + 'y'
    if re.search(r'(ch|sh|x|ss)es$', w):
        return w[:-2]
    if w.endswith('s') and not w.endswith('ss'):
        return w[:-1]
    return w


def tokens(fam):
    return [singular(t) for t in fam.split('_')]


def counts(sec):
    fams = defaultdict(lambda: {'n': 0, 'ids': defaultdict(int), 'scales': []})
    for p in sec.props:
        f = fams[family(p.id)]
        f['n'] += 1
        f['ids'][p.id] += 1
        f['scales'].append(p.scale)
    return dict(sorted(fams.items(), key=lambda kv: -kv[1]['n']))


def show(name, sec, fams):
    print(f'{name}: {len(sec.props)} props, {len(fams)} families, {len(sec.buildings)} building(s)')
    for f, v in fams.items():
        ids = '' if len(v['ids']) == 1 else ' (' + ', '.join(f'{i.removeprefix(f)} {n}' for i, n in
                                                          sorted(v['ids'].items(), key=lambda kv: -kv[1])) + ')'
        lo, hi = min(v['scales']), max(v['scales'])
        sc = f'scale {lo:g}' if lo == hi else f'scale {lo:g}-{hi:g}'
        print(f'  {v["n"]:>4}  {f}{ids}  {sc}')
    for b in sec.buildings:
        print(f'     1  Building {getattr(b, "name", "") or ""} {b.size[0]:g} x {b.size[2]:g} m'.rstrip())


def row_of(name):
    for ln in DOCS.read_text(encoding='utf-8').splitlines():
        if ln.startswith(f'| `{name}` |'):
            cols = [c.strip() for c in ln.strip('|').split('|')]
            return cols[2] if len(cols) > 2 else ''
    return None


STOP = {'and', 'or', 'of', 'the', 'a', 'old', 'tall', 'young', 'few', 'some', 'with', 'in', 'on', 'by', 'its'}


def list_sums(text, last, fams):
    """Totals a count may give for the list it ends: `text` runs to the end of the counted noun, `last` are its
    families. The list is the clause's trailing items split on commas and "and" ("poppies, clover, daisies and
    wild"); an item naming no family adds nothing ("gorse and thorn bushes"), and the last item may be one of
    its families alone ("boulders and stones" is not the holed stone)."""
    clause = re.split(r'[;:(]', text)[-1]
    items = [i.split() for i in re.split(r',\s*|\s+and\s+', clause.strip())][:-1]  # the last is the noun's
    out, total = set(), 0
    tails = {sum(fams[f]['n'] for f in last)} | {fams[f]['n'] for f in last}
    for item in reversed(items):
        if not item:
            break
        total += sum(fams[f]['n'] for f in named_by(item[-1], item[:-1], fams))
        out |= {total + t for t in tails}
    return out


def matching(word, fams, broad=False):
    """Families a word names: its id-like synonym, else those whose last part is the word, else any part."""
    w = SYNONYMS.get(word, word)
    w = singular(w) if '_' not in w else w
    if '_' in w:
        return [f for f in fams if f.startswith(w)]
    exact = [f for f in fams if tokens(f)[-1] == w]
    loose = [f for f in fams if w in tokens(f)]
    return loose if broad else exact or loose


def named_by(noun, before, fams):
    """Families a count's words name: a phrase whose words all appear in one family's id first ("ancient oaks"
    -> tree_oak_ancient, "Scots pines" -> tree_pine_scots), else the noun alone."""
    words = [singular(w) for w in before if w.lower() not in STOP]
    for k in range(len(words), 0, -1):
        want = set(words[-k:]) | {singular(noun)}
        hit = [f for f in fams if want <= set(tokens(f))]
        if hit:
            return hit
    phrase = ' '.join(words[-1:] + [singular(noun)])
    if phrase in SYNONYMS:
        return matching(phrase, fams)
    return matching(singular(noun), fams)


def check(name, sec, fams):
    row = row_of(name)
    if row is None:
        print(f'  !! no row for {name} in {DOCS}')
        return
    # props, plus what the build adds: boundary pieces and gates, and the theme's ground cover (cover.py)
    placed = {i for v in fams.values() for i in v['ids']} | sec.asset_ids()
    placed |= {a for th in sec.theme.split(',') for a, *_ in cover.MIXES.get(th.strip(), [])}
    issues, maybe, unchecked = [], [], []
    for ident in re.findall(r'`([a-z][a-z0-9_]+)`', row):
        if ident in ASSETS and ident not in placed:
            issues.append(f'names `{ident}` but places none')
    plain = re.sub(r'`[^`]*`', ' ', row)
    plain = re.sub(r'\b(to|from) [a-z_]+', ' ', plain)
    for m in re.finditer(r'((?:[A-Za-z-]+ ){0,3})([A-Za-z-]+) \((\d+)\)', plain):
        n = int(m.group(3))
        noun, before = m.group(2), m.group(1).split()
        cands = named_by(noun, before, fams)
        if not cands:
            unchecked.append(f'{noun} ({n})')
            continue
        # what the count may stand for: one family or one id of it, all the families the noun names (bushes:
        # bush_ and shrub_ together), or the list it ends ("oaks, firs and birches (28)") added up
        ok = {fams[f]['n'] for f in cands} | {sum(fams[f]['n'] for f in cands)}
        ok |= {c for f in cands for c in fams[f]['ids'].values()}
        ok |= {fams[f]['n'] for f in matching(singular(noun), fams, broad=True)}
        group = GROUPS.get(singular(noun))
        if group:
            ok.add(sum(v['n'] for f, v in fams.items() if tokens(f)[-1] in group))
        ok |= list_sums(plain[:m.end(2)], cands, fams)
        if n not in ok:
            have = ', '.join(f'{f} {fams[f]["n"]}' for f in cands)
            issues.append(f'"{" ".join(before[-1:] + [noun])} ({n})" but places {have}')
    for w in MENTIONABLE:
        # lower case only: "the Deer Lawn" is a place; "cow parsley" is a flower
        if re.search(rf'\b{w}(e?s)?\b(?! parsley)', plain) and not matching(w, fams, broad=True):
            maybe.append(f'mentions "{w}" but places none')
    for s in issues:
        print(f'  !! {s}')
    for s in maybe:
        print(f'  ?? {s}')
    if not issues:
        print('  row ok' + (' (but see ??)' if maybe else ''))
    if unchecked:
        print('  not checked: ' + ', '.join(unchecked))


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('names', nargs='+')
    ap.add_argument('--check', action='store_true', help="compare with the section's row in docs/sections.md")
    a = ap.parse_args()
    for k, name in enumerate(a.names):
        path = W.section_file(name)
        if not path.exists():
            sys.exit(f'{name}: no {path}')
        sec = S.load(path)
        fams = counts(sec)
        if k:
            print()
        show(name, sec, fams)
        if a.check:
            check(name, sec, fams)


if __name__ == '__main__':
    main()
