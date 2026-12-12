"""Protect the player's saves around Godot runs (AGENTS.md "Protect the player's saves"), one command a step.

    uv run python .claude/skills/add-sections/scripts/saves.py backup  DIR   # before a batch of Godot runs
    uv run python .claude/skills/add-sections/scripts/saves.py check   DIR   # what changed since, and how
    uv run python .claude/skills/add-sections/scripts/saves.py restore DIR [--only F.json ...] [--yes]

The saves are the `*.json` files in the game's user folder (AppData/Roaming/Godot/app_userdata/<config/name in godot/project.godot>).

backup  refuses while Godot is running (the player may be in the middle of a walk), copies every save to DIR
        and writes DIR/md5.txt.
check   lists the files that changed, appeared or went since the backup, with their times and sizes. A file
        changed while the player was playing is theirs: never put it back.
restore puts back only the changed files you name with --only, or all changed ones; it shows what it would do
        and does it only with --yes. It refuses while Godot is running.

The user often plays while you work, and a blind restore once wiped their progress: check first, then restore
only the files your own runs changed (a render that meets a new asset rewrites bird_perches.json).
"""
import argparse, datetime, hashlib, shutil, subprocess, sys
from pathlib import Path

def project_name(project_godot=Path('godot') / 'project.godot'):
    """The Godot project's `config/name`, which names its user folder (each world has its own)."""
    for line in project_godot.read_text(encoding='utf-8').splitlines():
        if line.startswith('config/name='):
            return line.split('=', 1)[1].strip().strip('"')
    sys.exit(f'no config/name in {project_godot}')


SAVES = Path.home() / 'AppData' / 'Roaming' / 'Godot' / 'app_userdata' / project_name()


def md5(p):
    return hashlib.md5(p.read_bytes()).hexdigest()


def godot_running():
    try:
        out = subprocess.run(['tasklist'], capture_output=True, text=True, errors='replace').stdout
    except OSError:
        return False
    return [ln.split()[0] for ln in out.splitlines() if 'godot' in ln.lower()]


def when(p):
    return datetime.datetime.fromtimestamp(p.stat().st_mtime).strftime('%H:%M:%S')


def load_list(d):
    f = d / 'md5.txt'
    if not f.exists():
        sys.exit(f'no {f}: run `saves.py backup {d}` first')
    out = {}
    for ln in f.read_text(encoding='utf-8').splitlines():
        h, name = ln.split(None, 1)
        out[name.lstrip('*')] = h
    return out


def changes(d):
    was = load_list(d)
    now = {p.name: md5(p) for p in sorted(SAVES.glob('*.json'))}
    changed = [n for n in was if n in now and now[n] != was[n]]
    gone = [n for n in was if n not in now]
    new = [n for n in now if n not in was]
    return was, changed, gone, new


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('action', choices=['backup', 'check', 'restore'])
    ap.add_argument('dir', type=Path)
    ap.add_argument('--only', nargs='+', default=None, help='restore just these files')
    ap.add_argument('--yes', action='store_true', help='restore for real (otherwise only show what it would do)')
    ap.add_argument('--saves', type=Path, default=None, help=argparse.SUPPRESS)  # another folder, for tests
    a = ap.parse_args()
    d = a.dir
    if a.saves:
        global SAVES
        SAVES = a.saves

    if a.action == 'backup':
        running = godot_running()
        if running:
            sys.exit(f'Godot is running ({", ".join(running)}): the player may be walking. Ask before any Godot run.')
        d.mkdir(parents=True, exist_ok=True)
        files = sorted(SAVES.glob('*.json'))
        lines = []
        for p in files:
            shutil.copy2(p, d / p.name)
            lines.append(f'{md5(p)}  {p.name}')
        (d / 'md5.txt').write_text('\n'.join(lines) + '\n', encoding='utf-8', newline='\n')
        print(f'backed up {len(files)} saves to {d}')
        return

    was, changed, gone, new = changes(d)
    if a.action == 'check':
        if not (changed or gone or new):
            print(f'all {len(was)} saves unchanged')
            return
        for n in changed:
            p = SAVES / n
            print(f'  changed  {n}  ({when(p)}, {(d / n).stat().st_size:,} -> {p.stat().st_size:,} bytes)')
        for n in new:
            print(f'  new      {n}  ({when(SAVES / n)})')
        for n in gone:
            print(f'  gone     {n}')
        print('restore only what your own runs changed: `saves.py restore DIR --only NAME ... --yes`')
        sys.exit(1)

    running = godot_running()
    if running:
        sys.exit(f'Godot is running ({", ".join(running)}): restoring now would fight the game. Not restoring.')
    todo = [n for n in changed + gone if a.only is None or n in a.only]
    if a.only:
        for n in a.only:
            if n not in changed + gone:
                print(f'  {n}: unchanged since the backup, nothing to restore')
    if not todo:
        print('nothing to restore')
        return
    for n in todo:
        print(f'  {"restore" if a.yes else "would restore"}  {n}')
        if a.yes:
            shutil.copy2(d / n, SAVES / n)
    if not a.yes:
        print('add --yes to do it')


if __name__ == '__main__':
    main()
