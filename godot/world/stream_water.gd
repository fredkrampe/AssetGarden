@tool
extends Node3D
## The water of a stream where it crosses a section (built by `ag world`, assetgarden/sections.py build_tscn): a
## ribbon along `points` (x, water level, z in the section's frame, from the source downstream), `half_width`
## either side. It reaches out under the banks, which hide its edges. Drawn with the lake water shader, its
## ripples carried downstream (`flow`). The bed and banks are cut into the ground by assetgarden/terrain.py.

const WATER := preload("res://world/water.gdshader")
const FLOW_M_S := 0.35  # how fast the ripples run downstream

@export var points := PackedVector3Array():
	set(v):
		points = v
		_rebuild()
@export var half_width := 1.5:
	set(v):
		half_width = v
		_rebuild()

var _mesh: MeshInstance3D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree() or points.size() < 2:
		return
	if _mesh == null:
		_mesh = MeshInstance3D.new()
		_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = WATER
		mat.set_shader_parameter("flow", FLOW_M_S)
		mat.set_shader_parameter("murk", 3.0)  # shallow: darker sooner, or it shows mostly the bed
		mat.set_shader_parameter("edge_m", 0.015)  # a thin pale line, not most of the surface
		mat.set_shader_parameter("feather_m", 0.05)  # a soft shore line, not the ground grid's zigzag
		_mesh.material_override = mat
		add_child(_mesh, false, Node.INTERNAL_MODE_FRONT)
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	var idx := PackedInt32Array()
	var along := 0.0
	for k in points.size():
		var a := points[maxi(k - 1, 0)]
		var b := points[mini(k + 1, points.size() - 1)]
		var dir := Vector2(b.x - a.x, b.z - a.z).normalized()
		var side := Vector3(-dir.y, 0.0, dir.x) * half_width
		if k > 0:
			along += Vector2(points[k].x - points[k - 1].x, points[k].z - points[k - 1].z).length()
		verts.append_array([points[k] - side, points[k] + side])
		# UV: across the stream in metres from its middle, and metres downstream
		uvs.append_array([Vector2(-half_width, along), Vector2(half_width, along)])
		normals.append_array([Vector3.UP, Vector3.UP])
		if k > 0:
			var i := 2 * k
			idx.append_array([i - 2, i - 1, i, i - 1, i + 1, i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mesh.mesh = mesh
