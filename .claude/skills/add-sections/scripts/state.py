"""A batch's checklist, kept in $SCRATCH/bNN/state.md, so work cut off (a reboot, a long session) picks up where it
stopped.

    uv run python .claude/skills/add-sections/scripts/state.py DIR init NAME ... [--assets ID ...]
    uv run python .claude/skills/add-sections/scripts/state.py DIR                 # show it, and the next step
    uv run python .claude/skills/add-sections/scripts/state.py DIR done N [NOTE]   # tick step N, with a note
    uv run python .claude/skills/add-sections/scripts/state.py DIR undo N
    uv run python .claude/skills/add-sections/scripts/state.py DIR note TEXT       # add a line under Notes

init writes the steps of the add-sections skill as a checklist with the batch's sections and new assets (it
refuses to overwrite one). Read it first when resuming a batch; tick each step as it is done. The notes are for
what the next step needs to know: a QA failure accepted, a connector moved, a fix still to render.
"""
import datetime
import re
import sys
from pathlib import Path

STEPS = [
    'cells picked; names checked (names.py)',
    'new assets added to assets/*.yaml and started (ag run, wait_run.py); imported',
    'base.json snapshot (slopes.py); terrain registered (register.py, probe.py)',
    'section scripts written; batch.py: connectors ok, world check clean, no steeper slopes',
    'no bare squares (fill.py, fillin.py)',
    'rendered and reviewed (render.py, sheets); fixes re-rendered',
    'wired (wire.py); events rendered and seen (event_shots.py --sheet)',
    'docs (docs.py, counts.py --check)',
    'saves checked (saves.py check); unit tests if Python changed',
    'committed (only when the user asks)',
]


def now():
    return datetime.datetime.now().strftime('%Y-%m-%d %H:%M')


def main(argv):
    if not argv or argv[0].startswith('-'):
        sys.exit(__doc__)
    d = Path(argv[0])
    f = d / 'state.md'
    cmd = argv[1] if len(argv) > 1 else 'show'

    if cmd == 'init':
        if f.exists():
            sys.exit(f'{f} exists: not overwriting it')
        rest = argv[2:]
        assets = rest[rest.index('--assets') + 1:] if '--assets' in rest else []
        names = rest[:rest.index('--assets')] if '--assets' in rest else rest
        if not names:
            sys.exit('name the batch\'s sections')
        d.mkdir(parents=True, exist_ok=True)
        lines = [f'# {d.name}: {", ".join(names)}', '',
                 f'Started {now()}. New assets: {", ".join(assets) or "none"}.', '', '## Steps', '']
        lines += [f'- [ ] {k}. {s}' for k, s in enumerate(STEPS, 1)]
        lines += ['', '## Notes', '']
        f.write_text('\n'.join(lines) + '\n', encoding='utf-8', newline='\n')
        print(f'wrote {f}')
        return
    if not f.exists():
        sys.exit(f'no {f}: start one with `state.py {d} init NAME ...`')
    text = f.read_text(encoding='utf-8')

    if cmd in ('done', 'undo'):
        n = int(argv[2])
        note = ' '.join(argv[3:])
        pat = re.compile(rf'^- \[[ x]\] {n}\. (.*?)(?: \(done [^)]*\))?(?: : .*)?$', re.M)
        m = pat.search(text)
        if not m:
            sys.exit(f'no step {n}')
        line = (f'- [x] {n}. {m.group(1)} (done {now()})' + (f' : {note}' if note else '')
                if cmd == 'done' else f'- [ ] {n}. {m.group(1)}')
        text = text[:m.start()] + line + text[m.end():]
        f.write_text(text, encoding='utf-8', newline='\n')
    elif cmd == 'note':
        text = text.rstrip('\n') + f'\n- {now()}: {" ".join(argv[2:])}\n'
        f.write_text(text, encoding='utf-8', newline='\n')
    elif cmd != 'show':
        sys.exit(__doc__)

    print(text.rstrip('\n'))
    todo = re.search(r'^- \[ \] (\d+)\. (.*)$', text, re.M)
    print(f'\nnext: step {todo.group(1)}, {todo.group(2)}' if todo else '\nall steps done')


if __name__ == '__main__':
    main(sys.argv[1:])
