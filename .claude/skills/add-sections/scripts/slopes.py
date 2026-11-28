"""Snapshot the steepest stretch of every section's walks and every lake's size; compare with an earlier snapshot.

Run from the repo root: uv run python .claude/skills/add-sections/scripts/slopes.py NEW.json [BASE.json]
Slopes are sampled over 2 m, so stream fords read high: compare snapshots, don't read them as absolutes.
"""
import sys, math, json
sys.path.insert(0, '.')
from assetgarden import world as W, terrain as T
wd = W.load_world(); loaded = W.load_sections(wd); g = W.terrain_world(wd, loaded)
out = {}
for s in wd.sections:
    if s.name not in loaded: continue
    sec = loaded[s.name]; ox, oz = W.origin(s); worst = 0
    for line in [sec.walk] + sec.walks:
        pts = []
        for (ax, az), (bx, bz) in zip(line, line[1:]):
            n = max(1, math.ceil(math.dist((ax, az), (bx, bz)) / 1.0))
            pts += [(ax + (bx - ax) * k / n, az + (bz - az) * k / n) for k in range(n)]
        pts.append(line[-1])
        hs = [g.height(ox + x, oz + z) for x, z in pts]
        for i in range(len(pts) - 2):
            d = math.dist(pts[i], pts[i + 2])
            if d > 0: worst = max(worst, math.degrees(math.atan(abs(hs[i + 2] - hs[i]) / d)))
    out[s.name] = round(worst, 1)
for lk in wd.terrain.lakes:
    try:
        a = T.flood(g, lk); x0, z0, x1, z1 = a.rect; out['lake:' + lk.name] = f"{x1-x0:.0f}x{z1-z0:.0f}"
    except ValueError as e: out['lake:' + lk.name] = str(e)
json.dump(out, open(sys.argv[1], 'w'), indent=0)
if len(sys.argv) > 2:
    base = json.load(open(sys.argv[2]))
    for k, v in out.items():
        if base.get(k) != v: print(k, base.get(k), '->', v)
