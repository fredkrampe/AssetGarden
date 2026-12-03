"""Blender headless: bind an auto-rig to a cleaned asset, animate it, check it, export the animated GLB.

Usage: blender -b -P rig_asset.py -- <job.json>   (written by assetgarden/stages/rig.py)
Job: {"id", "in_glb", "npz", "out_glb", "renders_dir", "metrics", "kind": "humanoid" | "quadruped",
      "names": {joint: bone name}, "roles": {...} (quadruped, assetgarden/rigging.py label_quadruped),
      "retarget": {target bone: [source bone names]}, "sources": [library GLBs], "animations": [names]}

1. Bind: an armature from the rig's joints (in SkinTokens' frame, mapped back onto the asset by bounding box),
   each asset vertex taking the skin weights of the nearest rigged vertices (four bones at most). The collision
   hull is kept as it is.
2. Animate. Humanoid: the library's animations are retargeted: each named bone takes its source bone's rotation in
   world space, corrected so the two rest poses line up bone direction by bone direction (an A-pose takes a T-pose
   library), and the hips take the source's movement scaled by hip height. Quadruped: a walk (diagonal pairs of
   legs swing together, the lower leg folds as it comes forward, the body bobs) and a graze (the head dips and
   lifts, the tail flicks), made here. Every animation is a loop unless its name says otherwise; names ending in
   _Loop import looping in Godot.
3. Check: for a few frames of each animation, how far the mesh's edges stretch and squash against the rest pose.
4. Render the skeleton over the see-through mesh, and three frames of each animation; export.
"""
import json
import math
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector, kdtree

job = json.load(open(sys.argv[sys.argv.index("--") + 1:][0], encoding="utf-8"))
names = {int(k): v for k, v in job.get("names", {}).items()}

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=job["in_glb"])
meshes, hulls = [], []
for o in bpy.context.scene.objects:
    if o.type == "MESH":
        (hulls if "colonly" in o.name or o.name.endswith("_col") else meshes).append(o)

lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
for o in meshes:
    for v in o.data.vertices:
        w = o.matrix_world @ v.co
        lo, hi = Vector(map(min, lo, w)), Vector(map(max, hi, w))
size = max(hi - lo)
cen = (lo + hi) / 2

rig = np.load(job["npz"], allow_pickle=True)
nv, joints, parents, skin = rig["vertices"], rig["joints"], rig["parents"], rig["skin"]
nlo, nhi = nv.min(0), nv.max(0)
scale = size / float(max(nhi - nlo))
ncen = (nlo + nhi) / 2


def to_world(p) -> Vector:
    return cen + Vector(((p[0] - ncen[0]) * scale, (p[1] - ncen[1]) * scale, (p[2] - ncen[2]) * scale))


J = len(joints)
heads = [to_world(j) for j in joints]
bone_names = [names.get(i, f"bone_{i}") for i in range(J)]

# -- 1. bind --------------------------------------------------------------------------------------------------
arm_data = bpy.data.armatures.new(job["id"] + "_rig")
arm = bpy.data.objects.new(job["id"] + "_rig", arm_data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
kids = {i: [c for c in range(J) if parents[c] == i] for i in range(J)}
for i in range(J):
    b = arm_data.edit_bones.new(bone_names[i])
    b.head = heads[i]
    away = [heads[c] for c in kids[i] if (heads[c] - heads[i]).length > size * 0.01]
    if away and (len(away) == 1 or parents[i] >= 0):
        tail = sum(away, Vector()) / len(away)
    elif parents[i] >= 0 and (heads[i] - heads[parents[i]]).length > size * 0.01:
        tail = heads[i] + (heads[i] - heads[parents[i]]).normalized() * size * 0.06
    else:
        tail = heads[i] + Vector((0, 0, size * 0.06))
    if (tail - heads[i]).length < size * 0.01:
        tail = heads[i] + Vector((0, 0, size * 0.06))
    b.tail = tail
for i in range(J):
    if parents[i] >= 0:
        arm_data.edit_bones[bone_names[i]].parent = arm_data.edit_bones[bone_names[parents[i]]]
bpy.ops.object.mode_set(mode="OBJECT")

tree = kdtree.KDTree(len(nv))
for k, p in enumerate(nv):
    tree.insert(to_world(p), k)
tree.balance()
for o in meshes:
    groups = [o.vertex_groups.new(name=n) for n in bone_names]
    for v in o.data.vertices:
        w = np.zeros(J)
        tot = 0.0
        for co, k, dist in tree.find_n(o.matrix_world @ v.co, 3):
            f = 1.0 / (dist + 1e-4)
            w += skin[k] * f
            tot += f
        w /= tot
        top = np.argsort(w)[-4:]
        s = w[top].sum()
        for b in top:
            if w[b] > 1e-3:
                groups[b].add([v.index], float(w[b] / s), "REPLACE")
    o.modifiers.new("Armature", "ARMATURE").object = arm
    mw = o.matrix_world.copy()
    o.parent = arm
    o.matrix_world = mw

tb = arm.data.bones
order = []
def _walk(b):
    order.append(b.name)
    for c in b.children:
        _walk(c)
for b in tb:
    if b.parent is None:
        _walk(b)
arm.animation_data_create()
made = []  # [name, frames, action]


def finish(name, frames, act):
    tr = arm.animation_data.nla_tracks.new()
    tr.name = name
    tr.strips.new(name, 0, act)
    arm.animation_data.action = None
    made.append((name, frames, act))


def reset_pose():
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)


def key_all(f):
    for pb in arm.pose.bones:
        pb.keyframe_insert("rotation_quaternion", frame=f)
        pb.keyframe_insert("location", frame=f)


# -- 2a. humanoid: retarget the library -------------------------------------------------------------------------
def retarget():
    bone_map = job["retarget"]
    srcs = []
    for s in job["sources"]:
        before = set(bpy.context.scene.objects)
        bpy.ops.import_scene.gltf(filepath=s)
        new = [o for o in bpy.context.scene.objects if o not in before]
        srcs.append((next(o for o in new if o.type == "ARMATURE"), new))

    def resolve(src):
        out = {}
        for t, cands in bone_map.items():
            hit = next((c for c in cands if c in src.data.bones), None)
            if hit is None:
                return None
            out[t] = hit
        return out

    def owns(src, act):
        ad = src.animation_data
        return ad is not None and (ad.action == act or any(st.action == act for tr in ad.nla_tracks for st in tr.strips))

    def wrot(obj, m):
        return (obj.matrix_world @ m).to_3x3().normalized().to_quaternion()

    t_rest = {n: wrot(arm, tb[n].matrix_local) for n in bone_map}
    hips_t = next(n for n in order if n in bone_map)
    t_hip_h = (arm.matrix_world @ tb[hips_t].head_local).z - lo.z
    tw_inv = arm.matrix_world.inverted()
    sc = bpy.context.scene
    for name in job["animations"]:
        found = [(src, act, m) for act in bpy.data.actions if act.name == name or act.name.split("|")[-1] == name
                 for src, _ in srcs if (m := resolve(src)) is not None and owns(src, act)]
        if not found:
            print(f"RIG missing animation {name}")
            continue
        src, act, smap = found[0]
        src.animation_data_create()
        for tr in src.animation_data.nla_tracks:
            tr.mute = True
        src.animation_data.action = act
        if hasattr(src.animation_data, "action_slot") and act.slots:
            src.animation_data.action_slot = act.slots[0]
        corr = {}
        for n, s in smap.items():
            sb = src.data.bones[s]
            dt = (arm.matrix_world.to_3x3() @ (tb[n].tail_local - tb[n].head_local)).normalized()
            ds = (src.matrix_world.to_3x3() @ (sb.tail_local - sb.head_local)).normalized()
            corr[n] = dt.rotation_difference(ds)
        s_rest = {s: wrot(src, src.data.bones[s].matrix_local) for s in smap.values()}
        hip_rest = src.matrix_world @ src.data.bones[smap[hips_t]].head_local
        src_floor = min((src.matrix_world @ b.head_local).z for b in src.data.bones)
        ratio = t_hip_h / max(hip_rest.z - src_floor, 1e-3)
        new = bpy.data.actions.new(name)
        arm.animation_data.action = new
        f0, f1 = int(act.frame_range[0]), int(act.frame_range[1])
        for f in range(f0, f1 + 1):
            sc.frame_set(f)
            pose = {}
            for n in order:
                b = tb[n]
                rest_local = (b.parent.matrix_local.inverted() @ b.matrix_local) if b.parent else b.matrix_local
                base = (pose[b.parent.name] @ rest_local) if b.parent else rest_local.copy()
                if n in smap:
                    s = smap[n]
                    want = wrot(src, src.pose.bones[s].matrix) @ s_rest[s].inverted() @ corr[n] @ t_rest[n]
                    loc = base.translation.copy()
                    if n == hips_t:
                        now = src.matrix_world @ src.pose.bones[s].head
                        loc = loc + tw_inv.to_3x3() @ ((now - hip_rest) * ratio)
                    m = Matrix.Translation(loc) @ (tw_inv.to_quaternion() @ want).to_matrix().to_4x4()
                else:
                    m = base
                pose[n] = m
                basis = base.inverted() @ m
                pb = arm.pose.bones[n]
                pb.rotation_mode = "QUATERNION"
                pb.location = basis.translation
                pb.rotation_quaternion = basis.to_quaternion()
                pb.keyframe_insert("location", frame=f - f0)
                pb.keyframe_insert("rotation_quaternion", frame=f - f0)
        finish(name, f1 - f0, new)
        print(f"RIG retargeted {name}: {f1 - f0 + 1} frames from {src.name}")
    for src, objs in srcs:
        for o in objs:
            bpy.data.objects.remove(o)
    for act in list(bpy.data.actions):
        if act not in [m[2] for m in made]:
            bpy.data.actions.remove(act)


# -- 2b. quadruped: walk and graze, made here ------------------------------------------------------------------
def quadruped():
    roles = job["roles"]
    left = Vector(roles["left"])

    def bone(j):
        return arm.pose.bones[bone_names[j]]

    def turn(pb, axis_world, deg):
        axis = (pb.bone.matrix_local.to_3x3().inverted() @ axis_world).normalized()
        return Quaternion(axis, math.radians(deg))

    n, stride = 32, job.get("stride_deg", 22)
    act = bpy.data.actions.new("Walk_Loop")
    arm.animation_data.action = act
    for f in range(n + 1):
        t = f / n
        reset_pose()
        for upper, lower, phase, knee in roles["legs"]:
            a = math.sin(2 * math.pi * (t + phase))
            bone(upper).rotation_quaternion = turn(bone(upper), left, -stride * a)
            lift = max(0.0, math.cos(2 * math.pi * (t + phase)))
            bone(lower).rotation_quaternion = turn(bone(lower), left, knee * 35 * lift)
        hips = bone(roles["hips"])
        hips.location = hips.bone.matrix_local.to_3x3().inverted() @ Vector((0, 0, size * 0.008 * math.cos(4 * math.pi * t)))
        for k, j in enumerate(roles["neck"] + [roles["head"]]):
            bone(j).rotation_quaternion = turn(bone(j), left, 2.5 * math.sin(4 * math.pi * t + k))
        key_all(f)
    finish("Walk_Loop", n, act)

    m = 96
    act = bpy.data.actions.new("Graze_Loop")
    arm.animation_data.action = act
    chain = roles["neck"] + [roles["head"]]
    total = roles.get("graze_dip", -20.0)  # degrees all told, + down (rigging.py); a head modelled down lifts
    for f in range(m + 1):
        t = f / m
        reset_pose()
        dip = 0.5 - 0.5 * math.cos(2 * math.pi * t)
        for j in chain:  # spread over the neck so no one joint bends far
            bone(j).rotation_quaternion = turn(bone(j), left, (total * dip + 3.0 * math.sin(12 * math.pi * t)) / max(1, len(chain)))
        if roles.get("tail") is not None:
            bone(roles["tail"]).rotation_quaternion = turn(bone(roles["tail"]), Vector((0, 0, 1)), 18 * math.sin(6 * math.pi * t))
        key_all(f)
    finish("Graze_Loop", m, act)


if job["kind"] == "humanoid":
    retarget()
else:
    quadruped()

# -- 3. check: edge stretch ---------------------------------------------------------------------------------------
sc = bpy.context.scene
tracks = list(arm.animation_data.nla_tracks)


def solo(i):
    for k, tr in enumerate(tracks):
        tr.mute = k != i


def edge_lengths():
    dg = bpy.context.evaluated_depsgraph_get()
    out = []
    for o in meshes:
        e = o.evaluated_get(dg)
        me = e.to_mesh()
        co = np.empty(len(me.vertices) * 3)
        me.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3)
        ed = np.empty(len(me.edges) * 2, dtype=np.int64)
        me.edges.foreach_get("vertices", ed)
        ed = ed.reshape(-1, 2)
        out.append(np.linalg.norm(co[ed[:, 0]] - co[ed[:, 1]], axis=1))
        e.to_mesh_clear()
    return np.concatenate(out)


solo(-1)
sc.frame_set(0)
rest = edge_lengths()
keep = rest > size * 0.002
metrics = {"joints": J, "named": len(names), "actions": {}}
for i, (name, frames, act) in enumerate(made):
    solo(i)
    ratios = []
    for f in np.linspace(0, frames, 6).round().astype(int):
        sc.frame_set(int(f))
        ratios.append(edge_lengths()[keep] / rest[keep])
    r = np.concatenate(ratios)
    metrics["actions"][name] = {"frames": frames + 1, "stretch_p99": round(float(np.percentile(r, 99)), 3),
                                "squash_p01": round(float(np.percentile(r, 1)), 3), "stretch_max": round(float(r.max()), 3)}

# -- 4. renders and export ----------------------------------------------------------------------------------------
world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.6, 0.6, 0.6, 1)
sc.world = world
for e, rot in ((3.0, 35), (1.2, -120)):
    light = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    light.data.energy = e
    light.rotation_euler = (math.radians(50), 0, math.radians(rot))
    sc.collection.objects.link(light)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
sc.collection.objects.link(cam)
sc.camera = cam
sc.render.engine = "BLENDER_EEVEE_NEXT"
sc.render.resolution_x = sc.render.resolution_y = 512
dist = (size * 0.62) / math.tan(cam.data.angle / 2) * 1.2
for h in hulls:
    h.hide_render = True
out_dir = job["renders_dir"]


def shoot(path, at):
    cam.location = cen + at.normalized() * dist
    cam.rotation_euler = (cen - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


solo(-1)
sc.frame_set(0)
red = bpy.data.materials.new("bone")
red.use_nodes = True
red.node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = (1, 0.1, 0.05, 1)
red.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 3.0
marks = []
for i in range(J):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=size * 0.012, location=heads[i])
    marks.append(bpy.context.object)
    if parents[i] >= 0 and (heads[i] - heads[parents[i]]).length > 1e-4:
        a, b = heads[parents[i]], heads[i]
        bpy.ops.mesh.primitive_cylinder_add(radius=size * 0.005, depth=(b - a).length, location=(a + b) / 2)
        bpy.context.object.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
        marks.append(bpy.context.object)
for mk in marks:
    mk.data.materials.append(red)
see = []
for o in meshes:
    for slot in o.material_slots:
        bsdf = slot.material.node_tree.nodes.get("Principled BSDF") if slot.material else None
        if bsdf:
            see.append((slot.material, bsdf, bsdf.inputs["Alpha"].default_value, slot.material.surface_render_method))
            bsdf.inputs["Alpha"].default_value = 0.35
            slot.material.surface_render_method = "BLENDED"
shoot(f"{out_dir}/bones_front.png", Vector((0, -1, 0.15)))
shoot(f"{out_dir}/bones_side.png", Vector((1, 0, 0.15)))
for mk in marks:
    bpy.data.objects.remove(mk)
for mat, bsdf, alpha, method in see:
    bsdf.inputs["Alpha"].default_value = alpha
    mat.surface_render_method = method
for i, (name, frames, act) in enumerate(made):
    solo(i)
    for k, f in enumerate((0, frames // 3, (2 * frames) // 3)):
        sc.frame_set(f)
        shoot(f"{out_dir}/anim_{name}_{k}.png", Vector((0.75, -1, 0.3)))
for tr in tracks:
    tr.mute = False
sc.frame_set(0)
for o in bpy.context.scene.objects:  # only the asset goes in the file
    o.select_set(o in meshes or o in hulls or o == arm)
bpy.ops.export_scene.gltf(filepath=job["out_glb"], export_format="GLB", use_selection=True, export_skins=True,
                          export_animations=True, export_animation_mode="NLA_TRACKS")
metrics["animations"] = [m[0] for m in made]
json.dump(metrics, open(job["metrics"], "w", encoding="utf-8"), indent=2)
print("RIG done", job["out_glb"])
