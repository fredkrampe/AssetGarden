@tool
extends Node3D
## A flat rectangle of ground (grass, cobbles, dirt or woods floor), centred on this node. Visual only: the section
## supplies one collision floor for the whole tile. Patches drawn later in the tree sit a hair higher,
## so a road laid over grass wins without z-fighting.

enum Kind { GRASS, COBBLES, DIRT, WOODS }

const SHADER := preload("res://world/ground.gdshader")

@export var size := Vector2(4, 4):
	set(v):
		size = v
		_rebuild()
@export var kind: Kind = Kind.COBBLES:
	set(v):
		kind = v
		_rebuild()
@export var layer := 1:  ## stacking order: each layer lifts the patch 5 mm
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

var _mesh: MeshInstance3D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _mesh == null:
		_mesh = MeshInstance3D.new()
		add_child(_mesh, false, Node.INTERNAL_MODE_FRONT)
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
	_mesh.material_override = mat
