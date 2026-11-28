"""Empty grid cells that existing connectors face, with their terrain height and neighbours (E/W/N/S).

Run from the repo root: uv run python .claude/skills/add-sections/scripts/cells.py
"""
import yaml
from collections import defaultdict
w=yaml.safe_load(open('world.yaml', encoding='utf-8'))
grid={tuple(s['grid']):s['name'] for s in w['sections']}
heights={(h[0],h[1]):h[2:] for h in w['terrain']['heights']}
cells=defaultdict(list)
for (c,r),n in grid.items():
    d=yaml.safe_load(open(f'godot/world/sections/{n}.yaml', encoding='utf-8'))
    for k in d.get('connectors',[]):
        x,z=k['at']
        if x>=24: nb=(c+1,r);side='E'
        elif x<=-24: nb=(c-1,r);side='W'
        elif z<=-24: nb=(c,r+1);side='N'
        else: nb=(c,r-1);side='S'
        if nb not in grid: cells[nb].append(f"{n}.{side}@{k['at']}")
for nb in sorted(cells,key=lambda k:-len(cells[k])):
    adj=[grid.get((nb[0]+dx,nb[1]+dy),'-') for dx,dy in((1,0),(-1,0),(0,1),(0,-1))]
    print(nb,heights.get(nb,'base'),cells[nb],'E/W/N/S:',adj)
