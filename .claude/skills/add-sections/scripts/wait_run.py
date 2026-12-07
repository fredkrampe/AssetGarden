"""Wait for an `ag run` to finish, by watching its log: exits when every asset is imported or anything fails.

    uv run ag run --only A --only B > $SCRATCH/run.log 2>&1      (in the background)
    uv run python .claude/skills/add-sections/scripts/wait_run.py $SCRATCH/run.log A B   (in the background too)

Exit codes, with a summary of the `[clean]`, `[qa]` and `[import]` lines either way:
  0  every asset named has an `[import] ID: ok` line
  1  a stage failed (`clean failed for: ...`, `qa failed for: ...`, `godot --import failed`), or the log went
     quiet for --dead minutes (default 5) right after a traceback: its lines are printed. A traceback the run
     goes on from (the mesh worker running out of memory, then falling back to 512) is not a failure. After a
     QA failure that is only a budget or texel-density number, import anyway with `uv run ag import --only ID`
     (SKILL.md "New assets").
  2  timed out (--timeout, minutes; default 240)
  3  the log stopped growing for --stall minutes (default 45): the run may have died; check `tasklist`

With no IDs it waits for the assets the log itself names (`[zimage] ID ...`, `[clean] ID: ...` lines), which only
works once the concept stage has started. A mesh run that falls back to 512 is not a failure.
"""
import argparse, re, sys, time
from pathlib import Path

FAIL = re.compile(r'^(\w+ failed for: .*|godot --import failed.*)$')
TRACE = 'Traceback (most recent call last):'
NAMED = re.compile(r'^\[(?:zimage|mesh|clean|qa|import)\] ([a-z0-9_]+)[: ]')
SUMMARY = re.compile(r'^\[(clean|qa|import)\] ')


def lines_of(path):
    text = path.read_text(encoding='utf-8', errors='replace') if path.exists() else ''
    # progress bars rewrite one line with carriage returns: keep only what each line ends as
    return [ln.split('\r')[-1].rstrip() for ln in text.split('\n')]


def summary(lines):
    return [ln for ln in lines if SUMMARY.match(ln)]


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('log', type=Path)
    ap.add_argument('ids', nargs='*')
    ap.add_argument('--timeout', type=float, default=240, help='minutes')
    ap.add_argument('--stall', type=float, default=45, help='minutes without the log growing')
    ap.add_argument('--dead', type=float, default=5, help='minutes quiet after a traceback that count as failed')
    ap.add_argument('--every', type=float, default=20, help='seconds between looks')
    a = ap.parse_args()

    start = time.time()
    size, grew = -1, time.time()
    while True:
        lines = lines_of(a.log)
        ids = a.ids or sorted({m.group(1) for ln in lines if (m := NAMED.match(ln))} - {'godot', 'report'})
        imported = {m.group(1) for ln in lines if (m := re.match(r'^\[import\] ([a-z0-9_]+): ok', ln))}

        now = time.time()
        cur = a.log.stat().st_size if a.log.exists() else 0
        if cur != size:
            size, grew = cur, now
        bad = [k for k, ln in enumerate(lines) if FAIL.match(ln)]
        traces = [k for k, ln in enumerate(lines) if ln.startswith(TRACE)]
        # a traceback with no stage line after it, and nothing written for a while: the run died there
        if not bad and traces and not any(NAMED.match(ln) or ln.endswith('already done')
                                          for ln in lines[traces[-1]:]) and now - grew > a.dead * 60:
            bad = [traces[-1]]
        if bad:
            k = bad[0]
            print('\n'.join(summary(lines)))
            print('-- failed:')
            print('\n'.join(lines[max(0, k - 3):k + 12]))
            sys.exit(1)
        if ids and set(ids) <= imported:
            print('\n'.join(summary(lines)))
            print(f'-- done: {", ".join(ids)} imported')
            sys.exit(0)

        if now - start > a.timeout * 60:
            print('\n'.join(summary(lines)))
            print(f'-- timed out after {a.timeout:g} min; imported so far: {", ".join(sorted(imported)) or "none"}')
            sys.exit(2)
        if now - grew > a.stall * 60:
            print('\n'.join(summary(lines)))
            print(f'-- the log has not grown for {a.stall:g} min; last lines:')
            print('\n'.join([ln for ln in lines if ln.strip()][-5:]))
            sys.exit(3)
        time.sleep(a.every)


if __name__ == '__main__':
    main()
