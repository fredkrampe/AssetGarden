"""Blender headless QA: measure a cleaned GLB and render a turntable under one fixed HDRI.

Usage: blender -b --factory-startup --python-exit-code 1 -P turntable.py -- <job.json>
Job: {"id", "glb", "out_dir", "views", "size", "hdri"}
Writes <out_dir>/turn_<i>.png and <out_dir>/measure.json (raw measurements; pass/fail is decided by
the qa stage, which knows the budgets).

Lighting comes only from the HDRI so every asset is judged under identical light; the camera sees a
flat grey backdrop instead of the HDRI image.
"""
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

job = json.loads(Path(sys.argv[sys.argv.index("--") + 1]).read_text("utf-8"))
out_dir = Path(job["out_dir"])
out_dir.mkdir(parents=True, exist_ok=True)
views, size = int(job.get("views", 4)), int(job.get("size", 512))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=job["glb"])

meshes, collision_faces = [], 0
for o in bpy.context.scene.objects:
    if o.type != "MESH":
        continue
    if "colonly" in o.name:  # Godot collision hull: measured, never rendered
        o.hide_render = True
        collision_faces += len(o.data.polygons)
    else:
        meshes.append(o)
if not meshes:
    raise RuntimeError(f"no renderable mesh in {job['glb']}")

# ---------------------------------------------------------------- measurements
tris = verts = boundary = multi = 0
area = uv_area = 0.0
lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
textures = {}
for o in meshes:
    # Foliage cards ("_foliage", from assemble_asset.py) are open quads sharing one atlas by design:
    # they count for triangles and size, but not for texel density or watertightness.
    foliage = "_foliage" in o.name
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.transform(o.matrix_world)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    uv = bm.loops.layers.uv.active
    verts += len(bm.verts)
    tris += len(bm.faces)
    for v in bm.verts:
        lo = Vector(map(min, lo, v.co))
        hi = Vector(map(max, hi, v.co))
    for e in bm.edges:
        if foliage:
            break
        n = len(e.link_faces)
        boundary += n == 1
        multi += n > 2
    for f in bm.faces:
        if foliage:
            break
        area += f.calc_area()
        if uv:
            a, b, c = (l[uv].uv for l in f.loops)
            uv_area += abs((b - a).cross(c - a)) / 2
    bm.free()
    for slot in o.material_slots:
        if slot.material and slot.material.use_nodes:
            for n in slot.material.node_tree.nodes:
                if n.type == "TEX_IMAGE" and n.image:
                    textures[n.image.name] = list(n.image.size)

dims = hi - lo
tex_px = max((s[0] for s in textures.values()), default=0)
measure = {
    "tris": tris, "verts": verts,
    "dims_m": {"x": round(dims.x, 3), "y": round(dims.y, 3), "z_up": round(dims.z, 3)},
    "base_z_m": round(lo.z, 4),
    "pivot_offset_xy_m": round(math.hypot((lo.x + hi.x) / 2, (lo.y + hi.y) / 2), 4),
    "boundary_edges": int(boundary), "multi_face_edges": int(multi),
    "surface_area_m2": round(area, 3),
    "uv_coverage": round(uv_area, 3),  # fraction of the 0-1 UV square actually used
    "texel_density_px_per_m": round(tex_px * math.sqrt(uv_area / area)) if area > 0 and tex_px else 0,
    "textures": textures, "collision_faces": collision_faces,
    "glb_mb": round(Path(job["glb"]).stat().st_size / 1e6, 2),
}
(out_dir / "measure.json").write_text(json.dumps(measure, indent=2), "utf-8")
print("MEASURE " + json.dumps(measure), flush=True)

# ---------------------------------------------------------------- fixed HDRI lighting
sc = bpy.context.scene
world = bpy.data.worlds.new("qa")
world.use_nodes = True
nt = world.node_tree
nt.nodes.clear()
out = nt.nodes.new("ShaderNodeOutputWorld")
light = nt.nodes.new("ShaderNodeBackground")
backdrop = nt.nodes.new("ShaderNodeBackground")
backdrop.inputs["Color"].default_value = (0.42, 0.42, 0.42, 1)
mix = nt.nodes.new("ShaderNodeMixShader")
path = nt.nodes.new("ShaderNodeLightPath")
hdri = job.get("hdri")
if hdri and Path(hdri).exists():
    env = nt.nodes.new("ShaderNodeTexEnvironment")
    env.image = bpy.data.images.load(hdri)
    nt.links.new(env.outputs["Color"], light.inputs["Color"])
else:
    print("[qa] HDRI not found; using flat white light", flush=True)
    light.inputs["Color"].default_value = (1, 1, 1, 1)
nt.links.new(path.outputs["Is Camera Ray"], mix.inputs["Fac"])
nt.links.new(light.outputs[0], mix.inputs[1])
nt.links.new(backdrop.outputs[0], mix.inputs[2])
nt.links.new(mix.outputs[0], out.inputs["Surface"])
sc.world = world

sc.render.engine = "BLENDER_EEVEE_NEXT" if bpy.app.version >= (4, 2) else "BLENDER_EEVEE"
sc.eevee.taa_render_samples = 32
sc.render.resolution_x = sc.render.resolution_y = size
sc.render.film_transparent = False
sc.view_settings.view_transform = "Standard"  # no filmic curve: colours stay close to the albedo

cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
sc.collection.objects.link(cam)
sc.camera = cam
center = (lo + hi) / 2
dist = (max(dims) * 1.1 / 2) / math.tan(cam.data.angle / 2) * 1.15
cam.data.clip_start, cam.data.clip_end = dist / 100, dist * 10
for i in range(views):
    a = math.radians(35 + i * (360 / views))
    cam.location = center + Vector((math.sin(a) * dist, -math.cos(a) * dist, dist * 0.35))
    cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = str(out_dir / f"turn_{i}.png")
    bpy.ops.render.render(write_still=True)
print("DONE", flush=True)
