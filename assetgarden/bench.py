"""`ag bench`: how a section renders when it is full. Walks a camera along the section's walk path in Godot
(vsync off) and reports frame times and what the renderer had to draw: draw calls, triangles, objects.

Without a section name it benches a generated stress section, `bench_woods`: a 48 m tile of dense woods
(trees, undergrowth, rocks, small things) on either side of a dirt path, seeded so every run is the same.
Its scene is written to godot/world/sections/bench_woods.tscn (gitignored) and never joins world.yaml.

On a fast GPU the frame times flatter the scene; the draw calls and triangles are what decide how it runs
on an ordinary machine, so watch those too.
"""
from __future__ import annotations

import json
import math
import random

from . import sections
from .sections import HALF, Prop, Section, Surface

BENCH_NAME = "bench_woods"

# (asset ids, how many, spacing radius in metres), biggest first so the smaller things fill in round them
WOODS_MIX = [
    (["tree_oak_01", "tree_oak_02", "tree_birch_01", "tree_birch_02", "tree_fir_01", "tree_fir_02"], 130, 1.6),
    (["tree_dead_01"], 6, 1.2),
    (["boulder_01", "boulder_02", "boulder_03", "log_fallen"], 24, 1.2),
    (["bush_01", "bush_02"], 100, 0.9),
    (["stones_01", "mushrooms_01"], 60, 0.4),
    (["fern_01"], 260, 0.45),
]
PATH_HALF_W = 1.8  # keep the path clear


def stress_section(scale: float = 1.0, seed: int = 7) -> Section:
    """A dense woods tile; `scale` multiplies every count (1 = about 480 props: the tile is then full)."""
    rnd = random.Random(seed)
    walk = [(-HALF, 2.0), (-10.0, -3.0), (6.0, 4.0), (HALF, -1.0)]
    placed: list[tuple[float, float, float]] = []  # x, z, spacing radius

    def path_dist(x: float, z: float) -> float:
        best = math.inf
        for (ax, az), (bx, bz) in zip(walk, walk[1:]):
            dx, dz = bx - ax, bz - az
            t = max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)))
            best = min(best, math.hypot(x - ax - t * dx, z - az - t * dz))
        return best

    props: list[Prop] = []
    for ids, count, r in WOODS_MIX:
        want = round(count * scale)
        for _ in range(want * 40):
            if want == 0:
                break
            x, z = rnd.uniform(-HALF + 1, HALF - 1), rnd.uniform(-HALF + 1, HALF - 1)
            if path_dist(x, z) < PATH_HALF_W + r:
                continue
            if any(math.hypot(x - px, z - pz) < r + pr for px, pz, pr in placed):
                continue
            placed.append((x, z, r))
            props.append(Prop(id=rnd.choice(ids), x=round(x, 2), z=round(z, 2), turn=round(rnd.uniform(-180, 180), 1),
                              scale=round(rnd.uniform(0.85, 1.15), 2)))
            want -= 1
    return Section(name=BENCH_NAME, theme="woods",
                   surfaces=[Surface(name="path", kind="dirt", width=2.4, ruts=False, points=walk)],
                   props=props, walk=walk)


def write_stress_scene(scale: float = 1.0) -> tuple[int, str]:
    """Build bench_woods.tscn; returns (number of props, path)."""
    from .world import SECTIONS_DIR
    s = stress_section(scale)
    dest = SECTIONS_DIR / f"{BENCH_NAME}.tscn"
    dest.write_text(sections.build_tscn(s), "utf-8", newline="\n")
    return len(s.props), str(dest)


def summary(path) -> dict:
    """The numbers world.gd wrote with --bench."""
    return json.loads(open(path, encoding="utf-8").read())
