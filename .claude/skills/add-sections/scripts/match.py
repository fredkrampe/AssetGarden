"""Check every connector against its neighbour's, and list the open ones of the sections named on the command line.

Run from the repo root: uv run python .claude/skills/add-sections/scripts/match.py [new_section ...]
"""
import sys
import yaml

w = yaml.safe_load(open('world.yaml', encoding='utf-8'))
grid = {tuple(s['grid']): s['name'] for s in w['sections']}
new = set(sys.argv[1:])


def conns(n):
    return yaml.safe_load(open(f'godot/world/sections/{n}.yaml', encoding='utf-8')).get('connectors', [])


bad = 0
for (c, r), n in grid.items():
    for k in conns(n):
        x, z = k['at']
        if x >= 24: nb, want = (c + 1, r), (-24, z)
        elif x <= -24: nb, want = (c - 1, r), (24, z)
        elif z <= -24: nb, want = (c, r + 1), (x, 24)
        else: nb, want = (c, r - 1), (x, -24)
        if nb in grid:
            if not any(tuple(q['at']) == want and q['width'] == k['width'] for q in conns(grid[nb])):
                print('MISMATCH', n, k, '->', grid[nb]); bad += 1
        elif n in new:
            print('open:', n, k['name'], k['at'])
print('connectors ok' if not bad else f'{bad} mismatch(es)')
