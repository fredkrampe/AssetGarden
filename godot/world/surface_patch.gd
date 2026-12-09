@tool
extends Node3D
## A rectangle of ground (grass, cobbles, dirt or woods floor), centred on this node. Visual only: the section
## supplies one collision floor for the whole tile. Patches drawn later in the tree sit a hair higher,
## so a road laid over grass wins without z-fighting.
##
## Inside a section with heights (section.gd) the patch drapes over the ground: a vertex every STEP_M, each at
## the ground's height. The tile's base patch has a vertex exactly on every height sample, so it IS the
## ground; roads lie a couple of centimetres above it. `skirt` hangs a strip down from the edges, so no gap
## shows where the tile meets the coarser hills beyond the built world.

enum Kind { GRASS, COBBLES, DIRT, WOODS }

const SHADER := preload("res://world/ground.gdshader")
const STEP_M := 0.5        # vertex spacing when draped: the section's height grid (section.gd GRID_STEP_M)
const DRAPE_LIFT_M := 0.04 # roads over the base: clears the small difference between two grids
const SKIRT_M := 3.0

@export var size := Vector2(4, 4):
	set(v):
		size = v
		_rebuild()
@export var kind: Kind = Kind.COBBLES:
	set(v):
		kind = v
		_rebuild()
@export var layer := 1:  ## stacking order: each layer lifts the patch 1 cm
	set(v):
		layer = v
		_rebuild()
@export var ruts := true:  ## dirt only: two wheel ruts along the patch's length (off for footpaths)
	set(v):
		ruts = v
		_rebuild()
@export var grass_edges := Vector4.ZERO:  ## woods floor only: 1 = fade to grass towards north, east, south, west
	set(v):
		grass_edges = v
		_rebuild()
@export var skirt := false:  ## hang a strip down from the edges (the tile's base patch)
	set(v):
		skirt = v
		_rebuild()

var _mesh: MeshInstance3D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _mesh == null:
		_mesh = MeshInstance3D.new()
		add_child(_mesh, false, Node.INTERNAL_MODE_FRONT)
	var section := _section()
	if section != null and section.heights.size() > 0:
		_mesh.mesh = _draped(section)
		_mesh.position.y = 0.0
	else:
		var plane := PlaneMesh.new()
		plane.size = size
		_mesh.mesh = plane
		_mesh.position.y = 0.005 * layer
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("kind", int(kind))
	mat.set_shader_parameter("patch_width", size.x)
	mat.set_shader_parameter("patch_size", size)
	mat.set_shader_parameter("grass_edges", grass_edges)
	mat.set_shader_parameter("rut_strength", 0.25 if ruts else 0.0)
	if section != null:
		set_lakes(mat, section.lakes)
	_mesh.material_override = mat


## Give a ground material the lakes (x0, z0, x1, z1, level, ... in the world frame), up to four.
static func set_lakes(mat: ShaderMaterial, lakes: PackedFloat32Array) -> void:
	var rects: Array[Vector4] = []
	var levels: Array[float] = []
	for k in range(0, mini(lakes.size(), 20) - 4, 5):
		rects.append(Vector4(lakes[k], lakes[k + 1], lakes[k + 2], lakes[k + 3]))
		levels.append(lakes[k + 4])
	while rects.size() < 4:
		rects.append(Vector4.ZERO)
		levels.append(0.0)
	mat.set_shader_parameter("lake_count", mini(lakes.size() / 5, 4))
	mat.set_shader_parameter("lake_rect", rects)
	mat.set_shader_parameter("lake_level", levels)


## The section this patch lies in (the nearest ancestor with height_at), or null.
func _section() -> Node:
	var n := get_parent()
	while n != null:
		if n.has_method("height_at"):
			return n
		n = n.get_parent()
	return null


## This patch's transform in the section's frame.
func _to_section(section: Node) -> Transform3D:
	var t := transform
	var n := get_parent()
	while n != null and n != section:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _draped(section: Node) -> ArrayMesh:
	var xf := _to_section(section)
	var inv := xf.affine_inverse()
	var nx := maxi(1, ceili(size.x / STEP_M))
	var nz := maxi(1, ceili(size.y / STEP_M))
	var lift := (DRAPE_LIFT_M + 0.01 * layer) if layer > 0 else 0.0  # later layers clear earlier ones
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var whole: bool = (xf.is_equal_approx(Transform3D.IDENTITY) and lift == 0.0
			and nx == section.GRID_N - 1 and nz == section.GRID_N - 1
			and is_equal_approx(size.x, section.TILE_M) and is_equal_approx(size.y, section.TILE_M))
	if whole:  # the tile's base patch: a vertex on every height sample, read straight off the section's grid
		var hs: PackedFloat32Array = section.heights
		var sl: PackedFloat32Array = section.slopes()
		var n_side: int = section.GRID_N
		verts.resize(n_side * n_side)
		normals.resize(n_side * n_side)
		uvs.resize(n_side * n_side)
		for j in n_side:
			for i in n_side:
				var k := j * n_side + i
				verts[k] = Vector3(-size.x / 2.0 + size.x * i / nx, hs[k], -size.y / 2.0 + size.y * j / nz)
				normals[k] = Vector3(sl[2 * k], 1.0, sl[2 * k + 1]).normalized()
				uvs[k] = Vector2(float(i) / nx, float(j) / nz)
	for j in (0 if whole else nz + 1):
		for i in nx + 1:
			var local := Vector3(-size.x / 2.0 + size.x * i / nx, 0.0, -size.y / 2.0 + size.y * j / nz)
			var p := xf * local
			var g: Vector3 = section.ground_at(p.x, p.z)  # height, and the slopes for the normal
			p.y = g.x + lift
			verts.append(inv * p)
			var n := Vector3(g.y, 1.0, g.z).normalized()
			normals.append((inv.basis * n).normalized())
			uvs.append(Vector2(float(i) / nx, float(j) / nz))
	var idx := PackedInt32Array()
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			idx.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])  # clockwise seen from above
	if skirt:
		_add_skirt(verts, normals, uvs, idx, nx, nz)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## A strip SKIRT_M deep under each edge, facing both ways.
func _add_skirt(verts: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array,
		idx: PackedInt32Array, nx: int, nz: int) -> void:
	var rings: Array = []
	for i in nx + 1:
		rings.append(i)                       # north edge, west to east
	for j in range(1, nz + 1):
		rings.append(j * (nx + 1) + nx)       # east edge, north to south
	for i in range(nx - 1, -1, -1):
		rings.append(nz * (nx + 1) + i)       # south edge, east to west
	for j in range(nz - 1, -1, -1):
		rings.append(j * (nx + 1))            # west edge, south to north
	for k in rings.size() - 1:
		var a: int = rings[k]
		var b: int = rings[k + 1]
		var base := verts.size()
		for v in [a, b]:
			verts.append(verts[v])
			verts.append(verts[v] - Vector3(0, SKIRT_M, 0))
			normals.append(normals[v])
			normals.append(normals[v])
			uvs.append(uvs[v])
			uvs.append(uvs[v])
		idx.append_array([base, base + 2, base + 1, base + 2, base + 3, base + 1])
		idx.append_array([base, base + 1, base + 2, base + 2, base + 1, base + 3])
