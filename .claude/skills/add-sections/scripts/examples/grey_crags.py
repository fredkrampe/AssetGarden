import math
from gen import *

main = [[-24, 10], [-10, 6], [0, 0], [12, 2], [24, 2]]
south = [[0, 0], [-2, 12], [-2, 24]]
north = [[0, 0], [4, -12], [4, -24]]
L = Layout('grey_crags', 'woods',
           [surf('crag_path', 1.6, main), surf('south_path', 1.4, south), surf('north_path', 1.4, north)],
           [conn('West', [-24, 10]), conn('East', [24, 2]), conn('South', [-2, 24]), conn('North', [4, -24])],
           main, [south, north], seed=145)
L.ground()

# the scarp: crags all round, the paths threading the gaps between them
for cx, cz, r, n, sc in ((-14, -10, 6.0, 14, (2.6, 4.6)), (14, -12, 5.5, 13, (2.6, 4.4)),
                         (-14, 18, 4.5, 9, (2.2, 3.8)), (14, 16, 5.0, 11, (2.4, 4.2)),
                         (-4, -18, 3.0, 6, (2.0, 3.2)), (8, 10, 3.0, 6, (1.8, 3.0)), (-20, 0, 3.0, 5, (1.8, 3.0))):
    crag(L, cx, cz, r, n, scale=sc)
for cx, cz in ((-14, -10), (14, -12), (14, 16)):
    skirt(L, cx, cz, 6, 11, 8)
L.put('lantern_mote', 2.4, -3.2, 0, 1, 1.4)
# firs clinging in the clefts, snags, bushes; moss on the rock
L.scatter({'tree_fir_01': 3, 'tree_fir_02': 2, 'tree_dead_01': 1}, 30, scale=(1.1, 1.5), gap=3.8)
L.scatter(['bush_01', 'bush_02'], 16, scale=(0.7, 1.1), gap=2.0)
L.scatter(['fern_01'], 36, scale=(0.8, 1.3), gap=0.9)
L.scatter(['moss_01', 'grass_tuft_02', 'stones_01'], 26, scale=(0.8, 1.3), gap=1.0)
L.save()
