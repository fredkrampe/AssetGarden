@tool
extends EditorScenePostImport
## Runs on every imported GLB (set as the default scene import script in project.godot).
##
## Collision needs no code here: the cleanup stage exports a hull named "<id>_col-convcolonly",
## and Godot's importer turns that suffix into a StaticBody3D with a convex shape.
## Not done yet: emissive setup for the magic accents (the cleanup stage bakes no emissive mask).
##
## Rendering cost, so dense sections (a wood of a few hundred trees) stay cheap; see docs/sections.md:
## - Shadows come from shadow-only stand-ins, not the visible meshes. Shadows were most of the triangles
##   drawn in a dense wood: every caster is drawn again for each shadow cascade, and the image-to-3D meshes
##   get few or no LODs from Godot, because their many texture seams stop the simplifier. A shadow needs no
##   texture, so a solid mesh's stand-in has its seams welded shut and then simplifies well (Godot picks its
##   LODs by distance as usual). Leaf cards ("*_foliage") get one too: every SHADOW_KEEP-th card, enlarged
##   so the crown throws about the same shade.
## - Leaf cards keep their leaves at a distance: their cut-out threshold is FOLIAGE_ALPHA_CUT, not glTF's 0.5.
##   Mipmaps average a card's alpha, so thin leaves (fir needles) fade below 0.5 in the small mips and a far
##   tree loses most of them; at 0.3 the share of leaf drawn stays about the same at every distance. Edges are
##   smoothed with alpha to coverage (the project uses MSAA).
## - Small props cast no shadow, and small and medium props are not drawn beyond a distance by size
##   (VIEW_RANGES); big ones (trees, carts) stay until the fog hides them.

const SHADOW_KEEP := 3                # shadow stand-in: one card in three...
const SHADOW_GROW := sqrt(3.0) * 0.9  # ...each this much wider (area ~ the cards it stands in for)
const SHADOW_LOD_BIAS := 0.2         # stand-ins drop to coarser LODs 5x sooner: a shadow map can't show the detail
const NO_SHADOW_BELOW_M := 0.6        # longest side under this: no shadow
const VIEW_RANGES := [[0.6, 30.0], [1.6, 60.0]]  # [longest side under (m), not drawn beyond (m)]
const VIEW_MARGIN_M := 4.0            # hysteresis, so a prop at the limit doesn't flicker
const FOLIAGE_ALPHA_CUT := 0.3        # leaf cards: cut-out threshold (see above)


func _post_import(scene: Node) -> Object:
	var source := get_source_file()
	if scene.find_children("*", "CollisionShape3D", true, false).is_empty():
		push_warning("%s: no collision shape was imported" % source)
	var meshes := scene.find_children("*", "MeshInstance3D", true, false)
	var size := _longest_side(scene, meshes)
	var view_end := 0.0
	for r in VIEW_RANGES:
		if size < r[0]:
			view_end = r[1]
			break
	for node in meshes:
		var mesh_instance := node as MeshInstance3D
		# Static props contribute to and receive global illumination (SDFGI).
		mesh_instance.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		if String(mesh_instance.name).ends_with("_foliage"):
			_keep_leaves(mesh_instance.mesh)
		if size < NO_SHADOW_BELOW_M:
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif String(mesh_instance.name).ends_with("_foliage"):
			_add_shadow_stand_in(mesh_instance, _thinned_cards(mesh_instance.mesh))
		else:
			_add_shadow_stand_in(mesh_instance, _welded(mesh_instance.mesh))
	for node in scene.find_children("*", "MeshInstance3D", true, false):  # stand-ins included
		if view_end > 0.0:
			var gi := node as GeometryInstance3D
			gi.visibility_range_end = view_end
			gi.visibility_range_end_margin = VIEW_MARGIN_M
	scene.set_meta("assetgarden_source", source)
	scene.set_meta("assetgarden_view_end_m", view_end)
	return scene


## Leaf-card materials: a lower cut-out threshold and alpha to coverage, so far trees keep their leaves.
func _keep_leaves(mesh: Mesh) -> void:
	for s in mesh.get_surface_count():
		var mat := mesh.surface_get_material(s) as BaseMaterial3D
		if mat != null and mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			mat.alpha_scissor_threshold = FOLIAGE_ALPHA_CUT
			mat.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE


## Longest side of the visible meshes' combined box, metres.
func _longest_side(scene: Node, meshes: Array) -> float:
	var box := AABB()
	var first := true
	for node in meshes:
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var b: AABB = _transform_to(scene, mi) * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return maxf(box.size.x, maxf(box.size.y, box.size.z))


func _transform_to(root: Node, node: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != root:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


## Leaf cards for the shadow stand-in: every SHADOW_KEEP-th card, each grown about its centre. Cards are quads of
## 4 vertices and 6 indices, scattered in random order, so taking every n-th card thins the crown evenly.
## Returns [vertices, indices, uvs] (the uvs cut the leaf shapes out of the shadow), or [] if the mesh is
## not cards as expected.
func _thinned_cards(src: Mesh) -> Array:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var keep := PackedInt32Array()
	for s in src.get_surface_count():
		var arrays := src.surface_get_arrays(s)
		var sv: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var suv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if idx.is_empty() or idx.size() % 6 != 0 or suv.size() != sv.size():
			return []
		for c in range(0, idx.size() / 6, SHADOW_KEEP):
			var tri := idx.slice(c * 6, c * 6 + 6)
			var corners := {}
			for i in tri:
				corners[i] = true
			var centre := Vector3.ZERO
			for i in corners:
				centre += sv[i]
			centre /= corners.size()
			var remap := {}
			for i in corners:
				remap[i] = verts.size()
				verts.append(centre + (sv[i] - centre) * SHADOW_GROW)
				uvs.append(suv[i])
			for i in tri:
				keep.append(remap[i])
	return [verts, keep, uvs]


## All surfaces of a mesh as one, vertices at the same spot (split by texture seams) merged.
## Returns [vertices, indices].
func _welded(src: Mesh) -> Array:
	var verts := PackedVector3Array()
	var out := PackedInt32Array()
	var seen := {}
	for s in src.get_surface_count():
		var arrays := src.surface_get_arrays(s)
		var sv: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			idx = PackedInt32Array(range(sv.size()))
		var remap := PackedInt32Array()
		remap.resize(sv.size())
		for i in sv.size():
			var key := sv[i].snappedf(0.0005)
			if not seen.has(key):
				seen[key] = verts.size()
				verts.append(sv[i])
			remap[i] = seen[key]
		for i in idx:
			out.append(remap[i])
	return [verts, out]


## `geo` ([vertices, indices]) becomes a shadow-only sibling of `visible`, with LODs; `visible` stops casting.
func _add_shadow_stand_in(visible: MeshInstance3D, geo: Array) -> void:
	if geo.is_empty():
		return  # unexpected mesh: leave its shadows as they are
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = geo[0]
	arrays[Mesh.ARRAY_INDEX] = geo[1]
	if geo.size() > 2:
		arrays[Mesh.ARRAY_TEX_UV] = geo[2]
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	im.generate_lods(25.0, 60.0, [])
	var stand_in := MeshInstance3D.new()
	stand_in.name = String(visible.name) + "_shadow"
	stand_in.mesh = im.get_mesh()
	# alpha-cut leaves need their texture for the shadow's holes; solid meshes cast a plain shadow
	if String(visible.name).ends_with("_foliage"):
		stand_in.material_override = _cutout_material(visible.mesh.surface_get_material(0))
	stand_in.transform = visible.transform
	stand_in.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	stand_in.lod_bias = SHADOW_LOD_BIAS
	stand_in.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	visible.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible.add_sibling(stand_in)
	stand_in.owner = visible.owner


## Just enough of a leaf material to cut the leaf shapes out of a shadow: its albedo texture and alpha
## threshold, no normal map (the stand-in has no tangents) and no lighting.
func _cutout_material(src: Material) -> Material:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	if src is BaseMaterial3D:
		m.albedo_texture = (src as BaseMaterial3D).albedo_texture
		m.alpha_scissor_threshold = (src as BaseMaterial3D).alpha_scissor_threshold
	return m
