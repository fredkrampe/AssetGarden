@tool
extends Node3D
## Ground cover for a section: thousands of small plants drawn as MultiMeshes. `ag world` fills in `assets`
## (one PackedScene per cover asset) and `points` (for each asset: x, z, turn in degrees, scale, lift above the
## ground (water lilies float at the surface), repeated),
## scattered by assetgarden/cover.py; see docs/sections.md.
##
## Plants made of parts are drawn as their leaf cards only (see _add_asset).
##
## The tile is cut into CHUNK_M squares, one MultiMeshInstance3D per chunk and mesh, so the renderer can cull
## and fade out the chunks that are behind the camera or far away (the asset's own view range, set on import,
## plus the chunk's half-diagonal, since the range is measured to the chunk's centre).

const CHUNK_M := 12.0
const TILE_M := 48.0
const STRIDE := 5  # floats per instance in `points`

@export var assets: Array = []
@export var points: Array = []


func _ready() -> void:
	for child in get_children(true):
		child.queue_free()
	for i in mini(assets.size(), points.size()):
		var packed := assets[i] as PackedScene
		if packed != null:
			_add_asset(packed, points[i])


func _add_asset(packed: PackedScene, pts: PackedFloat32Array) -> void:
	var scene := packed.instantiate()
	var meshes := scene.find_children("*", "MeshInstance3D", true, false)
	if scene is MeshInstance3D:
		meshes.append(scene)
	# A plant built from parts (a soil clump plus leaf cards) is drawn as its cards alone: the clump costs most
	# of its triangles and is hidden in the blades and the litter anyway.
	var cards := meshes.filter(func(m): return String(m.name).ends_with("_foliage"))
	if not cards.is_empty():
		meshes = cards
	# instances grouped by chunk
	var chunks := {}
	for k in range(0, pts.size() - 4, STRIDE):
		var key := Vector2i(floori((pts[k] + TILE_M / 2.0) / CHUNK_M), floori((pts[k + 1] + TILE_M / 2.0) / CHUNK_M))
		if not chunks.has(key):
			chunks[key] = []
		chunks[key].append(k)
	var half_diag := CHUNK_M * sqrt(2.0) / 2.0
	for node in meshes:
		var mi := node as MeshInstance3D
		if mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue  # shadow stand-ins: cover is too small to cast shadows
		var local := _to_root(mi, scene)
		for key in chunks:
			var centre := Vector3((key.x + 0.5) * CHUNK_M - TILE_M / 2.0, 0.0, (key.y + 0.5) * CHUNK_M - TILE_M / 2.0)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mi.mesh
			mm.instance_count = chunks[key].size()
			var n := 0
			for k in chunks[key]:
				var s: float = pts[k + 3]
				var basis := Basis(Vector3.UP, deg_to_rad(pts[k + 2])).scaled(Vector3(s, s, s))
				var ground := _height(pts[k], pts[k + 1]) + pts[k + 4]
				var at := Transform3D(basis, Vector3(pts[k], ground, pts[k + 1]) - centre)
				mm.set_instance_transform(n, at * local)
				n += 1
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "%s_%s_%d_%d" % [scene.name, mi.name, key.x, key.y]
			mmi.multimesh = mm
			mmi.position = centre
			mmi.material_override = mi.material_override
			mmi.cast_shadow = mi.cast_shadow
			mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			if mi.visibility_range_end > 0.0:
				mmi.visibility_range_end = mi.visibility_range_end + half_diag
				mmi.visibility_range_end_margin = mi.visibility_range_end_margin
			add_child(mmi, false, Node.INTERNAL_MODE_FRONT)
	scene.free()


## Ground height under (x, z), from the section this cover belongs to (flat if it has no heights).
func _height(x: float, z: float) -> float:
	var section := get_parent()
	return section.height_at(x, z) if section != null and section.has_method("height_at") else 0.0


func _to_root(node: Node3D, root: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != root:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t
