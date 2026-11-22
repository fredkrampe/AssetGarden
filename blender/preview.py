"""Blender headless: import a GLB, print stats, render N views to <out_prefix>_<i>.png.

Usage: blender -b -P preview.py -- <in.glb> <out_prefix> [views=3] [size=768]
"""
import math
import sys

import bpy
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
glb, prefix = argv[0], argv[1]
views = int(argv[2]) if len(argv) > 2 else 3
size = int(argv[3]) if len(argv) > 3 else 768

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
meshes = []
for o in bpy.context.scene.objects:
    if o.type != "MESH":
        continue
    if "colonly" in o.name:  # collision hulls (Godot import suffix) would hide the model
        o.hide_render = True
        print(f"STATS collision={o.name} faces={len(o.data.polygons)}")
    else:
        meshes.append(o)

tris = 0
lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
for o in meshes:
    me = o.data
    me.calc_loop_triangles()
    tris += len(me.loop_triangles)
    for c in o.bound_box:
        w = o.matrix_world @ Vector(c)
        lo = Vector(map(min, lo, w))
        hi = Vector(map(max, hi, w))
dims = hi - lo
print(f"STATS meshes={len(meshes)} tris={tris} dims_xyz=({dims.x:.3f},{dims.y:.3f},{dims.z:.3f})")
for o in meshes:
    for slot in o.material_slots:
        m = slot.material
        imgs = [n.image.name + f" {n.image.size[0]}x{n.image.size[1]}" for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image]
        print(f"STATS material={m.name} textures={imgs}")

center = (lo + hi) / 2
radius = max(dims) * 1.1

# neutral studio lighting
world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.6, 0.6, 0.6, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
bpy.context.scene.world = world
for loc, e in (((3, -3, 5), 3.0), ((-4, 2, 3), 1.5)):
    light = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    light.data.energy = e
    light.rotation_euler = (math.radians(50), 0, math.radians(35 if e > 2 else -120))
    bpy.context.scene.collection.objects.link(light)

cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
bpy.context.scene.collection.objects.link(cam)
bpy.context.scene.camera = cam
sc = bpy.context.scene
sc.render.engine = "BLENDER_EEVEE_NEXT" if hasattr(bpy.types, "SceneEEVEE") and bpy.app.version >= (4, 2) else "BLENDER_EEVEE"
sc.render.resolution_x = sc.render.resolution_y = size
sc.render.film_transparent = False

dist = (radius / 2) / math.tan(cam.data.angle / 2) * 1.15  # fit the bounding sphere in frame
for i in range(views):
    a = math.radians(35 + i * (360 / views))
    cam.location = center + Vector((math.sin(a) * dist, -math.cos(a) * dist, dist * 0.35))
    direction = center - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = f"{prefix}_{i}.png"
    bpy.ops.render.render(write_still=True)
print("DONE")
