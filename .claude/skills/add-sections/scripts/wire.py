"""Wire a batch's events, photos, villager talk and interactions into godot/world from one spec.

Run from the repo root:
    uv run python .claude/skills/add-sections/scripts/wire.py SPEC.yaml [--dry-run] [--no-check]

It edits events.gd, photos.gd, talk.gd and interactions.gd, inserting each piece at the end of its list or
dictionary (found from the structure, not from the last entry), and then checks that each changed script parses
with Godot (the `godot:` path in config.yaml) unless --no-check. --dry-run prints what it would add and writes
nothing. It refuses an id or kind that is already there, so to redo a wiring, `git checkout` the four scripts first.

SPEC.yaml (every key optional except where marked):

    events:
      - id: maidens_dance                    # required
        name: The maidens dancing            # required
        at: [[nine_maidens, -2, -7]]         # required: [section, x, z], ...
        hours: [23, 1]                       # required: clock hours or "rise+1.5" / "set-0.5"
        weather: clear                       # "" (default), dry or clear
        every: 7                             # default 1
        kind: dance                          # required
        size: 5                              # default 1
        see: 50                              # default 60
        season: [1.7, 2.0]                   # becomes Vector2(1.7, 2.0)
        count: 3                             # ...and any other field the kind takes (spots, path, speed, smoke...)
        hint: "One clear night in seven..."  # required
        doc: "The Nine Maidens dancing ..."  # seasonal: its line in events.gd's list of seasonal events
                                             # (all-year events go in `all_year` below)
        photo: {page: 5, near: 45, hint: "At the Nine Maidens, a clear night."}
                                             # also name, count, weather; page defaults to 5
        talk: "The Nine Maidens were girls..."   # talk.gd EVENT_TALK
        coming: "They'll be ... %s, at ..."  # talk.gd COMING_TALK (seasonal events)
    all_year: "a lamp at the Pest House every other evening, and ..."
                                             # appended to events.gd's all-year paragraph (its last "." becomes ";")
    photos:                                  # landmark props for the album
      - {prop: plague_stone, name: The plague stone, near: 10, hint: "At the Pest House.", aim_up: 0.3}
                                             # also id (default prop), page (default 3)
    interactions:
      doc: "look at the plague stone, a teasel rack and the blind house,"
                                             # added to interactions.gd's top list, before "talk to the villagers"
      kinds: {plague_stone: plague, teasel_rack: teasel}       # asset id -> kind (KINDS)
      section_kinds: {nine_maidens: {_stone: maiden}}          # section -> {kind -> kind} (SECTION_KINDS)
      section_doc: "the Nine Maidens' standing stones are maidens"
                                             # joins the sentence above SECTION_KINDS ("..., X and <this>.")
      things:                                # each new kind: its reach, prompt, card head and four lines
        - kind: plague
          reach: 2.2                         # omit for the default 3.5
          prompt: Look at the plague stone   # shown as "Q  Look at the plague stone"
          head: THE PLAGUE STONE
          lines: ["...", "...", "...", "..."]
"""
import json
import os
import re
import subprocess
import sys
import textwrap
from pathlib import Path

import yaml

W = Path('godot/world')
WIDTH = 117  # comment lines
CODE_WIDTH = 120  # code lines, a tab counting 4
INT_KEYS = {'every', 'count'}
EVENT_HEAD = ['id', 'name', 'at']
EVENT_TIME = ['hours', 'weather', 'every', 'kind', 'size', 'see']
EVENT_DEFAULTS = {'weather': '', 'every': 1, 'size': 1.0, 'see': 60.0}
EVENT_META = {'doc', 'photo', 'talk', 'coming'}
VECTORS = {'season'}


def gd(v, key=''):
    """A Python value as a GDScript literal (numbers are floats unless the key takes an int)."""
    if isinstance(v, bool):
        return 'true' if v else 'false'
    if isinstance(v, (int, float)):
        if key in INT_KEYS:
            return str(int(v))
        return repr(float(v))
    if isinstance(v, str):
        return json.dumps(v, ensure_ascii=False)
    if isinstance(v, (list, tuple)):
        if key in VECTORS:
            return 'Vector2(%s, %s)' % (gd(v[0]), gd(v[1]))
        return '[' + ', '.join(gd(x, key) for x in v) + ']'
    if isinstance(v, dict):
        return '{' + ', '.join('%s: %s' % (gd(k), gd(x, key)) for k, x in v.items()) + '}'
    raise ValueError('cannot write %r' % (v,))


def width(line):
    return len(line.expandtabs(4))


def pack(items, first, indent, end='', fresh=True):
    """Lay items out on lines no wider than CODE_WIDTH, a comma after each but the last (which gets `end`).
    The first line starts with `first` (fresh: nothing on it yet, so no space before the first item), the rest
    with `indent`."""
    lines, cur, empty = [], first, fresh
    for i, it in enumerate(items):
        piece = it + (',' if i < len(items) - 1 else end)
        trial = cur + ('' if empty else ' ') + piece
        if width(trial) > CODE_WIDTH and not empty:
            lines.append(cur)
            cur = indent + piece
        else:
            cur = trial
        empty = False
    lines.append(cur)
    return lines


def comment(text):
    """Wrap text into `## ` comment lines."""
    return ['## ' + l for l in textwrap.wrap(text, WIDTH - 3, break_on_hyphens=False)]


def block_end(s, opener, closer):
    """Index of the closer that ends the block opened by `opener` (a const's first line)."""
    i = s.index(opener)
    return s.index(closer, i + len(opener))


def keys_in(s, opener, closer):
    i = s.index(opener)
    j = s.index(closer, i + len(opener))
    return set(re.findall(r'^\t"([^"]+)":', s[i:j], re.M))


class Script:
    def __init__(self, name):
        self.path = W / name
        self.text = self.path.read_text(encoding='utf-8')
        self.orig = self.text
        self.added = []

    def insert(self, at, new, what):
        self.text = self.text[:at] + new + self.text[at:]
        self.added.append((what, new))

    def save(self):
        if self.text != self.orig:
            self.path.write_text(self.text, encoding='utf-8', newline='\n')
            return True
        return False


def fail(msg):
    sys.exit('wire.py: ' + msg)


def event_lines(e):
    e = {**EVENT_DEFAULTS, **{k: v for k, v in e.items() if k not in EVENT_META}}
    for k in ('id', 'name', 'at', 'hours', 'kind', 'hint'):
        if k not in e:
            fail('event %s has no %s' % (e.get('id', '?'), k))
    kv = lambda k: '%s: %s' % (gd(k), gd(e[k], k))
    extras = [k for k in e if k not in EVENT_HEAD + EVENT_TIME + ['hint']]
    out = pack([kv(k) for k in EVENT_HEAD], '\t{', '\t\t', end=',')
    out += pack([kv(k) for k in EVENT_TIME], '\t\t', '\t\t', end=',')
    if extras:
        out += pack([kv(k) for k in extras], '\t\t', '\t\t', end=',')
    out.append('\t\t' + kv('hint') + '},')
    return out


def extend_paragraph(s, start_marker, text):
    """Append text to the comment paragraph that starts at start_marker: its last '.' becomes ';'."""
    i = s.index(start_marker)
    lines = s[i:].split('\n')
    n = 0
    while n < len(lines) and lines[n].startswith('## ') and lines[n] != '##':
        n += 1
    last = lines[n - 1]
    if not last.endswith('.'):
        fail('the paragraph at %r does not end with a full stop' % start_marker[:30])
    body = last[3:-1] + '; ' + text.rstrip('.') + '.'
    lines[n - 1:n] = comment(body)
    return s[:i] + '\n'.join(lines)


def wire_events(spec, ev, ph, tk):
    events = spec.get('events') or []
    if not events and not spec.get('all_year'):
        return
    have = set(re.findall(r'^\t\{"id": "([^"]+)"', ev.text, re.M))
    world = yaml.safe_load(Path('world.yaml').read_text(encoding='utf-8'))
    sections = {s['name'] for s in world.get('sections', [])}
    lines, docs = [], []
    for e in events:
        if e['id'] in have:
            fail('event %s is already in events.gd' % e['id'])
        for a in e.get('at', []):
            if a[0] not in sections:
                print('!! event %s: section %s is not in world.yaml' % (e['id'], a[0]))
        lines += event_lines(e)
        if 'season' in e:
            if not e.get('doc'):
                print('!! event %s is seasonal but has no doc line' % e['id'])
            else:
                docs.append(e['doc'])
        elif e.get('doc'):
            print('!! event %s is all year: its doc goes in all_year, not doc (ignored)' % e['id'])
        if 'season' in e and not e.get('coming'):
            print('!! event %s is seasonal but has no coming talk' % e['id'])
        if not e.get('talk'):
            print('!! event %s has no talk' % e['id'])
        if not e.get('photo'):
            print('!! event %s has no photo' % e['id'])
    if lines:
        at = block_end(ev.text, 'const EVENTS := [', '\n]\n') + 1
        ev.insert(at, '\n'.join(lines) + '\n', 'EVENTS')
    if docs:
        marker = '##\n## And some all year:'
        at = ev.text.index(marker)
        new = ''.join(l + '\n' for d in docs for l in comment('- ' + d.rstrip('.') + '.'))
        # continuation lines of a list item are indented two spaces
        new = re.sub(r'\n## (?!- )', '\n##   ', new)
        ev.insert(at, new, 'seasonal list')
    if spec.get('all_year'):
        before = ev.text
        ev.text = extend_paragraph(ev.text, '## And some all year:', spec['all_year'])
        ev.added.append(('all-year paragraph', spec['all_year']))
        assert ev.text != before

    shots = []
    talk, coming = [], []
    for e in events:
        p = e.get('photo')
        if p:
            shots.append(shot_row(e['id'], p.get('page', 5), p.get('name', e['name']), 'event:' + e['id'], p))
        if e.get('talk'):
            talk.append('\t%s: %s,' % (gd(e['id']), gd(e['talk'])))
        if e.get('coming'):
            if '%s' not in e['coming']:
                fail('coming talk for %s has no %%s' % e['id'])
            coming.append('\t%s: %s,' % (gd(e['id']), gd(e['coming'])))
    add_shots(ph, shots)
    for const, rows in (('EVENT_TALK', talk), ('COMING_TALK', coming)):
        if not rows:
            continue
        opener = 'const %s := {' % const
        dup = keys_in(tk.text, opener, '\n}\n') & {r.split('"')[1] for r in rows}
        if dup:
            fail('%s already has %s' % (const, ', '.join(sorted(dup))))
        tk.insert(block_end(tk.text, opener, '\n}\n') + 1, '\n'.join(rows) + '\n', const)


def shot_row(sid, page, name, what, p):
    for k in ('near', 'hint'):
        if k not in p:
            fail('photo %s has no %s' % (sid, k))
    return '\t[%s, %d, %s, %s, %s, %d, Vector2.ZERO, %s, %s],' % (
        gd(sid), page, gd(name), gd(what), gd(p['near']), p.get('count', 1), gd(p.get('weather', '')), gd(p['hint']))


def add_shots(ph, rows):
    if not rows:
        return
    have = set(re.findall(r'^\t\["([^"]+)"', ph.text, re.M))
    dup = have & {r.split('"')[1] for r in rows}
    if dup:
        fail('photos.gd SHOTS already has %s' % ', '.join(sorted(dup)))
    ph.insert(block_end(ph.text, 'const SHOTS := [', '\n]\n') + 1, '\n'.join(rows) + '\n', 'SHOTS')


def append_to_dict(sc, opener, items, what, indent='\t\t'):
    """Append "k": v items before the closing } of a dict written on wrapped lines (AIM_UP, REACH)."""
    end = block_end(sc.text, opener, '}\n')
    line_start = sc.text.rindex('\n', 0, end) + 1
    last = sc.text[line_start:end]
    lines = pack(items, last + ',', indent, fresh=False)
    new = '\n'.join(lines)
    sc.text = sc.text[:line_start] + new + sc.text[end:]
    sc.added.append((what, ', '.join(items)))


def wire_photos(spec, ph):
    props = spec.get('photos') or []
    rows, aims = [], []
    for p in props:
        if not Path('godot/assets/%s.glb' % p['prop']).exists():
            print('!! photo prop %s has no godot/assets/%s.glb' % (p['prop'], p['prop']))
        rows.append(shot_row(p.get('id', p['prop']), p.get('page', 3), p['name'], 'prop:' + p['prop'], p))
        if 'aim_up' in p:
            aims.append('%s: %s' % (gd(p['prop']), gd(p['aim_up'])))
    add_shots(ph, rows)
    if aims:
        have = set(re.findall(r'"([^"]+)":', ph.text[ph.text.index('const AIM_UP := {'):block_end(ph.text, 'const AIM_UP := {', '}\n')]))
        dup = have & {a.split('"')[1] for a in aims}
        if dup:
            fail('AIM_UP already has %s' % ', '.join(sorted(dup)))
        append_to_dict(ph, 'const AIM_UP := {', aims, 'AIM_UP')


def wire_interactions(spec, it):
    spec = spec.get('interactions') or {}
    if not spec:
        return
    s = it.text
    lines_have = keys_in(s, 'const LINES := {', '\n}\n')
    things = spec.get('things') or []
    new_kinds = {t['kind'] for t in things}
    for t in things:
        if t['kind'] in lines_have:
            fail('kind %s already has LINES' % t['kind'])
        if len(t.get('lines', [])) != 4:
            print('!! kind %s has %d lines, not four' % (t['kind'], len(t.get('lines', []))))
        for k in ('prompt', 'head', 'lines'):
            if k not in t:
                fail('kind %s has no %s' % (t['kind'], k))

    def known(kind):
        return kind in lines_have or kind in new_kinds or kind.startswith('_')

    # top comment
    if spec.get('doc'):
        # joined onto the line before "talk to the villagers", rewrapped from there
        at = it.text.index('\n## talk to the villagers')
        ls = it.text.rindex('\n', 0, at) + 1
        prev = it.text[ls:at]
        it.text = it.text[:ls] + '\n'.join(comment(prev[3:] + ' ' + spec['doc'])) + it.text[at:]
        it.added.append(('top comment', spec['doc']))

    kinds = spec.get('kinds') or {}
    if kinds:
        have = keys_in(it.text, 'const KINDS := {', '\n}\n')
        dup = have & set(kinds)
        if dup:
            fail('KINDS already has %s' % ', '.join(sorted(dup)))
        for a, k in kinds.items():
            if not known(k):
                print('!! KINDS %s -> %s: no lines for %s' % (a, k, k))
            if not Path('godot/assets/%s.glb' % a).exists():
                print('!! KINDS %s: no godot/assets/%s.glb' % (a, a))
        rows = pack(['%s: %s' % (gd(a), gd(k)) for a, k in kinds.items()], '\t', '\t', end=',')
        it.insert(block_end(it.text, 'const KINDS := {', '\n}\n') + 1, '\n'.join(rows) + '\n', 'KINDS')

    sk = spec.get('section_kinds') or {}
    if sk:
        have = keys_in(it.text, 'const SECTION_KINDS := {', '\n}\n')
        dup = have & set(sk)
        if dup:
            fail('SECTION_KINDS already has %s' % ', '.join(sorted(dup)))
        for sec, m in sk.items():
            for a, k in m.items():
                if not known(k):
                    print('!! SECTION_KINDS %s: no lines for %s' % (sec, k))
        rows = ['\t%s: %s,' % (gd(sec), gd(m)) for sec, m in sk.items()]
        it.insert(block_end(it.text, 'const SECTION_KINDS := {', '\n}\n') + 1, '\n'.join(rows) + '\n', 'SECTION_KINDS')
    if spec.get('section_doc'):
        it.text = extend_sentence(it.text, '## A section where an asset is something else', spec['section_doc'])
        it.added.append(('SECTION_KINDS comment', spec['section_doc']))
    elif sk:
        print('!! section_kinds without a section_doc for the comment above SECTION_KINDS')

    if not things:
        return
    reach = ['%s: %s' % (gd(t['kind']), gd(t['reach'])) for t in things if 'reach' in t]
    if reach:
        append_to_dict(it, 'const REACH := {', reach, 'REACH')
    rows = []
    for t in things:
        rows.append('\t%s: [' % gd(t['kind']))
        rows += ['\t\t%s,' % gd(l) for l in t['lines']]
        rows.append('\t],')
    it.insert(block_end(it.text, 'const LINES := {', '\n}\n') + 1, '\n'.join(rows) + '\n', 'LINES')

    f = it.text.index('func prompt(')
    ret = it.text.index('\n\treturn ""\n', f)
    new = ''.join('\n\t\t%s:\n\t\t\treturn %s' % (gd(t['kind']), gd('Q  ' + t['prompt'])) for t in things)
    it.insert(ret, new, 'prompt()')

    f = it.text.index('func act(')
    h = it.text.index('\t\t\tvar heads := {"vardo":', f)
    case_end = it.text.rindex(':\n', 0, h)
    case_start = it.text.rindex('\n', 0, case_end) + 1
    case = it.text[case_start:case_end]
    names = [gd(t['kind']) for t in things]
    it.text = it.text[:case_start] + case + ', ' + ', '.join(names) + it.text[case_end:]
    it.added.append(('act() case', ', '.join(names)))
    heads = ['%s: %s' % (gd(t['kind']), gd(t['head'])) for t in things]
    append_to_dict(it, '\t\t\tvar heads := {"vardo":', heads, 'heads', indent='\t\t\t\t\t')


def extend_sentence(s, start_marker, text):
    """'<start_marker>..., A and B. Next' -> '..., A, B and <text>. Next' (the first sentence of the comment),
    rewrapping the comment from the line that changed to its end."""
    i = s.index(start_marker)
    e = s.index('\nconst ', i)
    old = s[i:e].split('\n')
    flat = ' '.join(l[3:] for l in old)
    j = re.compile(r'\.(?= |$)').search(flat).start()
    k = flat.rindex(' and ', 0, j)
    comma = '' if flat[k - 1] == ',' else ','  # "A, and B" already has its comma
    joint = ', ' if ' and ' in text else ' and '  # text "X and Y" makes "A, B, X and Y"
    flat = flat[:k] + comma + flat[k + 4:j] + joint + text + flat[j:]
    # keep the lines before the change as they are; rewrap the rest
    keep, used = [], 0
    for l in old:
        if used + len(l) - 3 >= k:
            break
        keep.append(l)
        used += len(l) - 3 + 1
    return s[:i] + '\n'.join(keep + comment(flat[used:])) + s[e:]


def godot_path():
    machine = Path(os.environ.get('ASSETGARDEN_MACHINE') or Path.home() / '.assetgarden' / 'machine.yaml')
    for f in (Path('config.yaml'), machine):  # the world's config wins over the machine file
        if not f.exists():
            continue
        for line in f.read_text(encoding='utf-8').splitlines():
            if line.startswith('godot:'):
                return line.split(':', 1)[1].strip()
    fail(f'no godot: in config.yaml or {machine}')


def check(names):
    g = godot_path()
    ok = True
    for n in names:
        r = subprocess.run([g, '--headless', '--path', 'godot', '--check-only', '--script', 'res://world/' + n],
                           capture_output=True, text=True, timeout=300)
        errs = [l for l in (r.stdout + r.stderr).splitlines() if 'ERROR' in l or 'Parse Error' in l]
        print('%s: %s' % (n, 'parses' if r.returncode == 0 and not errs else 'FAILED'))
        for l in errs[:10]:
            print('   ', l)
        ok = ok and r.returncode == 0 and not errs
    return ok


def main(argv):
    if not argv or argv[0].startswith('-'):
        sys.exit(__doc__)
    spec = yaml.safe_load(Path(argv[0]).read_text(encoding='utf-8')) or {}
    dry = '--dry-run' in argv
    ev, ph, tk, it = Script('events.gd'), Script('photos.gd'), Script('talk.gd'), Script('interactions.gd')
    wire_events(spec, ev, ph, tk)
    wire_photos(spec, ph)
    wire_interactions(spec, it)
    changed = []
    for sc in (ev, ph, tk, it):
        for what, new in sc.added:
            print('%s %s: %s' % (sc.path.name, what, new.count('\n') + 1 if '\n' in new.strip() else new[:90]))
        if dry:
            continue
        if sc.save():
            changed.append(sc.path.name)
    if dry:
        print('(dry run: nothing written)')
        return
    print('changed: %s' % (', '.join(changed) or 'nothing'))
    i = ph.text.index('const SHOTS := [')
    n_shots = len(re.findall(r'^\t\["', ph.text[i:block_end(ph.text, 'const SHOTS := [', '\n]\n')], re.M))
    print('album: %d shots (the photos.gd row in docs/sections.md)' % n_shots)
    if changed and '--no-check' not in argv and not check(changed):
        sys.exit(1)


if __name__ == '__main__':
    main(sys.argv[1:])
