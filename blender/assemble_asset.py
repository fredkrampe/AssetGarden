"""Blender headless assemble: cleaned mesh parts + procedural foliage cards -> one game-ready GLB.

Usage: blender -b --factory-startup --python-exit-code 1 -P assemble_asset.py -- <job.json>
Job: {"id", "out_glb", "out_dir", "size_m",
      "mesh_parts": [{"name", "glb", "offset", "rotate", "scale", "place"}],
      "foliage": [{"name", "atlas", "variants": [{"uv", "aspect"}], "cards", "card_size_m",
                   "center", "radius", "rng_seed"}]}

Mesh parts are the GLBs the clean stage exported (already decimated, baked, in metres, pivot at base);
their collision hulls are merged into one hull for the whole asset. Foliage: `cards` quads scattered
in an ellipsoid (centre/radius are fractions of the mesh parts' height, measured from their base),
each textured with one variant from the atlas, tilted to face roughly outward. Vertex normals point
radially so the canopy shades like one soft volume rather than hundreds of flat cards. The material
is alpha-cut (glTF MASK), double sided, with tiny flat normal / ORM maps so it fits the same PBR
checks as every other asset. Finally everything is scaled so the longest extent is size_m and moved
to a base-centre pivot (Blender is Z-up; the exporter converts to Y-up).
"""
import json
import math
import struct
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

job = json.loads(Path(sys.argv[sys.argv.index("--") + 1]).read_text("utf-8"))
sys.path.insert(0, job.get("lib_dir") or str(Path(__file__).resolve().parent))
import placement as pl  # blender/placement.py: the placement and gap maths, unit-tested outside Blender
ID = job["id"]
out_dir = Path(job["out_dir"])
out_dir.mkdir(parents=True, exist_ok=True)
ALPHA_CUTOFF = 0.5
LEAF_ROUGHNESS = 0.85
NORMAL_RADIAL_WEIGHT = 0.85   # how strongly card normals follow the canopy's outward direction
UP = np.array([0.0, 0.0, 1.0])


def activate(obj, *also):
    bpy.ops.object.select_all(action="DESELECT")
    for o in (obj, *also):
        o.select_set(True)
    bpy.context.view_layer.objects.active = obj


def tri_count(obj) -> int:
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)


def verts_of(obj) -> np.ndarray:
    co = np.empty(len(obj.data.vertices) * 3, dtype=np.float32)
    obj.data.vertices.foreach_get("co", co)
    return co.reshape(-1, 3)


def normalize(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


# ---------------------------------------------------------------- import mesh parts
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene  # after the reset: it replaces the scene
visual, hulls = [], []
placed = {}  # part name -> final bounding box (before the whole asset is scaled to size_m)


def visual_box(objs):
    co = np.concatenate([verts_of(o) for o in objs if "colonly" not in o.name])
    return (tuple(float(v) for v in co.min(axis=0)), tuple(float(v) for v in co.max(axis=0)))


for part in job["mesh_parts"]:
    before = set(sc.objects)
    bpy.ops.import_scene.gltf(filepath=part["glb"])
    new = [o for o in sc.objects if o not in before]
    for o in new:  # flatten the importer's empties/hierarchy into plain world-space meshes
        activate(o)
        bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    mine = []
    for o in new:
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
            continue
        activate(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        mine.append(o)
    rot = part.get("rotate") or [0, 0, 0]
    if any(rot):  # spin a mis-oriented part, then re-seat it (centred on x/y, base on z=0) before the offset
        R = Euler([math.radians(a) for a in rot], "XYZ").to_matrix().to_4x4()
        for o in mine:
            o.data.transform(R)
        pco = np.concatenate([verts_of(o) for o in mine])
        shift = Vector((-(pco[:, 0].min() + pco[:, 0].max()) / 2, -(pco[:, 1].min() + pco[:, 1].max()) / 2, -pco[:, 2].min()))
        for o in mine:
            o.data.transform(Matrix.Translation(shift))
    want = {"long_x": "x", "long_y": "y"}.get(part.get("orient") or "")
    if want:  # turn it a quarter about z if its footprint's long side runs the wrong way, then re-seat it
        turn = pl.orient_turn(visual_box(mine), want)
        if turn:
            R = Euler([0, 0, math.radians(turn)], "XYZ").to_matrix().to_4x4()
            for o in mine:
                o.data.transform(R)
            pco = np.concatenate([verts_of(o) for o in mine])
            shift = Vector((-(pco[:, 0].min() + pco[:, 0].max()) / 2, -(pco[:, 1].min() + pco[:, 1].max()) / 2, 0.0))
            for o in mine:
                o.data.transform(Matrix.Translation(shift))
            print(f"[assemble] {part['name']!r} turned {turn:g} deg so its long side runs along {want}", flush=True)
    scl = part.get("scale") or [1, 1, 1]
    if any(abs(s - 1) > 1e-9 for s in scl):  # stretch about the part's x/y centre and its base, before the offset
        pco = np.concatenate([verts_of(o) for o in mine])
        c = Vector(((pco[:, 0].min() + pco[:, 0].max()) / 2, (pco[:, 1].min() + pco[:, 1].max()) / 2, pco[:, 2].min()))
        S = Matrix.Diagonal((scl[0], scl[1], scl[2], 1.0))
        M = Matrix.Translation(c) @ S @ Matrix.Translation(-c)
        for o in mine:
            o.data.transform(M)
    place = part.get("place")
    if place:  # sit on / inside parts placed earlier (their boxes are final: they include their own offsets)
        target = pl.union([placed[t] for t in place["targets"]])
        d = pl.placement_shift(target, visual_box(mine), place["mode"], place["sink"], place["align"])
        for o in mine:
            o.data.transform(Matrix.Translation(d))
        print(f"[assemble] {part['name']!r} placed {place['mode']} {place['targets']}: moved "
              f"({d[0]:.3f}, {d[1]:.3f}, {d[2]:.3f}) m", flush=True)
    for o in mine:
        o.data.transform(Matrix.Translation(part["offset"]))
    placed[part["name"]] = visual_box(mine)
    for o in mine:
        if "colonly" in o.name and part.get("collide") is False:  # no collision for this part (a bridge's rails)
            bpy.data.objects.remove(o, do_unlink=True)
            continue
        (hulls if "colonly" in o.name else visual).append((o, part))
if not visual:
    raise RuntimeError("no visible mesh in the mesh parts")
for o, part in visual:
    o.name = o.data.name = f"{ID}_{part['name']}"

vis_co = np.concatenate([verts_of(o) for o, _ in visual])
lo, hi = vis_co.min(axis=0), vis_co.max(axis=0)
H = float(hi[2] - lo[2])
cx, cy = float((lo[0] + hi[0]) / 2), float((lo[1] + hi[1]) / 2)
print(f"[assemble] mesh parts: {len(visual)} object(s), height {H:.3f} m, "
      f"{sum(tri_count(o) for o, _ in visual):,} tris", flush=True)


# ---------------------------------------------------------------- foliage cards
def flat_image(name: str, rgb, srgb: bool):
    img = bpy.data.images.new(name, 4, 4, alpha=False)
    img.colorspace_settings.name = "sRGB" if srgb else "Non-Color"
    img.pixels.foreach_set(np.tile([*rgb, 1.0], 16).astype(np.float32))
    img.update()
    img.pack()
    return img


def leaf_material(name: str, atlas_path: str):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    atlas = bpy.data.images.load(atlas_path)
    atlas.alpha_mode = "STRAIGHT"
    atlas.colorspace_settings.name = "sRGB"
    atlas.pack()
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = atlas
    tex.interpolation = "Linear"
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    orm = nt.nodes.new("ShaderNodeTexImage")        # R = occlusion, G = roughness, B = metallic
    orm.image = flat_image(f"{name}_orm", (1.0, LEAF_ROUGHNESS, 0.0), False)
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(orm.outputs["Color"], sep.inputs["Color"])
    nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
    nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
    nrm = nt.nodes.new("ShaderNodeTexImage")        # flat tangent-space normal
    nrm.image = flat_image(f"{name}_normal", (0.5, 0.5, 1.0), False)
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(nrm.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    for attr, val in (("blend_method", "CLIP"), ("alpha_threshold", ALPHA_CUTOFF), ("use_backface_culling", False)):
        try:
            setattr(mat, attr, val)  # legacy props; the glTF exporter still reads them in 4.5
        except (AttributeError, TypeError):
            pass
    return mat


def build_foliage(spec: dict):
    rng = np.random.default_rng(spec["rng_seed"])
    n = int(spec["cards"])
    variants = spec["variants"]
    # one ellipsoid (center/radius) or several lobes [cx, cy, cz, rx, ry, rz, weight]; fractions of H
    lobes = np.array(spec.get("lobes") or [[*spec["center"], *spec["radius"], 1.0]], dtype=np.float64)
    share = lobes[:, 6] / lobes[:, 6].sum()
    counts = np.floor(share * n).astype(int)
    counts[np.argmax(share)] += n - counts.sum()           # rounding remainder goes to the biggest lobe
    lobe_of = np.repeat(np.arange(len(lobes)), counts)
    u = H if spec.get("lobe_units", "height") == "height" else 1.0   # fractions of H, or metres
    centre = np.stack([cx + lobes[lobe_of, 0] * u, cy + lobes[lobe_of, 1] * u, lo[2] + lobes[lobe_of, 2] * u], axis=1)
    R = lobes[lobe_of, 3:6] * u                             # (n, 3)

    d = normalize(rng.normal(size=(n, 3)))
    local = d * (0.35 + 0.65 * np.sqrt(rng.random(n)))[:, None]   # filled, but biased to the outer shell
    local[:, 2] = np.maximum(local[:, 2], -0.55)                   # flatten the underside of each lobe
    P = centre + local * R
    out_dir_vec = normalize((P - centre) / R ** 2)                  # ellipsoid surface normal direction
    nrm = normalize(out_dir_vec * 0.75 + rng.normal(size=(n, 3)) * 0.45)   # card faces roughly outward

    # in-plane axes: "up" of the sprig follows world up (rolled a little), so leaves hang naturally
    up_proj = UP - nrm * (nrm @ UP)[:, None]
    degenerate = np.linalg.norm(up_proj, axis=1) < 0.2
    up_proj[degenerate] = normalize(np.cross(nrm[degenerate], rng.normal(size=(int(degenerate.sum()), 3))))
    up_hat = normalize(up_proj)
    ang = rng.uniform(-math.radians(60), math.radians(60), n)[:, None]
    b = up_hat * np.cos(ang) + np.cross(nrm, up_hat) * np.sin(ang)
    t = np.cross(b, nrm)

    var = rng.integers(0, len(variants), n)
    aspect = np.array([variants[i]["aspect"] for i in var])
    width = spec["card_size_m"] * rng.uniform(0.75, 1.3, n)
    w, h = (width / 2)[:, None], (width / aspect / 2)[:, None]
    corners = np.stack([P - t * w - b * h, P + t * w - b * h, P + t * w + b * h, P - t * w + b * h], axis=1)  # (n,4,3)

    uvr = np.array([variants[i]["uv"] for i in var])               # (n,4): u0, v0, u1, v1
    uv = np.stack([uvr[:, [0, 1]], uvr[:, [2, 1]], uvr[:, [2, 3]], uvr[:, [0, 3]]], axis=1)  # (n,4,2)

    vn = normalize(normalize((corners - centre[:, None, :]) / R[:, None, :] ** 2) * NORMAL_RADIAL_WEIGHT
                   + nrm[:, None, :] * (1 - NORMAL_RADIAL_WEIGHT))

    me = bpy.data.meshes.new(f"{ID}_{spec['name']}_foliage")
    me.from_pydata(corners.reshape(-1, 3).tolist(), [], np.arange(n * 4).reshape(n, 4).tolist())
    me.uv_layers.new(name="UVMap")
    me.uv_layers.active.data.foreach_set("uv", uv.reshape(-1, 2).astype(np.float32).ravel())
    me.update()
    me.validate()
    try:
        me.normals_split_custom_set_from_vertices(vn.reshape(-1, 3).tolist())
    except Exception as e:  # leaves flat card normals; still correct, just shaded per card
        print(f"[assemble] custom normals unavailable ({e})", flush=True)
    obj = bpy.data.objects.new(f"{ID}_{spec['name']}_foliage", me)  # "_foliage": QA skips it for texel/watertight
    sc.collection.objects.link(obj)
    me.materials.append(leaf_material(f"{ID}_{spec['name']}_foliage", spec["atlas"]))
    print(f"[assemble] foliage {spec['name']!r}: {n:,} cards, {len(variants)} variant(s), {len(lobes)} lobe(s)", flush=True)
    return obj


foliage_objs = [build_foliage(f) for f in job.get("foliage", [])]
cards = sum(int(f["cards"]) for f in job.get("foliage", []))

# ---------------------------------------------------------------- scale to size_m, pivot at base centre
renderable = [o for o, _ in visual] + foliage_objs
everything = renderable + [o for o, _ in hulls]
all_co = np.concatenate([verts_of(o) for o in renderable])
lo2, hi2 = all_co.min(axis=0), all_co.max(axis=0)
s = job["size_m"] / float((hi2 - lo2).max())
shift = np.array([(lo2[0] + hi2[0]) / 2, (lo2[1] + hi2[1]) / 2, lo2[2]]) * s
for o in everything:
    o.data.transform(Matrix.Diagonal((s, s, s, 1.0)))
    o.data.transform(Matrix.Translation(-shift))
    o.data.update()
dims = (hi2 - lo2) * s

# ---------------------------------------------------------------- one collision hull for the mesh parts
if hulls:
    activate(hulls[0][0], *[o for o, _ in hulls[1:]])
    if len(hulls) > 1:
        bpy.ops.object.join()
    col = bpy.context.view_layer.objects.active
else:
    raise RuntimeError("mesh parts have no collision hull (re-run `ag clean` for them)")
col.name = col.data.name = f"{ID}_col-convcolonly"
col_faces = len(col.data.polygons)

# ---------------------------------------------------------------- export + metrics
activate(renderable[0], *renderable[1:], col)
bpy.ops.export_scene.gltf(filepath=job["out_glb"], export_format="GLB", use_selection=True,
                          export_apply=True, export_yup=True)


def patch_alpha_mode(glb_path: str, names: list) -> str:
    """Make sure the leaf materials are exported as alphaMode MASK + doubleSided (the exporter's
    handling of the legacy blend_method is version dependent). Returns what the file ended up with."""
    raw = Path(glb_path).read_bytes()
    jlen, _ = struct.unpack_from("<II", raw, 12)
    doc = json.loads(raw[20:20 + jlen])
    mode = ""
    for m in doc.get("materials", []):
        if any(m.get("name", "").startswith(nm) for nm in names):
            changed = m.get("alphaMode") != "MASK" or not m.get("doubleSided")
            m["alphaMode"], m["alphaCutoff"], m["doubleSided"] = "MASK", ALPHA_CUTOFF, True
            mode = "patched" if changed else "ok"
    if mode == "patched":
        body = json.dumps(doc, separators=(",", ":")).encode("utf-8")
        body += b" " * (-len(body) % 4)
        rest = raw[20 + jlen:]
        total = 12 + 8 + len(body) + len(rest)
        Path(glb_path).write_bytes(raw[:8] + struct.pack("<I", total) + struct.pack("<II", len(body), 0x4E4F534A)
                                   + body + rest)
    return mode


alpha_state = patch_alpha_mode(job["out_glb"], [o.name for o in foliage_objs]) if foliage_objs else "n/a"
print(f"[assemble] foliage alphaMode MASK: {alpha_state}", flush=True)

# parts that hover clear of every other part (bounding-box gap above 2% of the asset's size), in metres
float_tol = 0.02 * job["size_m"] / s
floating = [{"part": n, "gap_m": round(g * s, 3)} for n, g in pl.floating_parts(placed, float_tol)]
if floating:
    print(f"[assemble] WARNING parts not touching the rest: {floating}", flush=True)

# elongated parts whose long sides disagree (some along x, some along y): a part probably came out sideways
crossed = pl.crossed_parts(placed)
if crossed:
    print(f"[assemble] WARNING parts run different ways (long axis): {crossed}", flush=True)

metrics = {
    "id": ID, "tris": sum(tri_count(o) for o in renderable), "high_tris": 0, "decimate_method": "assembled",
    "dims_m": {"x": round(float(dims[0]), 3), "y": round(float(dims[1]), 3), "z_up": round(float(dims[2]), 3)},
    "collision_faces": col_faces, "cards": cards, "parts": [o.name for o in renderable],
    "scale_applied": round(s, 4), "emissive_strength": 0.0,
    "mesh_parts": len(placed), "floating_parts": floating, "crossed_parts": crossed,
    "glb_mb": round(Path(job["out_glb"]).stat().st_size / 1e6, 2),
}
(out_dir / "metrics.json").write_text(json.dumps(metrics, indent=2), "utf-8")
print("METRICS " + json.dumps(metrics), flush=True)
