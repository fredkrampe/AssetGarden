"""Render a batch for review in one go: the saves backed up, each section's shots, the events, the sheets.

Run from the repo root, in the background (a minute or so a section):
    uv run python .claude/skills/add-sections/scripts/render.py $SCRATCH/bNN NAME ... [--events ID ...]
        [--no-shots] [--force-backup]

In order:
1. Refuses while Godot is running (the player may be walking), then backs up the player's saves to bNN/saves
   (saves.py backup). An existing backup is kept: it is the state before the batch's first render. --force-backup
   takes a new one.
2. `uv run ag world NAME --shots` for each section, one at a time, each logged to bNN/shot_NAME.log; a failure is
   reported and the rest go on. --no-shots skips this (for events alone).
3. event_shots.py for the --events named, with --sheet (one sheet of them all).
4. sheet.py for the sections rendered.
5. saves.py check: renders run with a user folder of their own, so nothing should have changed; anything that
   did is the player's own play (or a run that was not isolated): look, and restore only what you are sure of.

Prints the sheets to read at the end. Exits 1 if any render failed.
"""
import argparse
import subprocess
import sys
import time
from pathlib import Path

K = Path(__file__).parent
sys.path.insert(0, str(K))
from saves import godot_running  # noqa: E402


def run(cmd, log=None):
    """Run a command, its output to log (or captured); returns (returncode, output tail)."""
    if log:
        with open(log, 'w', encoding='utf-8', newline='\n') as f:
            r = subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, text=True, encoding='utf-8', errors='replace')
        tail = Path(log).read_text(encoding='utf-8', errors='replace').strip().splitlines()[-3:]
        return r.returncode, '\n'.join(tail)
    r = subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8', errors='replace')
    return r.returncode, (r.stdout + r.stderr).strip()


def say(text):
    print(text, flush=True)


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('batch', type=Path, help='the batch folder, $SCRATCH/bNN')
    ap.add_argument('names', nargs='*')
    ap.add_argument('--events', nargs='+', default=[])
    ap.add_argument('--no-shots', action='store_true')
    ap.add_argument('--force-backup', action='store_true')
    a = ap.parse_args()
    if not a.names and not a.events:
        sys.exit('name sections to render, or --events')
    py = [sys.executable]

    running = godot_running()
    if running:
        sys.exit(f'Godot is running ({", ".join(running)}): the player may be walking. Ask before rendering.')
    saves = a.batch / 'saves'
    if a.force_backup or not (saves / 'md5.txt').exists():
        code, out = run(py + [str(K / 'saves.py'), 'backup', str(saves)])
        say(out)
        if code:
            sys.exit(1)
    else:
        say(f'saves: keeping the backup in {saves}')

    failed = []
    if a.names and not a.no_shots:
        for k, name in enumerate(a.names, 1):
            t = time.time()
            log = a.batch / f'shot_{name}.log'
            code, tail = run(['uv', 'run', 'ag', 'world', name, '--shots'], log)
            mark = 'ok' if code == 0 else f'FAILED (exit {code}, see {log})'
            say(f'[{k}/{len(a.names)}] {name}: {mark}, {time.time() - t:.0f} s')
            if code:
                failed.append(name)
                say('    ' + tail.replace('\n', '\n    '))

    sheets = []
    if a.events:
        say(f'events: {" ".join(a.events)}')
        code, out = run(py + [str(K / 'event_shots.py'), *a.events, '--sheet'])
        say('    ' + out.replace('\n', '\n    '))
        if code:
            failed.append('events')
        sheets += [l.strip() for l in out.splitlines() if l.strip().endswith('events_sheet.png')]

    done = [n for n in a.names if n not in failed]
    if done:
        code, out = run(py + [str(K / 'sheet.py'), *done])
        sheets += [l.strip() for l in out.splitlines() if l.strip().endswith('.png')]
        for l in out.splitlines():
            if not l.strip().endswith('.png'):
                say(l)

    code, out = run(py + [str(K / 'saves.py'), 'check', str(saves)])
    say('saves: ' + out.replace('\n', '\nsaves: '))

    say('sheets to read:' if sheets else 'no sheets made')
    for s in sheets:
        say('  ' + s)
    if failed:
        say(f'failed: {", ".join(failed)}')
        sys.exit(1)


if __name__ == '__main__':
    main()
