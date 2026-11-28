from gen import *

drive = [[12, -24], [12, -13], [8, -5]]
terrace = [[-12, -5], [8, -5]]
axis = [[-4, -5], [-4, 2], [-1, 4], [-1, 8], [-4, 10], [-4, 18], [2, 24]]
cross = [[-1, 6], [8, 6], [16, 4], [24, 2]]
loop = [[-4, -5], [-14, -3], [-16, 6], [-14, 16], [-4, 18]]
L = Layout('manor_garden', 'countryside',
           [surf('drive', 4, drive, ruts=True), surf('terrace', 4, terrace, kind='cobbles'),
            surf('garden_walk', 2, axis), surf('cross_walk', 2, cross), surf('west_walk', 1.8, loop)],
           [conn('North', [12, -24], 4, 'road'), conn('South', [2, 24]), conn('East', [24, 2])],
           drive + axis, [cross, loop],
           buildings=[S.Building(name='Manor', at=[-4, -12], turn=0, size=[15, 7, 9], style='stone',
                                 wall='#b9ae99', roof='#4b5059', trim='#3d3a35', roof_height=4.5, chimney=True)],
           boundaries=[S.Boundary(name='garden_hedge', kind='hedge', points=[[-20, 20], [-20, -5]]),
                       S.Boundary(name='kitchen_wall', kind='wall',
                                  points=[[16.5, -12], [16.5, -21], [23, -21], [23, -8], [16.5, -8]],
                                  gates=[9 + 6.5 + 13 + 3.25])],
           seed=25)
L.ground()

# the fountain on the axis, benches facing it, a statue on the west lawn
L.put('fountain', -4, 6, 0)
L.put('bench_park_ornate', -7.4, 2.8, face((-7.4, 2.8), (-4, 6)))
L.put('bench_park_ornate', -7.4, 9.2, face((-7.4, 9.2), (-4, 6)))
L.put('statue_robed_plinth', -11, 6, 90)
L.put('sundial', -10, 12.5, 15)
L.put('birdbath', -11, 0.5, 0)
# lions either side of the door, planters and urns along the terrace, lanterns at its ends
L.put('statue_lion', -6.3, -6.7, 0)
L.put('statue_lion', -1.7, -6.7, 0)
for x in (-10.5, -7.5, -0.5, 2.5, 5.5):
    L.put('planter_flower', x, -2.5, 90)
L.put('urn_clay', -13.2, -6.6, 0)
L.put('urn_clay', 5.2, -7.2, 0)
L.put('lamp_lantern', -13.6, -4.0, 90)
L.put('lamp_lantern', 9.8, -7.8, -90)
# clipped yews (big shrubs) in pairs down the axis below the fountain, a great oak on the east lawn
for z in (12, 15.5):
    for x in (-6.2, -1.8):
        L.put('shrub_01', x, z, L.rng.uniform(-180, 180), 1.15)
L.put('tree_oak_ancient', 9, 13, -60)
L.put('bench_park_ornate', 5.2, 12.5, face((5.2, 12.5), (-4, 6)))
# iron railings along the foot of the garden, either side of the gateway where the walk leaves
x = -19.0
while x <= 21:
    if L.clear(x, 20.5, 1.0, walk_m=0.7, others=False):
        L.put('fence_iron_01', x, 20.5, 0)
    x += 2.0
# the kitchen garden in its wall east of the drive
L.put('pumpkin_pile_01', 19, -18, 20)
L.put('pumpkin_pile_01', 21, -15.5, -70)
L.put('wheelbarrow', 18.6, -12, 60)
L.put('gnome', 20.6, -11.2, 200)
L.put('beehive_skep', 21.6, -19.4, 0)
L.put('beehive_skep', 20.2, -19.5, 25)
L.put('planter_flower', 18.4, -15, 0)
L.put('trough_water', 18.3, -9.8, 90)
# park trees on the slope round the garden
L.scatter(['tree_oak_01', 'tree_oak_02', 'tree_birch_01'], 14,
          lambda x, z: x < -21 or (z < -18 and x < 9) or (x > 16 and z > -6), scale=(0.8, 1.1), gap=5)
L.scatter(['tree_fir_01', 'tree_fir_02'], 4, lambda x, z: z < -18 and x < 9, scale=(0.8, 1.0), gap=5)
L.scatter(['bush_01', 'bush_02'], 10, lambda x, z: x < -21 or z < -18 or z > 21, scale=(0.7, 1.0), gap=2.5)
L.scatter(['shrub_01'], 10, lambda x, z: -19 < x < 15 and -3 < z < 19, scale=(0.6, 0.85), gap=3)
L.scatter(['flowers_meadow_01', 'flowers_daisy_01'], 10, lambda x, z: z > 21 or x < -21, scale=(0.8, 1.1), gap=1.5)
L.save()
