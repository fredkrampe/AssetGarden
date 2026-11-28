import math
from gen import *

main = [[-6, 24], [-5, 16], [-1, 8], [2, 0], [1, -10], [3, -17], [2, -24]]
east = [[2, 0], [10, -3], [17, -7], [24, -8]]
L = Layout('fairy_ring', 'countryside',
           [surf('scar_path', 1.8, main), surf('east_path', 1.8, east)],
           [conn('South', [-6, 24]), conn('North', [2, -24]), conn('East', [24, -8])],
           main, [east], seed=33)
L.ground()

# the fairy ring: glowing mushrooms in a circle round an old thorn, on the shoulder west of the path
cx, cz, R = -12, 7, 3.4
for k in range(15):
    a = 2 * math.pi * k / 15 + L.rng.uniform(-0.08, 0.08)
    L.put('mushrooms_glow_01', cx + R * math.cos(a), cz + R * math.sin(a), L.rng.uniform(-180, 180),
          L.rng.uniform(0.85, 1.2))
L.put('tree_dead_01', cx + 0.3, cz - 0.2, 40, 0.7)  # the old thorn in the middle
L.put('lantern_mote', cx - 0.6, cz + 0.8, 0, 1, 1.1)
L.put('lantern_mote', cx + 1.0, cz - 1.1, 0, 1, 1.5)
L.put('flower_glow_01', cx - 5.2, cz + 1.5, 20)
L.put('flower_glow_01', cx + 4.6, cz + 3.3, -70)
L.put('flower_glow_01', cx - 2.5, cz - 5.0, 110)
# spirit lanterns by the path as it passes the ring, a bench facing it, a runestone at the fork
L.put('lantern_spirit', -3.0, 13.5, 30)
L.put('lantern_spirit', -1.6, 4.5, -20)
L.put('lantern_spirit', 4.4, 2.4, 60)
L.put('bench_park', -3.6, 8.6, face((-3.6, 8.6), (cx, cz)))
L.put('runestone', 4.6, -1.6, face((4.6, -1.6), (2, 0)))
# birches round the ring and down the slope, bushes, heather and ferns
L.cluster(['tree_birch_01', 'tree_birch_02'], 8, -14, 6, 9, scale=(0.8, 1.15), gap=3.5)
L.scatter(['tree_birch_01', 'tree_birch_02'], 10, (6, -22, 23, 22), scale=(0.75, 1.1), gap=4)
L.scatter(['tree_oak_01'], 2, (-22, -20, -6, -6), scale=(0.8, 1.0), gap=6)
L.scatter({'boulder_01': 2, 'boulder_02': 3, 'boulder_03': 1}, 10, scale=(0.9, 1.8), gap=3)
L.scatter(['stones_01'], 14, scale=(0.7, 1.3), gap=1.5)
L.scatter(['bush_02'], 12, scale=(0.7, 1.1), gap=2.5)
L.scatter(['shrub_01'], 40, scale=(0.55, 0.9), gap=1.6)
L.scatter(['fern_01'], 24, scale=(0.5, 0.9), gap=1.2)
L.scatter(['mushrooms_01'], 8, (-22, -4, -2, 20), scale=(0.8, 1.2), gap=1.0)
L.scatter(['flowers_foxglove_01'], 10, scale=(0.8, 1.1), gap=1.5)
L.scatter(['grass_tuft_02'], 30, scale=(0.5, 0.9), gap=1.0)
L.save()
