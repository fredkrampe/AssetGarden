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
##   WalkPath    Path3D: the main walk, from one connector to another (screenshots and benches follow it)
##   Walks       Path3D pieces the auto-walker follows: every walk path cut at its junctions (sections.py
##               walk_pieces), so it can choose its way where they meet
##
## `heights` is the ground: one height every GRID_STEP_M, GRID_N x GRID_N, row by row from the north edge, west to east
## (assetgarden/terrain.py). Ground patches drape over it and the collision floor is made from it. Empty: flat.

const TILE_M := 48.0
const EDGE_TOLERANCE := 0.05
const GRID_STEP_M := 0.5  # spacing of the height samples (assetgarden/terrain.py GRID_STEP_M)
const GRID_N := 97  # height samples along each side (both edges included)

@export var section_name := ""
@export var theme := ""  ## main asset group(s) it draws on, e.g. "street, market"
@export var heights := PackedFloat32Array()  ## the ground, see above
@export var lakes := PackedFloat32Array()  ## lakes reaching into the tile: x0, z0, x1, z1, level per lake (world frame)


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	# One collision floor for the whole tile, made from the same heights; ground patches are visual only.
	var body := StaticBody3D.new()
	body.name = "Floor"
	var shape := CollisionShape3D.new()
	if heights.size() == GRID_N * GRID_N:
		# A height map's samples are 1 unit apart, centred on the shape: scale it down to the grid (uniformly,
		# so the heights are scaled up to match).
		var hm := HeightMapShape3D.new()
		hm.map_width = GRID_N
		hm.map_depth = GRID_N
		var data := heights.duplicate()
		for k in data.size():
			data[k] /= GRID_STEP_M
		hm.map_data = data
		shape.shape = hm
		shape.scale = Vector3.ONE * GRID_STEP_M
	else:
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


## Ground height at (x, z) in the section's frame: bilinear between the grid samples, which is how the ground
## mesh and the collision floor are shaped too. 0 where there are no heights.
func height_at(x: float, z: float) -> float:
	if heights.size() != GRID_N * GRID_N:
		return 0.0
	var gx := clampf((x + TILE_M / 2.0) / GRID_STEP_M, 0.0, GRID_N - 1.0)
	var gz := clampf((z + TILE_M / 2.0) / GRID_STEP_M, 0.0, GRID_N - 1.0)
	var i := mini(int(gx), GRID_N - 2)
	var j := mini(int(gz), GRID_N - 2)
	var fx := gx - i
	var fz := gz - j
	var a := heights[j * GRID_N + i]
	var b := heights[j * GRID_N + i + 1]
	var c := heights[(j + 1) * GRID_N + i]
	var d := heights[(j + 1) * GRID_N + i + 1]
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fz)


## Ground height and slope at (x, z) in one call (draping a patch asks this at every vertex, tens of thousands
## of times a section): Vector3(height_at(x, z), height_at(x - 0.5, z) - height_at(x + 0.5, z),
## height_at(x, z - 0.5) - height_at(x, z + 0.5)), so the ground's normal is Vector3(r.y, 1, r.z).normalized().
## The slopes are exact: the ground is bilinear on the GRID_STEP_M grid, so a difference across one step is
## bilinear too, between the differences at the samples (_slopes, worked out once).
func ground_at(x: float, z: float) -> Vector3:
	if heights.size() != GRID_N * GRID_N:
		return Vector3.ZERO
	if absf(x) > TILE_M / 2.0 or absf(z) > TILE_M / 2.0:  # off the tile (a skirt, a road's end): the long way
		return Vector3(height_at(x, z), height_at(x - 0.5, z) - height_at(x + 0.5, z),
				height_at(x, z - 0.5) - height_at(x, z + 0.5))
	if _slopes.is_empty():
		_make_slopes()
	var gx := clampf((x + TILE_M / 2.0) / GRID_STEP_M, 0.0, GRID_N - 1.0)
	var gz := clampf((z + TILE_M / 2.0) / GRID_STEP_M, 0.0, GRID_N - 1.0)
	var i := mini(int(gx), GRID_N - 2)
	var j := mini(int(gz), GRID_N - 2)
	var fx := gx - i
	var fz := gz - j
	var k := j * GRID_N + i
	var h := lerpf(lerpf(heights[k], heights[k + 1], fx), lerpf(heights[k + GRID_N], heights[k + GRID_N + 1], fx), fz)
	var sx := lerpf(lerpf(_slopes[2 * k], _slopes[2 * k + 2], fx),
			lerpf(_slopes[2 * (k + GRID_N)], _slopes[2 * (k + GRID_N) + 2], fx), fz)
	var sz := lerpf(lerpf(_slopes[2 * k + 1], _slopes[2 * k + 3], fx),
			lerpf(_slopes[2 * (k + GRID_N) + 1], _slopes[2 * (k + GRID_N) + 3], fx), fz)
	return Vector3(h, sx, sz)


var _slopes := PackedFloat32Array()  # per height sample: the x and z differences ground_at gives there


## The slopes at every height sample, x and z interleaved (see ground_at); empty where there are no heights.
func slopes() -> PackedFloat32Array:
	if _slopes.is_empty() and heights.size() == GRID_N * GRID_N:
		_make_slopes()
	return _slopes


func _make_slopes() -> void:
	_slopes.resize(GRID_N * GRID_N * 2)
	var last := GRID_N - 1
	for j in GRID_N:
		var up := maxi(j - 1, 0) * GRID_N  # half a metre north and south: the next sample (the edge holds)
		var down := mini(j + 1, last) * GRID_N
		var row := j * GRID_N
		for i in GRID_N:
			var k := row + i
			_slopes[2 * k] = heights[row + maxi(i - 1, 0)] - heights[row + mini(i + 1, last)]
			_slopes[2 * k + 1] = heights[up + i] - heights[down + i]


func walk_path() -> Path3D:
	return get_node_or_null("WalkPath") as Path3D


## The walk paths in pieces (Walks), or just WalkPath in a scene built before there were pieces.
func walk_pieces() -> Array[Path3D]:
	var out: Array[Path3D] = []
	var walks := get_node_or_null("Walks")
	if walks != null:
		for c in walks.get_children():
			if c is Path3D and c.curve != null and c.curve.point_count >= 2:
				out.append(c)
	if out.is_empty() and walk_path() != null:
		out.append(walk_path())
	return out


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
