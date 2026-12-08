"""Blender headless cleanup: raw image-to-3D GLB -> game-ready GLB.

Usage: blender -b --factory-startup --python-exit-code 1 -P clean_asset.py -- <job.json>
Job: {"id", "in_glb", "out_glb", "out_dir", "size_m", "tri_budget", "texture", "emissive"}

Steps: import -> duplicate as low-poly -> decimate to the triangle budget -> new UVs (Smart UV Project, then packed tight, UV_GAP_PX) ->
bake high->low (albedo, normal, roughness, metallic; packed as glTF ORM) -> scale so the longest
extent is size_m metres -> pivot at base centre -> convex collision hull -> export GLB.

The collision hull is exported as "<id>_col-convcolonly": Godot turns that suffix into a convex
collision shape on import and drops the mesh.
Emissive accents: job["emissive"] is a list of colour-match rules ({"match", "tolerance", "emit",
"strength"}); matching parts of the baked albedo become an emissive texture.
Decal: job["decal"] ({"mask","color","sides","scale","offset"}) paints pre-rendered text onto the
largest flat vertical face (and optionally the opposite one) of the baked albedo.
Surface: matte (metallic 0, roughness at least surface.MIN_ROUGHNESS) unless job["metal"]; see blender/surface.py.
Colour match (opt-in, job["color_match"] = {"strength", "target"}): move the baked albedo's colour towards
the concept image's Lab statistics (blender/color_match.py); image-to-3D textures come out pale.
Despeckle (opt-in, job["despeckle"] = {"max_area_pct", "min_gap_pct"}): after decimation, delete connected
pieces that are both tiny and floating (see remove_stray_islands); never the largest piece.
Not done here yet: CoACD multi-hull collision.
"""
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils.kdtree import KDTree

job = json.loads(Path(sys.argv[sys.argv.index("--") + 1]).read_text("utf-8"))
ID, SIZE = job["id"], int(job["texture"])
out_dir = Path(job["out_dir"])
out_dir.mkdir(parents=True, exist_ok=True)

# Baking happens while the model is still at its imported size (longest extent ~1 unit).
CAGE_EXTRUSION = 0.008
MAX_RAY_DISTANCE = 0.02
BAKE_MARGIN_PX = 16
# Smart UV Project cuts a decimated mesh into many tiny islands (the watermill: ~20,000, three triangles each), and
# its own island margin then takes most of the texture (2-25% of it was used). So the islands are packed again with
# a gap of this many texels: about 0.3 of the texture is used, 3-4x the texel density from the same map.
UV_GAP_PX = 3
SHARP_ANGLE = math.radians(60)
COLLISION_FACES = 128
MIN_GLOW_FRACTION = 0.0005  # below 0.05% of the texture, matched colour is treated as noise
FORCED_TOL = 0.05  # bounding-box tolerance for the last-resort pass on assets still over budget
COARSE_VOXEL_MULTS = (2, 4, 8)  # last-resort retries: shell remesh at 2x, 4x, 8x the normal voxel size
REMESH_VOXEL = 0.0025  # fallback shell resolution, in imported units (model is ~1 unit across)


def activate(obj, *also_selected):
    bpy.ops.object.select_all(action="DESELECT")
    for o in (obj, *also_selected):
        o.select_set(True)
    bpy.context.view_layer.objects.active = obj


def tri_count(obj) -> int:
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)


# ---------------------------------------------------------------- import
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=job["in_glb"])
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
if not meshes:
    raise RuntimeError(f"no mesh in {job['in_glb']}")
activate(meshes[0], *meshes[1:])
if len(meshes) > 1:
    bpy.ops.object.join()
high = bpy.context.view_layer.objects.active
high.name = "high"
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
high_tris = tri_count(high)

# ---------------------------------------------------------------- low-poly
activate(high)
bpy.ops.object.duplicate()
low = bpy.context.view_layer.objects.active
low.name = ID
low.data.name = ID
low.data.materials.clear()
while low.data.uv_layers:
    low.data.uv_layers.remove(low.data.uv_layers[0])
try:
    bpy.ops.mesh.customdata_custom_splitnormals_clear()
except RuntimeError:
    pass

bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.remove_doubles(threshold=1e-5)
bpy.ops.object.mode_set(mode="OBJECT")



def extents(obj) -> np.ndarray:
    """Bounding-box size from the vertices themselves (obj.dimensions can be stale in background mode)."""
    co = np.empty(len(obj.data.vertices) * 3, dtype=np.float32)
    obj.data.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    return co.max(axis=0) - co.min(axis=0)


def decimate_guarded(obj, budget: int, tol_frac: float = 0.01) -> None:
    """Collapse-decimate in steps, checking each one. On thin double-walled shells (e.g. lantern
    glass) Blender's decimator can stall well above the target and fling vertices outward; when a
    step distorts the bounding box (by more than tol_frac of the largest dimension) or stops
    reducing, keep the last good mesh instead."""
    ref = extents(obj)
    tol = tol_frac * ref.max()
    step = 0.5
    while tri_count(obj) > budget:
        before = tri_count(obj)
        backup = obj.data.copy()
        mod = obj.modifiers.new("decimate", "DECIMATE")
        mod.ratio = max(step, budget / before)
        bpy.ops.object.modifier_apply(modifier=mod.name)
        obj.data.validate()
        after = tri_count(obj)
        distorted = np.abs(extents(obj) - ref).max() > tol
        if distorted or after > before * 0.98:
            bad = obj.data
            obj.data = backup
            bpy.data.meshes.remove(bad)
            print(f"[clean] decimate step {before:,} -> {after:,} rejected "
                  f"({'distorted' if distorted else 'stalled'}); keeping {before:,}", flush=True)
            if step >= 0.85:
                break
            step = 0.85  # retry from the last good mesh in gentler steps
        else:
            bpy.data.meshes.remove(backup)


BUDGET = job["tri_budget"]
welded = low.data.copy()
pristine = low.data.copy()  # untouched welded mesh, for the coarse-voxel retry below
decimate_guarded(low, BUDGET)
decimate_method = "collapse"
if tri_count(low) > BUDGET * 1.02:
    # Plain decimation stalled. Rebuild the model as one watertight outer shell (drops hidden interior
    # faces and non-manifold seams, which is what the decimator chokes on) and decimate that instead.
    direct, direct_tris = low.data, tri_count(low)
    ref = extents(low)
    low.data = welded
    activate(low)
    low.data.remesh_voxel_size = REMESH_VOXEL
    low.data.remesh_voxel_adaptivity = 0
    bpy.ops.object.voxel_remesh()
    shell_ok = np.abs(extents(low) - ref).max() <= 0.01 * ref.max()  # a lost thin part would shrink the box
    if shell_ok:
        decimate_guarded(low, BUDGET)
    if shell_ok and tri_count(low) < direct_tris:
        decimate_method = "voxel remesh + collapse"
        bpy.data.meshes.remove(direct)
    else:
        rejected = low.data
        low.data = direct
        bpy.data.meshes.remove(rejected)
    print(f"[clean] fallback: {decimate_method}, {direct_tris:,} -> {tri_count(low):,} tris", flush=True)
else:
    bpy.data.meshes.remove(welded)
if tri_count(low) > BUDGET * 1.02:
    # Still over budget: every step was rejected as "distorted" (typical of fine foliage or chipped
    # stone, where collapsing tips legitimately nudges the bounding box by more than 1%). Retry from
    # the best mesh so far with a looser box tolerance. Assets that already meet budget never get here.
    before_forced = tri_count(low)
    decimate_guarded(low, BUDGET, tol_frac=FORCED_TOL)
    if tri_count(low) < before_forced:
        decimate_method += " + forced"
    print(f"[clean] forced pass (box tol {FORCED_TOL:.0%}): {before_forced:,} -> {tri_count(low):,} tris", flush=True)
if tri_count(low) > BUDGET * 1.02:
    # Still over budget and the decimator stalls (very fine surfaces such as woven straw: at the normal
    # voxel size it stops at ~2.5x the budget). A coarser shell remesh smooths those away and decimates
    # fine. Try progressively coarser sizes, keep the best result, drop any that lose a thin part.
    best, best_tris = low.data, tri_count(low)
    ref = extents(low)
    for mult in COARSE_VOXEL_MULTS:
        low.data = pristine.copy()
        activate(low)
        low.data.remesh_voxel_size = REMESH_VOXEL * mult
        low.data.remesh_voxel_adaptivity = 0
        bpy.ops.object.voxel_remesh()
        if np.abs(extents(low) - ref).max() > FORCED_TOL * ref.max():
            print(f"[clean] coarse voxel x{mult}: shape lost a part, skipped", flush=True)
            # Swap the best mesh back in before dropping this one: removing a mesh an object still uses
            # takes the object with it, and the next retry would find `low` gone.
            dead = low.data
            low.data = best
            bpy.data.meshes.remove(dead)
            continue
        decimate_guarded(low, BUDGET, tol_frac=FORCED_TOL)
        print(f"[clean] coarse voxel x{mult}: -> {tri_count(low):,} tris", flush=True)
        if tri_count(low) < best_tris:
            best, best_tris = low.data, tri_count(low)
            decimate_method += f" + coarse voxel x{mult}"
            if best_tris <= BUDGET * 1.02:
                break
    low.data = best
low.data.name = ID

def remove_stray_islands(obj, rule):
    """Delete connected pieces that are BOTH under rule["max_area_pct"] of the surface AND floating:
    no vertex within rule["min_gap_pct"] of the model's size of another piece's vertex. The largest piece
    always stays, and hairline gaps (decimation seams, well under the gap limit) are left alone."""
    if not rule:
        return None
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    comp = [-1] * len(bm.verts)
    members, n = [], 0
    for v0 in bm.verts:
        if comp[v0.index] != -1:
            continue
        comp[v0.index] = n
        stack, vs = [v0], []
        while stack:
            v = stack.pop()
            vs.append(v)
            for e in v.link_edges:
                w = e.other_vert(v)
                if comp[w.index] == -1:
                    comp[w.index] = n
                    stack.append(w)
        members.append(vs)
        n += 1
    area, tris = [0.0] * n, [0] * n
    for f in bm.faces:
        c = comp[f.verts[0].index]
        area[c] += f.calc_area()
        tris[c] += len(f.verts) - 2
    total = sum(area) or 1.0
    largest = max(range(n), key=area.__getitem__)
    co = np.array([v.co[:] for v in bm.verts], dtype=np.float32)
    ext = float((co.max(axis=0) - co.min(axis=0)).max())
    radius = rule["min_gap_pct"] / 100 * ext
    kd = KDTree(len(bm.verts))
    for v in bm.verts:
        kd.insert(v.co, v.index)
    kd.balance()
    doomed = []
    for c in range(n):
        if c == largest or area[c] / total >= rule["max_area_pct"] / 100:
            continue
        attached = any(comp[i] != c for v in members[c] for _, i, _ in kd.find_range(v.co, radius))
        if not attached:
            doomed.append(c)
    info = {"islands": len(doomed), "tris": sum(tris[c] for c in doomed),
            "area_pct": round(100 * sum(area[c] for c in doomed) / total, 2), "pieces_before": n}
    if doomed:
        dead = set(doomed)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if comp[v.index] in dead], context="VERTS")
        bm.to_mesh(obj.data)
        obj.data.update()
    bm.free()
    print(f"[clean] despeckle: removed {info['islands']} of {n} pieces ({info['tris']:,} tris, "
          f"{info['area_pct']}% of surface)", flush=True)
    return info


despeckle_info = remove_stray_islands(low, job.get("despeckle"))
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.delete_loose()
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.quads_convert_to_tris()
bpy.ops.mesh.normals_make_consistent(inside=False)
bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.0, area_weight=0.0)
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.pack_islands(udim_source="CLOSEST_UDIM", rotate=True, margin_method="FRACTION", margin=UV_GAP_PX / SIZE,
                        shape_method="CONCAVE")
bpy.ops.object.mode_set(mode="OBJECT")
try:
    bpy.ops.object.shade_smooth_by_angle(angle=SHARP_ANGLE)
except (AttributeError, RuntimeError):
    bpy.ops.object.shade_smooth()

# ---------------------------------------------------------------- bake setup
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples = 4
sc.cycles.use_denoising = False
try:
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "OPTIX"
    prefs.refresh_devices()
    gpus = [d for d in prefs.devices if d.type == "OPTIX"]
    for d in prefs.devices:
        d.use = d in gpus
    sc.cycles.device = "GPU" if gpus else "CPU"
except Exception as e:  # no GPU / no OptiX: CPU baking still works, just slower
    print(f"[clean] GPU unavailable ({e}); baking on CPU")
    sc.cycles.device = "CPU"
print(f"[clean] bake device: {sc.cycles.device}", flush=True)

bake = sc.render.bake
bake.use_selected_to_active = True
bake.cage_extrusion = CAGE_EXTRUSION
bake.max_ray_distance = MAX_RAY_DISTANCE
bake.margin = BAKE_MARGIN_PX
bake.use_clear = True

mat = bpy.data.materials.new(ID)
mat.use_nodes = True
nt = mat.node_tree
bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
low.data.materials.append(mat)


def new_image(name: str, srgb: bool):
    img = bpy.data.images.new(f"{ID}_{name}", SIZE, SIZE, alpha=False)
    img.colorspace_settings.name = "sRGB" if srgb else "Non-Color"
    node = nt.nodes.new("ShaderNodeTexImage")
    node.image = img
    return img, node


def save(img, name: str):
    img.filepath_raw = str(out_dir / f"{ID}_{name}.png")
    img.file_format = "PNG"
    img.save()


def bake_to(node, bake_type: str):
    for n in nt.nodes:
        n.select = False
    node.select = True
    nt.nodes.active = node
    activate(low, high)
    bpy.ops.object.bake(type=bake_type)


def high_materials():
    return [s.material for s in high.material_slots if s.material and s.material.use_nodes]


def route_to_emission(socket_name: str) -> None:
    """Feed one Principled input of the high-poly materials straight to the surface, so an EMIT
    bake captures that channel exactly (no lighting, and metallic surfaces keep their colour)."""
    for m in high_materials():
        t = m.node_tree
        p = next((n for n in t.nodes if n.type == "BSDF_PRINCIPLED"), None)
        out = next((n for n in t.nodes if n.type == "OUTPUT_MATERIAL" and n.is_active_output), None)
        if p is None or out is None:
            continue
        em = t.nodes.get("_bake_emit") or t.nodes.new("ShaderNodeEmission")
        em.name = "_bake_emit"
        for link in list(em.inputs["Color"].links):
            t.links.remove(link)
        inp = p.inputs[socket_name]
        if inp.is_linked:
            t.links.new(inp.links[0].from_socket, em.inputs["Color"])
        else:
            v = inp.default_value
            em.inputs["Color"].default_value = (v[0], v[1], v[2], 1) if hasattr(v, "__len__") else (v, v, v, 1)
        t.links.new(em.outputs[0], out.inputs["Surface"])


def restore_surface() -> None:
    for m in high_materials():
        t = m.node_tree
        p = next((n for n in t.nodes if n.type == "BSDF_PRINCIPLED"), None)
        out = next((n for n in t.nodes if n.type == "OUTPUT_MATERIAL" and n.is_active_output), None)
        if p is not None and out is not None:
            t.links.new(p.outputs[0], out.inputs["Surface"])


# ---------------------------------------------------------------- bakes
albedo, albedo_node = new_image("albedo", True)
normal, normal_node = new_image("normal", False)
rough, rough_node = new_image("roughness", False)
metal, metal_node = new_image("metallic", False)

for img_node, socket in ((albedo_node, "Base Color"), (rough_node, "Roughness"), (metal_node, "Metallic")):
    route_to_emission(socket)
    bake_to(img_node, "EMIT")
    print(f"[clean] baked {socket}", flush=True)
restore_surface()
bake_to(normal_node, "NORMAL")
print("[clean] baked Normal", flush=True)


def pixels(img) -> np.ndarray:
    buf = np.empty(SIZE * SIZE * 4, dtype=np.float32)
    img.pixels.foreach_get(buf)
    return buf.reshape(-1, 4)


# glTF ORM packing: R = occlusion (none baked, so 1), G = roughness, B = metallic
orm_px = np.ones((SIZE * SIZE, 4), dtype=np.float32)
sys.path.insert(0, str(Path(__file__).resolve().parent))
import surface  # blender/surface.py: matte unless the asset is metal (image-to-3D's metallic maps are unreliable)
orm_px[:, 1], orm_px[:, 2] = surface.surface(pixels(rough)[:, 0], pixels(metal)[:, 0], bool(job.get("metal")))
orm, orm_node = new_image("orm", False)
color_match_info = None
if job.get("color_match"):
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import color_match as cm  # blender/color_match.py, unit-tested outside Blender
    before = pixels(albedo)
    used = cm.used_texels(before)
    after = cm.match(before, job["color_match"]["target"], job["color_match"]["strength"], used)
    albedo.pixels.foreach_set(after.ravel())
    albedo.update()
    s0, s1 = cm.lab_stats(before[used]), cm.lab_stats(after[used])
    chroma = lambda st: float(np.hypot(st["mean"][1], st["mean"][2]))
    color_match_info = {"L": [round(s0["mean"][0], 1), round(s1["mean"][0], 1)],
                        "chroma": [round(chroma(s0), 1), round(chroma(s1), 1)]}
    print(f"[clean] colour match: lightness {color_match_info['L'][0]} -> {color_match_info['L'][1]}, "
          f"chroma {color_match_info['chroma'][0]} -> {color_match_info['chroma'][1]}", flush=True)
orm.pixels.foreach_set(orm_px.ravel())
orm.update()
for extra_node, extra_img in ((rough_node, rough), (metal_node, metal)):
    nt.nodes.remove(extra_node)
    bpy.data.images.remove(extra_img)
for img, name in ((albedo, "albedo"), (normal, "normal"), (orm, "orm")):
    save(img, name)



# ---------------------------------------------------------------- emissive accents
def hex_rgb(code: str) -> np.ndarray:
    return np.array([int(code[i:i + 2], 16) / 255 for i in (1, 3, 5)], dtype=np.float32)


def to_hsv(rgb: np.ndarray):
    mx, mn = rgb.max(axis=1), rgb.min(axis=1)
    d = mx - mn
    safe = np.where(d > 1e-6, d, 1)
    r, g, b = rgb[:, 0], rgb[:, 1], rgb[:, 2]
    h = np.where(mx == r, (g - b) / safe, np.where(mx == g, 2 + (b - r) / safe, 4 + (r - g) / safe))
    h = np.where(d > 1e-6, (h / 6) % 1, 0)
    s = np.where(mx > 1e-6, d / np.where(mx > 1e-6, mx, 1), 0)
    return h, s, mx


def ramp(x, lo, hi):
    """0 below lo, 1 above hi, smooth in between."""
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def build_emissive(albedo_px: np.ndarray, rules: list) -> tuple:
    """Emissive texture from colour-matching the baked albedo. Returns (rgba pixels or None,
    material strength, fraction of used texels that glow)."""
    rgb = albedo_px[:, :3]
    h, s, v = to_hsv(rgb)
    used = rgb.sum(axis=1) > 0.02
    top = max((r["strength"] for r in rules), default=1.0)
    out = np.zeros_like(rgb)
    glow = np.zeros(len(rgb), dtype=np.float32)
    for rule in rules:
        target = hex_rgb(rule["match"])
        th, ts, tv = (float(x[0]) for x in to_hsv(target[None, :]))
        tol = rule["tolerance"]
        if ts >= 0.2:  # a saturated colour: match on hue
            dh = np.abs(h - th)
            dh = np.minimum(dh, 1 - dh)
            mask = (1 - ramp(dh, tol * 0.6, tol)) * ramp(s, 0.25, 0.40) * ramp(v, 0.25, 0.40)
        else:          # a grey/white: match on brightness
            mask = (1 - ramp(np.abs(v - tv), tol * 0.6, tol)) * (1 - ramp(s, 0.20, 0.30))
        mask = (mask * used).reshape(SIZE, SIZE)
        for _ in range(2):  # soften speckle: 3x3 box blur, twice
            mask = sum(np.roll(np.roll(mask, dy, 0), dx, 1) for dy in (-1, 0, 1) for dx in (-1, 0, 1)) / 9
        mask = mask.ravel().astype(np.float32)
        if rule.get("emit"):
            colour = np.broadcast_to(hex_rgb(rule["emit"]), rgb.shape)
        else:              # the surface's own colour at full brightness
            colour = rgb / np.maximum(rgb.max(axis=1, keepdims=True), 1e-4)
        out = np.maximum(out, colour * (mask * rule["strength"] / top)[:, None])
        glow = np.maximum(glow, mask)
    lit = int((glow > 0.5).sum())
    if lit < MIN_GLOW_FRACTION * max(int(used.sum()), 1):  # stray specks (e.g. printed posters), not an accent
        return None, 0.0, 0.0
    rgba = np.ones((len(rgb), 4), dtype=np.float32)
    rgba[:, :3] = out
    return rgba, top, lit / max(int(used.sum()), 1)


# ---------------------------------------------------------------- text decal
DECAL_MAX_NZ = 0.35        # a "vertical" face: |normal.z| below this
DECAL_ANGLE_COS = math.cos(math.radians(20))
DECAL_PLANE_BIN = 0.01     # plane-offset histogram bin, in imported units (model is ~1 unit across)


def _tri_data(obj):
    obj.data.calc_loop_triangles()
    tris = obj.data.loop_triangles
    n = len(tris)
    nrm = np.empty(n * 3, dtype=np.float32)
    tris.foreach_get("normal", nrm)
    area = np.empty(n, dtype=np.float32)
    tris.foreach_get("area", area)
    verts = np.empty(n * 3, dtype=np.int32)
    tris.foreach_get("vertices", verts)
    loops = np.empty(n * 3, dtype=np.int32)
    tris.foreach_get("loops", loops)
    return nrm.reshape(-1, 3), area, verts.reshape(-1, 3), loops.reshape(-1, 3)


def _plane_tris(nrm, area, cen, direction):
    """Triangles facing `direction` (horizontal unit vector) that lie on its heaviest plane."""
    cand = np.where((nrm @ direction > DECAL_ANGLE_COS) & (np.abs(nrm[:, 2]) < DECAL_MAX_NZ))[0]
    if len(cand) == 0:
        return cand
    bins = np.floor((cen[cand] @ direction) / DECAL_PLANE_BIN).astype(np.int64)
    uniq, inv = np.unique(bins, return_inverse=True)
    w = np.bincount(inv, weights=area[cand])
    # score a bin together with its adjacent bins, so a slightly noisy face is not split in two
    score = w.copy()
    for i, b in enumerate(uniq):
        for j in (i - 1, i + 1):
            if 0 <= j < len(uniq) and abs(uniq[j] - b) == 1:
                score[i] += w[j]
    best = uniq[int(np.argmax(score))]
    return cand[np.abs(bins - best) <= 1]


def _largest_patch(sel, area, tvert):
    """Of the triangles `sel`, keep the connected patch (shared vertices) with the most area, so
    flat bits of a post or bracket that happen to sit in the same plane don't stretch the face."""
    parent = {}

    def find(x):
        while parent.setdefault(x, x) != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x

    for t in sel:
        a, b, c = (int(v) for v in tvert[t])
        parent[find(b)] = find(a)
        parent[find(c)] = find(a)
    roots = np.array([find(int(tvert[t][0])) for t in sel])
    uniq, inv = np.unique(roots, return_inverse=True)
    return sel[inv == int(np.argmax(np.bincount(inv, weights=area[sel])))]


def apply_decal(obj, albedo_img, decal) -> dict:
    nrm, area, tvert, tloop = _tri_data(obj)
    co = np.empty(len(obj.data.vertices) * 3, dtype=np.float32)
    obj.data.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    cen = co[tvert].mean(axis=1)
    uv = np.empty(len(obj.data.loops) * 2, dtype=np.float32)
    obj.data.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)

    # dominant horizontal facing direction = area-weighted peak of the azimuth histogram
    vert = np.abs(nrm[:, 2]) < DECAL_MAX_NZ
    az = np.arctan2(nrm[vert, 1], nrm[vert, 0])
    hist = np.bincount(((az + math.pi) / (2 * math.pi) * 72).astype(int) % 72, weights=area[vert], minlength=72)
    hist = hist + np.roll(hist, 1) + np.roll(hist, -1)
    peak = (int(np.argmax(hist)) + 0.5) / 72 * 2 * math.pi - math.pi
    front_dir = np.array([math.cos(peak), math.sin(peak), 0], dtype=np.float32)

    m = bpy.data.images.load(decal["mask"])
    m.colorspace_settings.name = "Non-Color"
    mw, mh = m.size
    mask = np.empty(mw * mh * 4, dtype=np.float32)
    m.pixels.foreach_get(mask)
    mask = mask.reshape(mh, mw, 4)[:, :, 0]  # row 0 = bottom, i.e. "v up" like the texture
    bpy.data.images.remove(m)

    px = np.empty(SIZE * SIZE * 4, dtype=np.float32)
    albedo_img.pixels.foreach_get(px)
    px = px.reshape(SIZE, SIZE, 4)
    colour = hex_rgb(decal["color"])
    up = np.array([0, 0, 1], dtype=np.float32)
    painted, info = 0, []
    for side in range(int(decal["sides"])):
        sel = _plane_tris(nrm, area, cen, front_dir if side == 0 else -front_dir)
        if len(sel) == 0:
            if side == 0:
                raise RuntimeError("decal: no flat vertical face found to put the text on")
            print("[clean] decal: no opposite face found, one side only", flush=True)
            break
        sel = _largest_patch(sel, area, tvert)
        n = (nrm[sel] * area[sel, None]).sum(axis=0)
        n[2] = 0
        n /= np.linalg.norm(n)
        if side == 0:
            front_dir = n
        u = np.cross(up, n)  # viewer's right when looking at the face from outside
        vi = np.unique(tvert[sel])
        av, bv = co[vi] @ u, co[vi] @ up
        a0, a1, b0, b1 = av.min(), av.max(), bv.min(), bv.max()
        W, H = a1 - a0, b1 - b0
        k = min(W * decal["scale"] / mw, H * decal["scale"] / mh)
        tw, th = mw * k, mh * k
        cx = (a0 + a1) / 2 + decal["offset"][0] * W
        cy = (b0 + b1) / 2 + decal["offset"][1] * H
        for t in sel:
            tuv = uv[tloop[t]] * SIZE  # (3, 2) in texels
            lo = np.maximum(np.floor(tuv.min(axis=0)).astype(int), 0)
            hi = np.minimum(np.ceil(tuv.max(axis=0)).astype(int), SIZE - 1)
            gx, gy = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
            (x0, y0), (x1, y1), (x2, y2) = tuv
            den = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
            if abs(den) < 1e-9:
                continue
            pxc, pyc = gx + 0.5, gy + 0.5
            l0 = ((y1 - y2) * (pxc - x2) + (x2 - x1) * (pyc - y2)) / den
            l1 = ((y2 - y0) * (pxc - x2) + (x0 - x2) * (pyc - y2)) / den
            l2 = 1 - l0 - l1
            inside = (l0 >= -0.02) & (l1 >= -0.02) & (l2 >= -0.02)
            if not inside.any():
                continue
            P = co[tvert[t]]  # (3, 3)
            pa, pb = P @ u, P @ up
            a = l0 * pa[0] + l1 * pa[1] + l2 * pa[2]
            b = l0 * pb[0] + l1 * pb[1] + l2 * pb[2]
            mx = (a - cx) / tw + 0.5
            my = (b - cy) / th + 0.5
            ok = inside & (mx >= 0) & (mx <= 1) & (my >= 0) & (my <= 1)
            if not ok.any():
                continue
            fx, fy = mx[ok] * (mw - 1), my[ok] * (mh - 1)
            ix, iy = np.floor(fx).astype(int), np.floor(fy).astype(int)
            ix1, iy1 = np.minimum(ix + 1, mw - 1), np.minimum(iy + 1, mh - 1)
            dx, dy = fx - ix, fy - iy
            alpha = (mask[iy, ix] * (1 - dx) * (1 - dy) + mask[iy, ix1] * dx * (1 - dy)
                     + mask[iy1, ix] * (1 - dx) * dy + mask[iy1, ix1] * dx * dy)[:, None]
            tx, ty = gx[ok], gy[ok]
            px[ty, tx, :3] = px[ty, tx, :3] * (1 - alpha) + colour * alpha
            painted += int(ok.sum())
        info.append({"tris": int(len(sel)), "face_w_h": [round(float(W), 3), round(float(H), 3)],
                     "azimuth_deg": round(math.degrees(math.atan2(n[1], n[0])), 1)})
    albedo_img.pixels.foreach_set(px.ravel())
    albedo_img.update()
    print(f"[clean] decal: {painted:,} texels painted on {len(info)} face(s) {info}", flush=True)
    return {"texels": painted, "faces": info}


decal_info = apply_decal(low, albedo, job["decal"]) if job.get("decal") else None
if decal_info:
    save(albedo, "albedo")  # re-save with the lettering


emissive_px, emissive_strength, emissive_coverage = build_emissive(pixels(albedo), job.get("emissive") or [])
if emissive_px is not None:
    emissive, emissive_node = new_image("emissive", True)
    emissive.pixels.foreach_set(emissive_px.ravel())
    emissive.update()
    save(emissive, "emissive")
    nt.links.new(emissive_node.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = emissive_strength
    print(f"[clean] emissive: {emissive_coverage * 100:.1f}% of texture, strength {emissive_strength:g}", flush=True)
else:
    (out_dir / f"{ID}_emissive.png").unlink(missing_ok=True)

sep = nt.nodes.new("ShaderNodeSeparateColor")
nmap = nt.nodes.new("ShaderNodeNormalMap")
nt.links.new(albedo_node.outputs["Color"], bsdf.inputs["Base Color"])
nt.links.new(orm_node.outputs["Color"], sep.inputs["Color"])
nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
nt.links.new(normal_node.outputs["Color"], nmap.inputs["Color"])
nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])

# ---------------------------------------------------------------- real-world scale, pivot at base
bpy.data.objects.remove(high, do_unlink=True)
activate(low)
s = job["size_m"] / max(low.dimensions)
low.scale = (s, s, s)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
co = np.empty(len(low.data.vertices) * 3, dtype=np.float32)
low.data.vertices.foreach_get("co", co)
co = co.reshape(-1, 3)
lo, hi = co.min(axis=0), co.max(axis=0)
co -= np.array([(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]], dtype=np.float32)  # Blender is Z-up
low.data.vertices.foreach_set("co", co.ravel())
low.data.update()

# ---------------------------------------------------------------- convex collision hull
bm = bmesh.new()
for v in co:
    bm.verts.new(v)
hull = bmesh.ops.convex_hull(bm, input=bm.verts)
unused = {g for g in hull["geom_interior"] + hull["geom_unused"] if isinstance(g, bmesh.types.BMVert)}
bmesh.ops.delete(bm, geom=list(unused), context="VERTS")
col_mesh = bpy.data.meshes.new(f"{ID}_col")
bm.to_mesh(col_mesh)
bm.free()
col = bpy.data.objects.new(f"{ID}_col-convcolonly", col_mesh)
sc.collection.objects.link(col)
activate(col)
if len(col_mesh.polygons) > COLLISION_FACES:
    mod = col.modifiers.new("decimate", "DECIMATE")
    mod.ratio = COLLISION_FACES / len(col_mesh.polygons)
    bpy.ops.object.modifier_apply(modifier=mod.name)

# ---------------------------------------------------------------- export + metrics
activate(low, col)
bpy.ops.export_scene.gltf(filepath=job["out_glb"], export_format="GLB", use_selection=True,
                          export_apply=True, export_yup=True)
dims = hi - lo
metrics = {
    "id": ID, "tris": tri_count(low), "tri_budget": job["tri_budget"], "high_tris": high_tris,
    "over_budget": tri_count(low) > job["tri_budget"] * 1.02, "decimate_method": decimate_method,
    "dims_m": {"x": round(float(dims[0]), 3), "y": round(float(dims[1]), 3), "z_up": round(float(dims[2]), 3)},
    "texture": SIZE, "collision_faces": len(col.data.polygons),
    "emissive_coverage": round(float(emissive_coverage), 4), "emissive_strength": emissive_strength,
    "decal": decal_info,
    "despeckled": despeckle_info,
    "color_match": color_match_info,
    "glb_mb": round(Path(job["out_glb"]).stat().st_size / 1e6, 2),
}
(out_dir / "metrics.json").write_text(json.dumps(metrics, indent=2), "utf-8")
print("METRICS " + json.dumps(metrics), flush=True)
