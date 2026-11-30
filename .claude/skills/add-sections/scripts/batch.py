"""Generate a batch of sections and run every check on them in one go.

Run from the repo root:
    uv run python .claude/skills/add-sections/scripts/batch.py SCRIPT_DIR name1 name2 ... [--base BASE.json]
                                                               [--no-gen] [--no-check] [--top 4]

1. Runs SCRIPT_DIR/s_<name>.py for each name, in the order given (put a stream's upstream section first), with
   this folder and SCRIPT_DIR on PYTHONPATH. Stops at the first script that fails.
2. match.py: connectors against neighbours, and the open ones of these sections.
3. `ag world --check`: prints only its warnings (and the failure, if it fails).
4. slopes.py against BASE (default SCRIPT_DIR/base.json, written by `slopes.py SCRIPT_DIR/base.json` before the
   terrain was touched): which existing sections got steeper, lake sizes.
5. The steepest walk points of each new section, with where they are (walk 0 is `walk`, 1.. are `walks`) and a
   note when one is by an edge connector (a step where a levelled connector pad meets a slope: move the connector
   along the edge to gentler ground, or soften the cell's relief). Over 30 degrees is flagged.
"""
import argparse
import math
import os
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent


def run(cmd, env=None, quiet=False):
    p = subprocess.run(cmd, capture_output=True, text=True, env=env, encoding='utf-8', errors='replace')
    if not quiet or p.returncode:
        sys.stdout.write(p.stdout)
        sys.stdout.write(p.stderr)
    return p


def steepest(names, top):
    sys.path.insert(0, '.')
    from assetgarden import world as W
    wd = W.load_world()
    loaded = W.load_sections(wd)
    g = W.terrain_world(wd, loaded)
    for name in names:
        e = next(s for s in wd.sections if s.name == name)
        ox, oz = W.origin(e)
        sec = loaded[name]
        pts = []
        for k, ln in enumerate([sec.walk] + list(sec.walks)):
            for a, b in zip(ln, ln[1:]):
                n = max(1, int(math.dist(a, b) / 0.5))
                for i in range(n):
                    p = (a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n)
                    q = (a[0] + (b[0] - a[0]) * (i + 1) / n, a[1] + (b[1] - a[1]) * (i + 1) / n)
                    dh = g.height(ox + q[0], oz + q[1]) - g.height(ox + p[0], oz + p[1])
                    pts.append((math.degrees(math.atan2(abs(dh), math.dist(p, q))), k, p))
        pts.sort(reverse=True)
        shown, out = [], []
        for deg, k, p in pts:
            if any(math.dist(p, s) < 3 for s in shown):
                continue  # one entry per stretch
            shown.append(p)
            near = [c.name for c in sec.connectors if math.dist(p, c.at) < 4 and max(abs(c.at[0]), abs(c.at[1])) >= 24]
            flag = ' OVER 30' if deg > 30 else ''
            note = f' by {near[0]} connector' if near else ''
            out.append(f'{deg:4.1f}{flag} walk {k} at ({p[0]:.1f}, {p[1]:.1f}){note}')
            if len(out) == top:
                break
        print(f'  {name}: ' + '; '.join(out))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('script_dir')
    ap.add_argument('names', nargs='+')
    ap.add_argument('--base')
    ap.add_argument('--no-gen', action='store_true')
    ap.add_argument('--no-check', action='store_true')
    ap.add_argument('--top', type=int, default=4)
    a = ap.parse_args()
    sd = Path(a.script_dir)
    env = dict(os.environ)
    env['PYTHONPATH'] = os.pathsep.join([str(HERE), str(sd)] + ([env['PYTHONPATH']] if env.get('PYTHONPATH') else []))
    py = sys.executable

    if not a.no_gen:
        print('== generate')
        for n in a.names:
            p = run([py, str(sd / f's_{n}.py')], env, quiet=True)
            if p.returncode:
                sys.exit(f'{n}: script failed')
            print('  ' + (p.stdout.strip().splitlines() or [n])[-1])

    print('== connectors')
    run([py, str(HERE / 'match.py')] + a.names)

    if not a.no_check:
        print('== ag world --check')
        p = subprocess.run(['uv', 'run', 'ag', 'world', '--check'], capture_output=True, text=True, encoding='utf-8',
                           errors='replace')
        text = p.stdout + p.stderr
        # the check prints a long wrapped list of sections it built; keep only the lines that say something
        keep = [ln for ln in text.splitlines()
                if any(w in ln.lower() for w in ('warn', 'error', 'spill', 'dry', 'join', 'unknown', 'fit',
                                                 'traceback', 'mismatch', 'fail'))]
        print('\n'.join('  ' + ln for ln in keep) if keep else '  clean')
        if p.returncode:
            print(text[-3000:])
            sys.exit('ag world --check failed')

    base = Path(a.base) if a.base else sd / 'base.json'
    print(f'== slopes vs {base.name}')
    if base.exists():
        p = run([py, str(HERE / 'slopes.py'), str(sd / 'after.json'), str(base)], quiet=True)
        new = set(a.names)
        for ln in p.stdout.splitlines():
            if ln.split(' ')[0] not in new:
                print('  ' + ln)
    else:
        print(f'  no {base} (snapshot it with slopes.py before touching the terrain)')

    print('== steepest walk points')
    steepest(a.names, a.top)


if __name__ == '__main__':
    main()
