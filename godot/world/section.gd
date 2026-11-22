@tool
extends Node3D
## Root of a world section: one square tile (TILE_M x TILE_M, centred on this node) that joins its neighbours
## through connectors on its edges. See docs/sections.md for the conventions.
##
## Expected children:
##   Ground      surface patches (res://world/surface_patch.gd), grass first, then roads on top
##   Buildings   house placeholders and, later, building-kit pieces
##   Props       instanced asset GLBs (res://assets/<id>.glb), each turned to face where it is seen from
##   Connectors  Marker3D per road or path leaving the tile, placed ON the tile edge at the path's centre line,
##               with metadata `width` (metres) and `kind` ("road", "path", ...)
##   WalkPath    Path3D the auto-walker follows, from one connector to another

const TILE_M := 48.0
const EDGE_TOLERANCE := 0.05

@export var section_name := ""
@export var theme := ""  ## main asset group(s) it draws on, e.g. "street, market"


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	# One collision floor for the whole tile; ground patches are visual only.
	var body := StaticBody3D.new()
	body.name = "Floor"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(TILE_M, 1.0, TILE_M)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	add_child(body)
	for problem in check():
		push_warning("section %s: %s" % [section_name, problem])


## Connectors as dictionaries: name, edge (north -z, south +z, east +x, west -x), offset along the edge
## (x for north/south, z for east/west, in the section's own frame), width, kind, and global position.
func connectors() -> Array:
	var out: Array = []
	var holder := get_node_or_null("Connectors")
	if holder == null:
		return out
	var half := TILE_M / 2.0
	for m in holder.get_children():
		if not m is Marker3D:
			continue
		var p: Vector3 = m.position
		var edge := ""
		var offset := 0.0
		if absf(p.z + half) <= EDGE_TOLERANCE:
			edge = "north"
			offset = p.x
		elif absf(p.z - half) <= EDGE_TOLERANCE:
			edge = "south"
			offset = p.x
		elif absf(p.x - half) <= EDGE_TOLERANCE:
			edge = "east"
			offset = p.z
		elif absf(p.x + half) <= EDGE_TOLERANCE:
			edge = "west"
			offset = p.z
		out.append({"name": m.name, "edge": edge, "offset": offset, "width": float(m.get_meta("width", 0.0)),
				"kind": String(m.get_meta("kind", "")), "global": m.global_position})
	return out


func walk_path() -> Path3D:
	return get_node_or_null("WalkPath") as Path3D


## Problems with this section on its own (connectors off the edge, missing width, no walk path).
func check() -> Array:
	var problems: Array = []
	if section_name == "":
		problems.append("section_name is empty")
	for c in connectors():
		if c["edge"] == "":
			problems.append("connector %s is not on the tile edge (must be at +-%.0f m)" % [c["name"], TILE_M / 2.0])
		if c["width"] <= 0.0:
			problems.append("connector %s has no `width` metadata" % c["name"])
	var path := walk_path()
	if path == null or path.curve == null or path.curve.point_count < 2:
		problems.append("no WalkPath with at least two points")
	return problems
