extends SceneTree
## Headless check of every imported asset against res://assets/manifest.json.
## Usage: godot --headless --path godot --script res://tools/verify.gd -- --out=<result.json>
## Exit code 0 if every asset passes, 1 otherwise.

const SIZE_TOLERANCE := 0.02
const BASE_TOLERANCE_M := 0.003


func _init() -> void:
	var out_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_path = arg.substr(6)
	var manifest: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json"))
	var results: Array = []
	var all_ok := true
	for entry in manifest:
		var result := _check(entry)
		all_ok = all_ok and result["ok"]
		results.append(result)
		print("VERIFY %s: %s" % [result["id"], "ok" if result["ok"] else "FAIL " + ", ".join(result["errors"])])
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(JSON.stringify(results, "  "))
		f.close()
	quit(0 if all_ok else 1)


func _to_root(node: Node3D, root: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = node
	while n != root and n != null:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	if root is Node3D:
		t = (root as Node3D).transform * t
	return t


func _check(entry: Dictionary) -> Dictionary:
	var id: String = entry["id"]
	var errors: Array = []
	var result := {"id": id, "ok": false, "errors": errors}
	var packed := ResourceLoader.load("res://assets/%s.glb" % id) as PackedScene
	if packed == null:
		errors.append("not imported")
		return result
	var scene := packed.instantiate()

	var bounds := AABB()
	var first := true
	var tris := 0
	var textured := true
	var emission_energy := 0.0
	var meshes := scene.find_children("*", "MeshInstance3D", true, false)
	if scene is MeshInstance3D:
		meshes.append(scene)
	for node in meshes:
		var mi := node as MeshInstance3D
		if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue  # shadow stand-in added on import (import/asset_post_import.gd), not part of the asset's look
		var box := _to_root(mi, scene) * mi.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
		for s in mi.mesh.get_surface_count():
			tris += mi.mesh.surface_get_array_index_len(s) / 3
			var any_mat := mi.mesh.surface_get_material(s)
			var mat := any_mat as BaseMaterial3D
			if any_mat is ShaderMaterial:  # leaf cards, swapped for the wind shader on import
				for k in ["texture_albedo", "texture_normal", "texture_orm"]:
					if (any_mat as ShaderMaterial).get_shader_parameter(k) == null:
						textured = false
			elif mat == null or mat.albedo_texture == null or mat.normal_texture == null \
					or mat.roughness_texture == null or mat.metallic_texture == null:
				textured = false
			if mat != null and mat.emission_enabled and mat.emission_texture != null:
				emission_energy = maxf(emission_energy, mat.emission_energy_multiplier)
	var shapes := scene.find_children("*", "CollisionShape3D", true, false)
	var convex := 0
	for node in shapes:
		var shape := (node as CollisionShape3D).shape
		if shape is ConvexPolygonShape3D and (shape as ConvexPolygonShape3D).points.size() >= 4:
			convex += 1
	var bodies := scene.find_children("*", "StaticBody3D", true, false)

	var longest: float = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	var size_m: float = entry["size_m"]
	if meshes.is_empty():
		errors.append("no visible mesh")
	if absf(longest - size_m) > size_m * SIZE_TOLERANCE:
		errors.append("size %.3f m, manifest %.3f m" % [longest, size_m])
	if absf(bounds.position.y) > BASE_TOLERANCE_M:
		errors.append("base is %.4f m off the ground" % bounds.position.y)
	if bodies.is_empty() or convex == 0:
		errors.append("no convex collision body")
	if not textured:
		errors.append("material is missing a PBR texture")

	result["tris"] = tris
	result["size_m"] = {"x": snappedf(bounds.size.x, 0.001), "y_up": snappedf(bounds.size.y, 0.001), "z": snappedf(bounds.size.z, 0.001)}
	result["base_y_m"] = snappedf(bounds.position.y, 0.0001)
	result["collision_shapes"] = convex
	result["static_bodies"] = bodies.size()
	result["emission_energy"] = emission_energy  # 0 = no emissive texture on the material
	result["ok"] = errors.is_empty()
	scene.free()
	return result
