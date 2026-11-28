import math
from gen import *

LEVEL = -1.2
main = [[22, 24], [19, 17], [17, 8], [16, -2], [15, -12], [16, -24]]
west = [[15, -12], [8, -15], [0, -17], [-10, -14], [-18, -10], [-24, -8]]
L = Layout('reed_lough', 'countryside',
           [surf('shore_path', 1.8, main), surf('north_path', 1.8, west), surf('jetty_path', 1.6, [[16.6, 3], [11.4, 3]])],
           [conn('South', [22, 24]), conn('North', [16, -24]), conn('West', [-24, -8])],
           main, [west],
           streams=[S.Stream(name='scree_beck', width=1.6, points=[[18, 24], [15, 19], [11, 15], [6, 11]]),
                    S.Stream(name='alder_brook', width=1.2, points=[[2, -24], [1, -18], [0, -12]])],
           buildings=[S.Building(name='FishermansHut', at=[21, -1], turn=-90, size=[5, 3, 4.5], style='stone',
                                 wall='#a39a8a', roof='#4f5258', trim='#4a3a2a', chimney=True)],
           lake=LEVEL, seed=43)
L.ground()

# the jetty off the east shore, a boat moored alongside, another pulled up by the hut
L.put('jetty_01', 8.6, 3, 0, 1, LEVEL + 0.2 - 1.21 - L.h(8.6, 3))
L.put('boat_row', 7.4, 5.5, 95, 1, LEVEL - 0.3 - L.h(7.4, 5.5))
L.put('boat_row', 19.6, -8.5, 160, 1, 0)
# the walled footbridge where the north path crosses the brook from the alder wood
best = None
for i in range(1, 400):
    t = i / 400
    p = (8 + (0 - 8) * t, -15 + (-17 + 15) * t)
    d = seg_dist(p, [[2, -24], [1, -18], [0, -12]])
    if best is None or d < best[0]:
        best = (d, p)
bx, bz = best[1]
tb = turn_along((8, -15), (0, -17))
a = math.radians(tb)
ends = [L.h(bx + k * 2.6 * math.cos(a), bz - k * 2.6 * math.sin(a)) for k in (-1, 1)]
L.put('bridge_stone_walled', bx, bz, tb, 1.3, min(ends) - L.h(bx, bz) - 0.85)
print('bridge at', round(bx, 2), round(bz, 2), 'turn', round(tb, 1), 'ends', [round(e, 2) for e in ends], 'bed', round(L.h(bx, bz), 2))
# by the hut: nets and gear
L.put('log_pile_01', 22.4, 3.6, 0)
L.put('barrel_01', 18.3, 3.2, 20)
L.put('crate_01', 18.4, 4.2, 70)
L.put('crate_01', 18.42, 4.18, 40, 1, 0.34)
L.put('cart_hand', 22, -6.5, -100)
L.put('bench_park', -6, -12.6, 0)
# dead trees standing in the shallows
for x, z in ((-4, 4), (3, 14), (-6, -6)):
    if L.h(x, z) < LEVEL:
        L.put('tree_dead_01', x, z, L.rng.uniform(-180, 180), L.rng.uniform(0.7, 0.95))
# birches and alders round the rim, a few firs, bushes; heather on the drier west
L.scatter(['tree_birch_01', 'tree_birch_02', 'tree_oak_01'], 22, scale=(0.75, 1.1), gap=3.5)
L.scatter(['tree_fir_01', 'tree_fir_02'], 4, (-23, 8, -8, 23), scale=(0.7, 0.9), gap=5)
L.scatter({'boulder_01': 1, 'boulder_02': 3, 'boulder_03': 1}, 8, scale=(0.9, 1.6), gap=3)
L.scatter(['stones_01'], 10, scale=(0.7, 1.2), gap=1.5)
L.scatter(['bush_01', 'bush_02'], 16, scale=(0.7, 1.1), gap=2.5)
L.scatter(['shrub_01'], 18, (-23, -23, -6, 23), scale=(0.55, 0.9), gap=1.6)
L.scatter(['fern_01'], 14, scale=(0.5, 0.9), gap=1.2)
L.scatter(['grass_tuft_01', 'grass_tuft_02'], 30, scale=(0.5, 0.9), gap=1.0)
L.save()
