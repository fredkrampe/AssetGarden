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
## - Leaf cards sway in the wind: their glTF material is swapped for res://world/foliage.gdshader with the same
##   textures and settings, and their shadow stand-in's for foliage_shadow.gdshader, so the shade moves too.
##   How far and how fast a plant sways goes by its height (sway_settings); see world/wind.gdshaderinc.
## - Small props cast no shadow, and small and medium props are not drawn beyond a distance by size
##   (VIEW_RANGES); big ones (trees, carts) stay until the fog hides them.

const SHADOW_KEEP := 3                # shadow stand-in: one card in three...
const SHADOW_GROW := sqrt(3.0) * 0.9  # ...each this much wider (area ~ the cards it stands in for)
const SHADOW_LOD_BIAS := 0.2         # stand-ins drop to coarser LODs 5x sooner: a shadow map can't show the detail
const NO_SHADOW_BELOW_M := 0.6        # longest side under this: no shadow
const VIEW_RANGES := [[0.6, 30.0], [1.6, 60.0]]  # [longest side under (m), not drawn beyond (m)]
const VIEW_MARGIN_M := 4.0            # hysteresis, so a prop at the limit doesn't flicker
const FOLIAGE_ALPHA_CUT := 0.3        # leaf cards: cut-out threshold (see above)
const FOLIAGE_SHADER := preload("res://world/foliage.gdshader")
const FOLIAGE_SHADOW_SHADER := preload("res://world/foliage_shadow.gdshader")
const ROCK_SHADER := preload("res://world/rock.gdshader")
## Leaf cards through the seasons (world/season.gdshaderinc leaf_kind): broadleaf (0, the default) turn and
## drop their leaves; these keep theirs (1), dry like grass (2) or flower and wither (3).
const LEAF_KINDS := {"tree_fir_01": 1, "tree_fir_02": 1, "hedge_01": 1, "grass_tuft_01": 2, "grass_tuft_02": 2,
		"reeds_01": 2, "flowers_clover_01": 3, "flowers_daisy_01": 3, "flowers_foxglove_01": 3,
		"flowers_meadow_01": 3, "flowers_parsley_01": 3, "flowers_poppy_01": 3, "flowers_wild_01": 3,
		"planter_flower": 3}
## ...and the broadleaves' autumn colour (season.gdshaderinc autumn_hue: 0 gold .. 1 brown; default 0.5).
const AUTUMN_HUES := {"tree_birch_01": 0.05, "tree_birch_02": 0.1, "tree_oak_01": 0.55, "tree_oak_02": 0.62,
		"tree_oak_ancient": 0.75, "bush_01": 0.6, "bush_02": 0.4, "shrub_01": 0.3, "fern_01": 0.9}
## ...and spring blossom (season.gdshaderinc blossom, blossom_color): how thick, and its colour.
const BLOSSOM := {"hedge_01": [0.9, Color(1.0, 0.97, 0.93)], "bush_01": [0.7, Color(1.0, 0.97, 0.95)],
		"bush_02": [0.7, Color(1.0, 0.80, 0.87)], "shrub_01": [0.6, Color(0.98, 0.78, 0.86)]}
## Natural stone: its glTF materials become res://world/rock.gdshader (moss on top, lichen, wet in rain),
## with how mossy each is. Dressed stone (bridges, wells) keeps its own material.
const ROCKS := {"boulder_01": 0.6, "boulder_02": 0.6, "boulder_03": 0.6, "stones_01": 0.5, "dolmen": 0.6,
		"runestone": 0.45, "stepping_stone_01": 0.35, "wall_stone_01": 0.4}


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
		if mesh_instance.skin != null:
			# Rigged and animated (ag rig): it moves, so it lights dynamically and casts its own shadow (a
			# stand-in made from the rest pose would not follow the animation).
			mesh_instance.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			continue
		# Static props contribute to and receive global illumination (SDFGI).
		mesh_instance.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		var rock_id := source.get_file().get_basename()
		if ROCKS.has(rock_id) and not String(mesh_instance.name).ends_with("_foliage"):
			_rock_materials(mesh_instance.mesh, ROCKS[rock_id])
		if String(mesh_instance.name).ends_with("_foliage"):
			_foliage_materials(mesh_instance.mesh, (_transform_to(scene, mesh_instance) * mesh_instance.mesh.get_aabb()).end.y,
					source.get_file().get_basename())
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


## Leaf-card materials become the swaying foliage shader (see the top), with a lower cut-out threshold and
## alpha to coverage, so far trees keep their leaves. `top_m`: the plant's top above its base; `id`: the asset's
## (LEAF_KINDS, AUTUMN_HUES).
func _foliage_materials(mesh: Mesh, top_m: float, id: String) -> void:
	for s in mesh.get_surface_count():
		var src := mesh.surface_get_material(s) as BaseMaterial3D
		if src == null or src.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			continue
		var m := ShaderMaterial.new()
		m.shader = FOLIAGE_SHADER
		m.resource_name = src.resource_name
		m.set_shader_parameter("texture_albedo", src.albedo_texture)
		m.set_shader_parameter("albedo_color", src.albedo_color)
		m.set_shader_parameter("alpha_scissor_threshold", FOLIAGE_ALPHA_CUT)
		m.set_shader_parameter("alpha_antialiasing_edge", src.alpha_antialiasing_edge)
		m.set_shader_parameter("texture_orm", src.roughness_texture)
		m.set_shader_parameter("roughness_channel", _channel(src.roughness_texture_channel))
		m.set_shader_parameter("metallic_channel", _channel(src.metallic_texture_channel))
		m.set_shader_parameter("roughness", src.roughness)
		m.set_shader_parameter("metallic", src.metallic)
		m.set_shader_parameter("specular", src.metallic_specular)
		m.set_shader_parameter("texture_normal", src.normal_texture if src.normal_enabled else null)
		m.set_shader_parameter("normal_scale", src.normal_scale)
		_set_sway(m, top_m)
		m.set_shader_parameter("leaf_kind", LEAF_KINDS.get(id, 0))
		m.set_shader_parameter("autumn_hue", AUTUMN_HUES.get(id, 0.5))
		if BLOSSOM.has(id):
			m.set_shader_parameter("blossom", BLOSSOM[id][0])
			m.set_shader_parameter("blossom_color", BLOSSOM[id][1])
		mesh.surface_set_material(s, m)


## Stone materials become the mossy rock shader (see ROCKS), with the same textures and settings.
func _rock_materials(mesh: Mesh, moss: float) -> void:
	for s in mesh.get_surface_count():
		var src := mesh.surface_get_material(s) as BaseMaterial3D
		if src == null:
			continue
		var m := ShaderMaterial.new()
		m.shader = ROCK_SHADER
		m.resource_name = src.resource_name
		m.set_shader_parameter("texture_albedo", src.albedo_texture)
		m.set_shader_parameter("albedo_color", src.albedo_color)
		m.set_shader_parameter("texture_orm", src.roughness_texture)
		m.set_shader_parameter("roughness_channel", _channel(src.roughness_texture_channel))
		m.set_shader_parameter("metallic_channel", _channel(src.metallic_texture_channel))
		m.set_shader_parameter("roughness", src.roughness)
		m.set_shader_parameter("metallic", src.metallic)
		m.set_shader_parameter("specular", src.metallic_specular)
		m.set_shader_parameter("texture_normal", src.normal_texture if src.normal_enabled else null)
		m.set_shader_parameter("normal_scale", src.normal_scale)
		m.set_shader_parameter("moss", moss)
		if src.emission_enabled:
			m.set_shader_parameter("emission", src.emission)
			m.set_shader_parameter("texture_emission", src.emission_texture)
			m.set_shader_parameter("emission_energy", src.emission_energy_multiplier)
			m.set_shader_parameter("emission_multiply", src.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY)
		mesh.surface_set_material(s, m)


## How a plant `top_m` tall sways: taller ones further but slower, and their leaves flutter more.
static func sway_settings(top_m: float) -> Dictionary:
	var h := maxf(top_m, 0.1)
	return {
		"sway_top_m": h,
		"sway_m": 0.07 * sqrt(h),
		"sway_hz": clampf(0.9 / sqrt(h), 0.25, 1.6),
		"flutter_m": clampf(0.012 * sqrt(h), 0.004, 0.03),
	}


func _set_sway(m: ShaderMaterial, top_m: float) -> void:
	var sway := sway_settings(top_m)
	for k in sway:
		m.set_shader_parameter(k, sway[k])


func _channel(c: int) -> Vector4:
	var v := Vector4.ZERO
	v[clampi(c, 0, 3)] = 1.0  # BaseMaterial3D.TEXTURE_CHANNEL_RED .. ALPHA
	return v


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
		stand_in.material_override = _cutout_material(visible.mesh.surface_get_material(0) as ShaderMaterial)
	stand_in.transform = visible.transform
	stand_in.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	stand_in.lod_bias = SHADOW_LOD_BIAS
	stand_in.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	visible.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible.add_sibling(stand_in)
	stand_in.owner = visible.owner


## Just enough of a leaf material to cut the leaf shapes out of a shadow: its albedo texture and alpha
## threshold, no normal map (the stand-in has no tangents) and no lighting, swaying like the leaves.
func _cutout_material(src: ShaderMaterial) -> Material:
	var m := ShaderMaterial.new()
	m.shader = FOLIAGE_SHADOW_SHADER
	if src != null:
		for k in ["texture_albedo", "alpha_scissor_threshold", "sway_top_m", "sway_m", "sway_hz", "flutter_m",
				"leaf_kind", "autumn_hue"]:
			m.set_shader_parameter(k, src.get_shader_parameter(k))
	return m
