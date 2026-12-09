"""Render an event at its time: reads it from events.gd and runs `ag world SECTION --shots` when it is on.

    uv run python .claude/skills/add-sections/scripts/event_shots.py EVENT_ID [EVENT_ID ...] [--place N] [--at F]
    uv run python .claude/skills/add-sections/scripts/event_shots.py --list [SECTION ...]

For each event it works out what `ag world` needs for the event to be under way:
  --season  the middle of the event's "season" (midsummer, 1.5, if it has none, as screenshots always are)
  --hour    a point in its hours (--at, 0-1, default 0.5: half way), with "rise"/"set" ends put at that season's
            sunrise and sunset (seasons.gd), as events.gd today_hours() does
  --weather fair (an event that needs "dry" or "clear" weather is then on)
  --day     a day it is due on, for one that comes every few nights (events.gd: the evening's day counts, so a
            small-hours event needs the next day)
  --look    the event's place (its first, or --place N), so two of the pictures look straight at it
and prints the command before running it. The pictures go to <data_root>/qa/world/SECTION_<hour>h[_fair]_<season>
[_d<day>]/ (08_look and 09_look_high are the event); it prints the `sheet.py` line for the folder. --sheet then
puts every event named on one sheet, <data_root>/qa/world/sheets/events_sheet.png: a row each, its two look
pictures side by side (with --dry-run it makes the sheet from the renders already there, without rendering).

Back up the player's saves first (saves.py backup) and check them after: these are Godot runs. An event that needs
ice ("need": "ice", the frost fair) shows only when the season's cold has frozen the water hard; it is rendered
mid-season and may not be on. --list prints every event (or those at SECTION) with its hours, season and places.
"""
import argparse, json, re, subprocess, sys
from pathlib import Path

EVENTS_GD = Path('godot/world/events.gd')
SEASONS_GD = Path('godot/world/seasons.gd')


def gd_const(text, name):
    m = re.search(rf'^const {name} := (.+?)(\s*#.*)?$', text, re.M)
    v = m.group(1).strip()
    vm = re.match(r'Vector2\(([-\d.]+),\s*([-\d.]+)\)', v)
    return (float(vm.group(1)), float(vm.group(2))) if vm else float(v)


SEASON_TEXT = SEASONS_GD.read_text(encoding='utf-8')
DAY_H = gd_const(SEASON_TEXT, 'DAY_H')
NOON_H = gd_const(SEASON_TEXT, 'NOON_H')
MIDSUMMER = gd_const(SEASON_TEXT, 'MIDSUMMER')


def events():
    """The EVENTS list of events.gd, each entry as a dict (GDScript dict literals are nearly JSON)."""
    text = EVENTS_GD.read_text(encoding='utf-8')
    start = text.index('const EVENTS := [')
    out, i = [], start
    while True:
        i = text.find('{"id":', i)
        if i < 0:
            break
        depth, j = 0, i
        while True:
            c = text[j]
            if c == '{':
                depth += 1
            elif c == '}':
                depth -= 1
                if depth == 0:
                    break
            elif c == '"':
                j = text.index('"', j + 1)
            j += 1
        body = text[i:j + 1]
        body = re.sub(r'Vector[23]\(([^)]*)\)', r'[\1]', body)
        body = re.sub(r',\s*([}\]])', r'\1', body)
        out.append(json.loads(body))
        i = j + 1
    return out


def summery(p):
    import math
    return (math.cos(2 * math.pi * (p - MIDSUMMER) / 4.0) + 1.0) / 2.0


def sun(p):
    day = DAY_H[0] + (DAY_H[1] - DAY_H[0]) * summery(p)
    return NOON_H - day / 2, NOON_H + day / 2


def hour_of(end, rise, set_):
    if not isinstance(end, str):
        return float(end) % 24
    base = rise if end.startswith('rise') else set_
    off = end.removeprefix('rise').removeprefix('set')
    return (base + (float(off) if off else 0.0)) % 24


def plan(e, at=0.5, place=0):
    if 'season' in e:
        a, b = e['season']
        p = (a + ((b - a) % 4) / 2) % 4
    else:
        p = MIDSUMMER
    rise, set_ = sun(p)
    h0, h1 = hour_of(e['hours'][0], rise, set_), hour_of(e['hours'][1], rise, set_)
    span = (h1 - h0) % 24
    h = round((h0 + span * at) % 24, 2)
    every = int(e.get('every', 1))
    day = None
    if every > 1 or h < 12:
        # events.gd: the evening's day is `day` from noon, `day - 1` past midnight; due when (evening - 1) % every == 0
        day = 1 if h >= 12 else 2
    sec, x, z = e['at'][min(place, len(e['at']) - 1)]
    cmd = ['uv', 'run', 'ag', 'world', sec, '--shots', '--hour', f'{h:g}', '--season', f'{p:g}']
    if e.get('weather'):
        cmd += ['--weather', 'fair']
    if day is not None:
        cmd += ['--day', str(day)]
    if not sec.startswith('lake:'):
        cmd += ['--look', f'{x:g},{z:g}']
    # the folder `ag world --shots` names (cli.py world): section, hour, weather, season, day
    folder = (f'{sec}_{h:g}h' + ('_fair' if e.get('weather') else '') + f'_{p:g}'
              + (f'_d{day}' if day is not None else ''))
    return dict(section=sec, hour=h, season=p, day=day, window=(h0, h1), cmd=cmd, folder=folder)


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('ids', nargs='*')
    ap.add_argument('--list', action='store_true', help='list the events (those at the sections named)')
    ap.add_argument('--at', type=float, default=0.5, help='how far into its hours to render, 0-1 (default 0.5)')
    ap.add_argument('--place', type=int, default=0, help="which of the event's places (0: the first)")
    ap.add_argument('--dry-run', action='store_true', help='print the commands only')
    ap.add_argument('--sheet', action='store_true',
                    help='then one sheet of every event named: its 08_look and 09_look_high side by side '
                         '(with --dry-run, from the renders already there)')
    a = ap.parse_args()
    evs = events()
    by_id = {e['id']: e for e in evs}

    if a.list:
        for e in evs:
            secs = [pl[0] for pl in e['at']]
            if a.ids and not set(secs) & set(a.ids):
                continue
            pl = plan(e)
            season = f"season {e['season'][0]:g}-{e['season'][1]:g}" if 'season' in e else 'all year'
            print(f"{e['id']:<22} {e['kind']:<10} {pl['window'][0]:5.2f}-{pl['window'][1]:5.2f}h  {season:<16} "
                  f"every {e.get('every', 1)}  {e.get('weather') or 'any':<5}  {', '.join(secs)}")
        return
    if not a.ids:
        sys.exit('name an event id (or --list)')
    for k in a.ids:
        if k not in by_id:
            near = [i for i in by_id if k in i]
            sys.exit(f'no event {k!r}' + (f' (did you mean {", ".join(near)}?)' if near else ''))
    rendered = []
    for k in a.ids:
        e = by_id[k]
        pl = plan(e, a.at, a.place)
        rendered.append((k, pl))
        if e.get('need') == 'ice':
            print(f'{k}: needs the water frozen hard; at season {pl["season"]:g} it may not be')
        if pl['section'].startswith('lake:'):
            print(f'{k}: on a lake\'s ice ({pl["section"]}): render a section by that lake by hand')
            continue
        print(f'{k} ({e["name"]}): {pl["window"][0]:.2f}-{pl["window"][1]:.2f}h at season {pl["season"]:g}')
        print('  ' + ' '.join(pl['cmd']))
        if a.dry_run:
            continue
        res = subprocess.run(pl['cmd'], capture_output=True, text=True, encoding='utf-8', errors='replace')
        last = (res.stdout.strip().splitlines() or ['(no output)'])[-1]
        print('  ' + last)
        if res.returncode:
            print(res.stdout[-1500:] + res.stderr[-1500:])
            sys.exit(res.returncode)
        print(f'  the event: 08_look.png, 09_look_high.png; sheet: sheet.py {pl["folder"]}')
    if a.sheet:
        print(event_sheet([(k, pl) for k, pl in rendered if not pl['section'].startswith('lake:')]))


def event_sheet(items, width=640):
    """One sheet: a row per event, its 08_look and 09_look_high side by side, labelled. Returns its path."""
    from PIL import Image, ImageDraw
    sys.path.insert(0, '.')
    from assetgarden.cli import load_project
    root = Path(load_project().config.data_root) / 'qa' / 'world'
    rows = []
    for k, pl in items:
        pics = [root / pl['folder'] / f for f in ('08_look.png', '09_look_high.png')]
        rows.append((k, pl, [p for p in pics if p.exists()]))
    first = next((p[0] for _, _, p in rows if p), None)
    if first is None:
        return 'no event pictures to put on a sheet (render them first)'
    with Image.open(first) as im:
        h = round(width * im.height / im.width)
    sheet = Image.new('RGB', (2 * width, len(rows) * h), (30, 30, 30))
    d = ImageDraw.Draw(sheet)
    for r, (k, pl, pics) in enumerate(rows):
        for c, p in enumerate(pics):
            with Image.open(p) as im:
                sheet.paste(im.convert('RGB').resize((width, h)), (c * width, r * h))
        text = f'{k}  {pl["hour"]:g}h, season {pl["season"]:g}' + ('' if pics else '  (not rendered)')
        w = int(d.textlength(text)) + 10
        d.rectangle([0, r * h, w, r * h + 16], fill=(0, 0, 0) if pics else (160, 20, 20))
        d.text((5, r * h + 2), text, fill=(255, 255, 255))
    out = root / 'sheets'
    out.mkdir(parents=True, exist_ok=True)
    path = out / 'events_sheet.png'
    sheet.save(path)
    return path


if __name__ == '__main__':
    main()
