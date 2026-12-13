@tool
extends Node3D
## A house, cottage or village building, built from its size and style, with collision. Centred on this node,
## sitting on the ground. The front (door side) faces +Z, like the assets; the roof ridge runs along X, so the
## gable ends are the side walls. (The name is from when it stood in for a building kit; this is the kit: the
## builder came from the Gilded World, the countryside styles and roofs are AssetGarden's.)
##
## Styles (LOOKS): plaster (limewashed render, oak lintels, casements), timber (close-studded black-and-white
## framing with braces, leaded lights), stone (honey limestone rubble, dressed quoins and hood moulds, leaded
## lights), brick (Georgian red brick, gauged arches, dentil cornice, sashes, a doorcase with a fanlight) and flint
## (knapped flint with red brick quoins and arches). Roofs (ROOFS): slate, clay tile, stone slate or thatch (thick,
## hipped, with a block ridge); `roofing` picks one, or the style's own (AUTO).
##
## The walls are real: each window and the door is an opening REVEAL_M deep, its glass, frame, sill and head set in
## it, so the walls throw shadows into them. Everything solid is merged into one mesh per material, drawn in a few
## calls; the panes stay meshes of their own, for night_lights.gd. Walls and roofs are the tiling texture sets in
## res://textures/buildings (scripts/building_textures.py), tinted to the house's colours (flat colour with a little
## noise until they are made). Ornaments (assets/facade.yaml: a porch, a wall lantern, a climbing rose, window
## boxes, a pub sign) are hung on the front by style, each left off until it is built.
##
## Floors (storeys) are fitted to the wall height (storeys()): about 3 m each, as many as fit with a ground
## floor at least GROUND_MIN_M and upper floors at least UPPER_MIN_M high, the height shared out between them.
## Each window sits in its floor with HEAD_M clear above its frame (under the floor above, or the eaves), so no
## window ever reaches the roof; a wall too low for a window gets none.

enum Style { PLASTER, TIMBER, STONE, BRICK, FLINT }
enum Roofing { AUTO, SLATE, TILE, STONE_SLATE, THATCH }

const PORCH_SCALE := Vector3(0.85, 0.9, 0.55)  # porch_timber_tiled as hung: width, height, depth
const FLOOR_M := 3.0  # a floor's usual height
const PLINTH_M := 0.55
const WINDOW_H := 1.3  # the glass; its frame is 0.08 more all round...
const FRAME_M := 0.08
const SILL_M := 0.17  # ...and the sill reaches this far below the frame
const HEAD_M := 0.25  # clear wall above a window's frame, under the floor above or the eaves
const SILL_GAP_M := 0.05  # clear wall under an upper window's sill, over the floor line
const WINDOW_Y := 1.55  # a window's middle above its floor, where the floor is high enough
const DOOR_TOP_M := 2.63  # the top of the door's frame
const GROUND_MIN_M := PLINTH_M + SILL_M + WINDOW_H + 2 * FRAME_M + HEAD_M  # the lowest floors a window fits in:
const UPPER_MIN_M := SILL_GAP_M + SILL_M + WINDOW_H + 2 * FRAME_M + HEAD_M  # 2.43 m and 1.93 m
const WINDOW_W := 0.95  # the glass's width
const REVEAL_M := 0.2  # how deep the openings go into the wall
const CORNICE_M := 0.22  # the cornice's height, under the walls' top
const STUD_M := 0.6  # close studding: a post this far apart (timber)
const TEX_DIR := "res://textures/buildings/"

## Each style's look: the wall's texture set, the dressings' (sills, heads, quoins), the window head, the glazing,
## the door, string courses at the floor lines, the cornice, corner quoins, and the roof it has unless `roofing`
## says otherwise.
const LOOKS := {
	Style.PLASTER: {"wall": "plaster", "dress": "timber", "head": "beam", "glazing": "casement", "door": "plank",
		"course": false, "cornice": "none", "roof": Roofing.TILE},
	Style.TIMBER: {"wall": "plaster", "dress": "timber", "head": "none", "glazing": "leaded", "door": "plank",
		"course": false, "cornice": "none", "roof": Roofing.TILE},
	Style.STONE: {"wall": "rubble", "dress": "ashlar", "head": "hood", "glazing": "leaded", "door": "plank",
		"course": false, "cornice": "none", "quoins": true, "roof": Roofing.STONE_SLATE},
	Style.BRICK: {"wall": "brick", "dress": "brick", "head": "arch", "glazing": "sash", "door": "panelled",
		"course": true, "cornice": "dentil", "roof": Roofing.SLATE},
	Style.FLINT: {"wall": "flint", "dress": "brick", "head": "arch", "glazing": "casement", "door": "plank",
		"course": false, "cornice": "none", "quoins": true, "roof": Roofing.TILE},
}
## The dressings' colour when not the wall's own: pale dressed limestone, red brick, dark oak.
const DRESS_COLORS := {"ashlar": Color(0.80, 0.74, 0.60), "brick": Color(0.56, 0.28, 0.20), "timber": Color(0.13, 0.10, 0.08)}
## Each roof: its texture set, its thickness (m, square to the slope), how far it overhangs the walls (the eaves;
## the verge over a gable end is 0.7 of it), and whether its ends are hipped (no gables).
const ROOFS := {
	Roofing.SLATE: {"set": "slate", "thick": 0.12, "over": 0.3, "hip": false},
	Roofing.TILE: {"set": "clay_tile", "thick": 0.14, "over": 0.35, "hip": false},
	Roofing.STONE_SLATE: {"set": "stone_slate", "thick": 0.18, "over": 0.3, "hip": false},
	Roofing.THATCH: {"set": "thatch", "thick": 0.42, "over": 0.55, "hip": true},
}

@export var size := Vector3(8, 6, 8):  ## width (x), wall height (y), depth (z), metres
	set(v):
		size = v
		_rebuild()
@export var style: Style = Style.PLASTER:
	set(v):
		style = v
		_rebuild()
@export var roofing: Roofing = Roofing.AUTO:  ## the roof's covering; AUTO: the style's own (LOOKS)
	set(v):
		roofing = v
		_rebuild()
@export var wall_color := Color(0.82, 0.77, 0.66):
	set(v):
		wall_color = v
		_rebuild()
@export var roof_color := Color(0.45, 0.20, 0.15):
	set(v):
		roof_color = v
		_rebuild()
@export var trim_color := Color(0.25, 0.38, 0.30):  ## the door
	set(v):
		trim_color = v
		_rebuild()
@export var roof_height := 2.5:
	set(v):
		roof_height = v
		_rebuild()
@export_range(-0.5, 0.5) var door_offset := 0.0:  ## where the door sits along the front, as a fraction of the width
	set(v):
		door_offset = v
		_rebuild()
@export var chimney := false:
	set(v):
		chimney = v
		_rebuild()
@export var shop_front := false:  ## big display window and striped awning on the ground floor
	set(v):
		shop_front = v
		_rebuild()
@export var awning_color := Color(0.70, 0.15, 0.12):
	set(v):
		awning_color = v
		_rebuild()

var panes: Array[MeshInstance3D] = []  # the window glass, lit at night by night_lights.gd
var lamps: Array[Node3D] = []  # the wall lanterns hung on it (_ornaments), lit at night by night_lights.gd

var _root: Node3D
var _materials := {}
var _surfaces := {}  # material key -> [SurfaceTool, Material, on the roof]
static var _boxes := {}  # box size -> BoxMesh, shared
static var _tex := {}  # texture set name -> {"albedo", "normal", "rough", "mean": Color, "size_m": float} or {}


func _ready() -> void:
	_rebuild()


## Where smoke leaves the chimney (this house's frame), or Vector3.INF if it has none (smoke.gd): the top of its
## pots.
func chimney_top() -> Vector3:
	return Vector3(size.x * 0.3, roof_height + size.y + 1.55, -size.z * 0.12) if chimney else Vector3.INF


func _look() -> Dictionary:
	return LOOKS[style]


## The roof's covering: `roofing`, or the style's own.
func _roofing() -> Roofing:
	return _look()["roof"] if roofing == Roofing.AUTO else roofing


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _root != null:
		_root.queue_free()
	_root = Node3D.new()
	add_child(_root, false, Node.INTERNAL_MODE_FRONT)
	_materials.clear()
	_surfaces.clear()
	panes.clear()
	lamps.clear()

	var look := _look()
	var w := size.x
	var h := size.y
	var d := size.z
	var levels := storeys(h)
	var columns := _columns(w)

	# the openings in each wall: windows on every floor (none on a shop's ground floor beside its door), the door
	var door_x := door_offset * (w - 2.0)
	var door_s := minf(1.0, (levels[0].y - HEAD_M) / DOOR_TOP_M)  # a low ground floor: a lower door
	var facades := _facades(w, d)
	for k in facades.size():
		var f: Dictionary = facades[k]
		var holes: Array = []
		var cols: Array = columns if k < 2 else [0.0]  # front and back: the columns; gable ends: one window a floor
		for lv in levels.size():
			var y := window_y(levels, lv)
			if is_nan(y):
				continue
			for x in cols:
				if k == 0 and lv == 0 and (shop_front or absf(x - door_x) < 1.4):
					continue
				holes.append({"kind": "window", "u": x, "y": y, "upper": lv > 0})
		if k == 0:
			holes.append({"kind": "door", "u": door_x, "s": door_s})
		f["holes"] = holes
		_wall(f, h)
		for hole in holes:
			if hole["kind"] == "window":
				_window_in(f, hole["u"], hole["y"])
			else:
				_door_in(f, hole["u"], hole["s"])
		_plinth(f, holes)
		if look.get("course", false):
			for lv in range(1, levels.size()):
				_fbox(f, Vector3(f["width"] + 0.1, 0.12, 0.07), 0.0, levels[lv].x - 0.08, 0.035, "dress")
		_cornice(f, h)
		if look.get("quoins", false):
			_quoins(f, h)
		if style == Style.TIMBER:
			_studs(f, h, levels)
	_ornaments(facades, levels, door_x, door_s, columns)
	if style == Style.TIMBER:
		_timber(w, h, d, levels)
	if shop_front:
		_shop_front(door_x, d / 2.0, w, levels[0].y)

	var gables := _roof(w, h, d)
	if chimney:
		var cx := w * 0.3
		var cz := -d * 0.12
		var top := h + roof_height + 1.05
		_add(_box_mesh(Vector3(0.75, roof_height + 1.0, 0.75)), Transform3D(Basis(), Vector3(cx, h + roof_height * 0.5 + 0.5, cz)),
				"stack", true)
		_add(_box_mesh(Vector3(0.9, 0.15, 0.9)), Transform3D(Basis(), Vector3(cx, top, cz)), "stack_cap", true)
		var pot := CylinderMesh.new()
		pot.top_radius = 0.12
		pot.bottom_radius = 0.15
		pot.height = 0.45
		pot.radial_segments = 10
		_add(pot, Transform3D(Basis(), Vector3(cx, top + 0.3, cz)), "pot", true)
	# gable ends: a small window up in the gable (a part of the roof)
	if gables and roof_height > 1.8:
		for x_side in [1.0, -1.0]:
			_gable_window(Vector3(x_side * w / 2.0, h + roof_height * 0.35, 0), 90.0 if x_side > 0 else -90.0)

	_commit()
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y / 2.0
	body.add_child(shape)
	_root.add_child(body)
	for problem in layout_problems():
		push_warning("house %s (walls %.2f m): %s" % [name, h, problem])


# --- the roof ----------------------------------------------------------------------------------------------------

## The roof (ROOFS): two slopes from the eaves up to the ridge along x, with a thickness, and either gable ends
## (the walls' triangles under it, the roof running on over them as a verge) or hipped ends sloping like the sides.
## The top of its slope passes through the walls' top edge raised by its thickness, so its underside rests on the
## walls all round and the overhang hangs past them. A ridge along the top: tiles, or a thatch's block ridge held by
## hazel liggers. Returns whether it has gables (for the small gable windows).
func _roof(w: float, h: float, d: float) -> bool:
	var r: Dictionary = ROOFS[_roofing()]
	var hip: bool = r["hip"]
	var hd := d / 2.0
	var rh := roof_height
	var t: float = r["thick"]
	# the slope k (rise per metre) and the thickness measured upright (tv): the slope passes through (hd, h + tv)
	var tv := t
	var k := 1.0
	for i in 4:
		tv = minf(t * sqrt(1.0 + k * k), rh * 0.4)
		k = (rh - tv) / hd
	var oz: float = r["over"]
	var ox: float = oz if hip else oz * 0.7
	var ez := hd + oz
	var ex := w / 2.0 + ox
	var ey := h + tv - oz * k  # the top of the slope at the eaves' edge
	var top := h + rh
	var rx := maxf(0.0, ex - ez) if hip else ex  # half the ridge's length
	var key := "roof"
	var size_m := _set_size(r["set"])
	var uvs := 1.0 / size_m
	var down := Vector3(0, -tv, 0)
	var faces := []  # the top's faces, each [a, b, c, d] with a-b along the eaves
	for zs in [1.0, -1.0]:
		faces.append([Vector3(-ex, ey, zs * ez), Vector3(ex, ey, zs * ez), Vector3(rx, top, 0), Vector3(-rx, top, 0)])
	if hip:
		for xs in [1.0, -1.0]:
			faces.append([Vector3(xs * ex, ey, -xs * ez), Vector3(xs * ex, ey, xs * ez), Vector3(xs * rx, top, 0),
					Vector3(xs * rx, top, 0)])
	var st := _st(key, true)
	for fc in faces:
		var a: Vector3 = fc[0]
		var b: Vector3 = fc[1]
		var c: Vector3 = fc[2]
		var n := (b - a).cross(c - a).normalized()
		if n.y < 0.0:
			n = -n
		_quad(st, a, b, c, fc[3], n, uvs)
		_quad(st, a + down, b + down, c + down, fc[3] + down, -n, uvs)  # the underside
		_quad(st, a, b, b + down, a + down, Vector3(n.x, 0, n.z).normalized(), uvs)  # the eaves' edge
	if not hip:
		for xs in [1.0, -1.0]:  # the verges: the roof's edge over each gable end, up to the ridge
			for zs in [1.0, -1.0]:
				var a := Vector3(xs * ex, ey, zs * ez)
				var b := Vector3(xs * ex, top, 0)
				_quad(st, a, b, b + down, a + down, Vector3(xs, 0, 0), uvs)
			# the gable end's wall: the triangle under the roof
			var wst := _st("wall", true)
			_quad(wst, Vector3(xs * w / 2.0, h, -hd), Vector3(xs * w / 2.0, h, hd), Vector3(xs * w / 2.0, top - tv, 0),
					Vector3(xs * w / 2.0, top - tv, 0), Vector3(xs, 0, 0))
	if _roofing() == Roofing.THATCH:
		if rx > 0.2:  # a block ridge standing on the top, two liggers along each side of it
			_add(_box_mesh(Vector3(2.0 * rx + 0.3, 0.32, 0.8)), Transform3D(Basis(), Vector3(0, top + 0.06, 0)), "thatch_ridge", true)
			for zs in [1.0, -1.0]:
				for dy in [0.0, 0.12]:
					_add(_box_mesh(Vector3(2.0 * rx + 0.2, 0.035, 0.035)), Transform3D(Basis(), Vector3(0, top + 0.02 + dy, zs * 0.41)),
							"ligger", true)
	elif rx > 0.2:
		_add(_box_mesh(Vector3(2.0 * rx + 0.05, 0.16, 0.24)), Transform3D(Basis(), Vector3(0, top + 0.04, 0)), "ridge", true)
	return not hip


# --- the walls ---------------------------------------------------------------------------------------------------

## The four walls, front first, then back, then the gable ends: where each starts, along it (u), out of it (n).
func _facades(w: float, d: float) -> Array:
	return [
		{"o": Vector3(0, 0, d / 2.0), "u": Vector3.RIGHT, "n": Vector3.BACK, "width": w},
		{"o": Vector3(0, 0, -d / 2.0), "u": Vector3.LEFT, "n": Vector3.FORWARD, "width": w},
		{"o": Vector3(w / 2.0, 0, 0), "u": Vector3.FORWARD, "n": Vector3.RIGHT, "width": d},
		{"o": Vector3(-w / 2.0, 0, 0), "u": Vector3.BACK, "n": Vector3.LEFT, "width": d},
	]


## A point on a wall: `u` along it, `v` up, `out` out of its face (negative: into the wall).
func _fp(f: Dictionary, u: float, v: float, out: float) -> Vector3:
	return f["o"] + f["u"] * u + Vector3.UP * v + f["n"] * out


## A box on a wall, centred at (u, v, out), its x along the wall.
func _fbox(f: Dictionary, s: Vector3, u: float, v: float, out: float, key: String, roof := false) -> void:
	_add(_box_mesh(s), Transform3D(Basis(f["u"], Vector3.UP, f["n"]), _fp(f, u, v, out)), key, roof)


## A box on a wall turned `deg` in the wall's plane (a timber brace).
func _fbox_tilted(f: Dictionary, s: Vector3, u: float, v: float, out: float, deg: float, key: String) -> void:
	var basis := Basis(f["u"], Vector3.UP, f["n"]) * Basis(Vector3.BACK, deg_to_rad(deg))
	_add(_box_mesh(s), Transform3D(basis, _fp(f, u, v, out)), key)


## A hole's rectangle on its wall: [u0, u1, v0, v1].
func _rect(hole: Dictionary) -> Array:
	if hole["kind"] == "door":
		return [hole["u"] - 0.62, hole["u"] + 0.62, 0.0, 2.45 * hole["s"]]
	var hw := WINDOW_W / 2.0 + FRAME_M
	var hh := WINDOW_H / 2.0 + FRAME_M
	return [hole["u"] - hw, hole["u"] + hw, hole["y"] - hh, hole["y"] + hh]


## A wall's face with its openings cut out, and the openings' reveals going REVEAL_M in.
func _wall(f: Dictionary, h: float) -> void:
	var half: float = f["width"] / 2.0
	var rects: Array = f["holes"].map(func(hole): return _rect(hole))
	var vs := [0.0, h]
	for r in rects:
		vs.append(r[2])
		vs.append(r[3])
	vs.sort()
	var st := _st("wall")
	for i in vs.size() - 1:
		var v0: float = vs[i]
		var v1: float = vs[i + 1]
		if v1 - v0 < 0.0005:
			continue
		var cuts: Array = []  # the holes across this band, by where they start
		for r in rects:
			if r[2] <= v0 + 0.0005 and r[3] >= v1 - 0.0005:
				cuts.append([r[0], r[1]])
		cuts.sort_custom(func(a, b): return a[0] < b[0])
		var u := -half
		for c in cuts:
			if c[0] > u + 0.0005:
				_quad(st, _fp(f, u, v0, 0), _fp(f, c[0], v0, 0), _fp(f, c[0], v1, 0), _fp(f, u, v1, 0), f["n"])
			u = maxf(u, c[1])
		if half > u + 0.0005:
			_quad(st, _fp(f, u, v0, 0), _fp(f, half, v0, 0), _fp(f, half, v1, 0), _fp(f, u, v1, 0), f["n"])
	for r in rects:  # the reveals: the opening's sides, head and floor, into the wall
		var u0: float = r[0]
		var u1: float = r[1]
		var v0: float = r[2]
		var v1: float = r[3]
		var R := -REVEAL_M
		_quad(st, _fp(f, u0, v0, 0), _fp(f, u0, v1, 0), _fp(f, u0, v1, R), _fp(f, u0, v0, R), f["u"])
		_quad(st, _fp(f, u1, v0, 0), _fp(f, u1, v0, R), _fp(f, u1, v1, R), _fp(f, u1, v1, 0), -f["u"])
		_quad(st, _fp(f, u0, v1, 0), _fp(f, u1, v1, 0), _fp(f, u1, v1, R), _fp(f, u0, v1, R), Vector3.DOWN)
		if v0 > 0.001:
			_quad(st, _fp(f, u0, v0, 0), _fp(f, u0, v0, R), _fp(f, u1, v0, R), _fp(f, u1, v0, 0), Vector3.UP)


## A window in its opening: the glass and frame set back in the reveal (a sash with glazing bars, a casement, or a
## casement of leaded lights), the sill out under it and the head over it.
func _window_in(f: Dictionary, u: float, y: float) -> void:
	var look := _look()
	var back := -REVEAL_M + 0.06
	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(WINDOW_W, WINDOW_H, 0.04)
	glass.mesh = gm
	glass.transform = Transform3D(Basis(f["u"], Vector3.UP, f["n"]), _fp(f, u, y, back))
	glass.material_override = _mat_glass()
	_root.add_child(glass)
	panes.append(glass)
	var ow := WINDOW_W + 2.0 * FRAME_M
	var oh := WINDOW_H + 2.0 * FRAME_M
	var frame := "dress" if look["glazing"] == "leaded" and look["dress"] == "ashlar" else "sash"  # stone mullions
	_fbox(f, Vector3(ow, FRAME_M, 0.07), u, y + oh / 2.0 - FRAME_M / 2.0, back + 0.02, frame)
	_fbox(f, Vector3(ow, FRAME_M, 0.07), u, y - oh / 2.0 + FRAME_M / 2.0, back + 0.02, frame)
	_fbox(f, Vector3(FRAME_M, oh, 0.07), u - ow / 2.0 + FRAME_M / 2.0, y, back + 0.02, frame)
	_fbox(f, Vector3(FRAME_M, oh, 0.07), u + ow / 2.0 - FRAME_M / 2.0, y, back + 0.02, frame)
	match look["glazing"]:
		"sash":  # two sashes meeting in the middle, six panes each
			_fbox(f, Vector3(WINDOW_W, 0.05, 0.06), u, y, back + 0.03, "sash")
			for x in [-WINDOW_W / 6.0, WINDOW_W / 6.0]:
				_fbox(f, Vector3(0.025, WINDOW_H, 0.03), u + x, y, back + 0.035, "sash")
			for yy in [-WINDOW_H / 4.0, WINDOW_H / 4.0]:
				_fbox(f, Vector3(WINDOW_W, 0.025, 0.03), u, y + yy, back + 0.035, "sash")
		"casement":  # two casements and a top light
			_fbox(f, Vector3(0.06, WINDOW_H, 0.06), u, y, back + 0.03, "sash")
			_fbox(f, Vector3(WINDOW_W, 0.05, 0.05), u, y + WINDOW_H * 0.22, back + 0.03, "sash")
		"leaded":  # a mullion, and small quarries of glass held in lead
			_fbox(f, Vector3(0.08, WINDOW_H, 0.08), u, y, back + 0.03, frame)
			var nx := 3
			for side in [-1.0, 1.0]:
				for i in range(1, nx):
					_fbox(f, Vector3(0.012, WINDOW_H, 0.012), u + side * (0.04 + (WINDOW_W / 2.0 - 0.04) * i / nx), y, back + 0.03,
							"lead")
			var ny := 6
			for i in range(1, ny):
				_fbox(f, Vector3(WINDOW_W, 0.012, 0.012), u, y - WINDOW_H / 2.0 + WINDOW_H * i / ny, back + 0.03, "lead")
	# the sill: from the glass out over the wall's face
	var sill_out := 0.1
	_fbox(f, Vector3(ow + 0.3, 0.08, REVEAL_M + sill_out), u, y - oh / 2.0 - 0.04, (sill_out - REVEAL_M) / 2.0,
			"dress" if look["dress"] != "timber" else "sill")
	_head(f, u, y + oh / 2.0, ow)


## The head over an opening `ow` wide whose top is at `top` (LOOKS "head").
func _head(f: Dictionary, u: float, top: float, ow: float) -> void:
	match _look()["head"]:
		"beam":  # an oak lintel, longer than the opening
			_fbox(f, Vector3(ow + 0.4, 0.16, 0.06), u, top + 0.08, 0.03, "dress")
		"lintel":  # a plain stone lintel
			_fbox(f, Vector3(ow + 0.3, 0.17, 0.05), u, top + 0.085, 0.025, "dress")
		"arch":  # a shallow arch of bricks on end over the opening
			var n := 9
			var span := ow + 0.16
			for i in n:
				var t := (i + 0.5) / n
				var x := -span / 2.0 + span * t
				var rise := 0.1 * (1.0 - pow(2.0 * t - 1.0, 2.0))
				_fbox(f, Vector3(span / n - 0.012, 0.15, 0.03), u + x, top + 0.075 + rise * 0.5, 0.015, "dress")
		"hood":  # a hood mould: a drip over the head and short drops down each side
			_fbox(f, Vector3(ow + 0.34, 0.09, 0.1), u, top + 0.1, 0.05, "dress")
			for side in [-1.0, 1.0]:
				_fbox(f, Vector3(0.09, 0.28, 0.08), u + side * (ow / 2.0 + 0.12), top - 0.04, 0.04, "dress")


## Whether this house gets a porch over its door: a cottage (not a shop, not brick), by its name's hash, once the
## porch asset is built.
func _gets_porch() -> bool:
	return _is_cottage() and absi(hash(String(name))) % 3 != 0 and ResourceLoader.exists("res://assets/porch_timber_tiled.glb")


func _is_cottage() -> bool:
	return style in [Style.PLASTER, Style.TIMBER, Style.STONE, Style.FLINT] and not shop_front


## The front door in its opening: a ledged door of vertical boards under the style's head, or (brick) a panelled
## door with a fanlight in a doorcase of pilasters and a cornice; a step out front, unless a porch stands over it
## (its own brick floor takes the step's place, and the step, wider than the porch, would show at its sides).
func _door_in(f: Dictionary, u: float, s: float) -> void:
	var look := _look()
	var hh := 2.45 * s
	var back := -REVEAL_M + 0.05
	if not _gets_porch():
		_fbox(f, Vector3(1.7, 0.18, 0.55), u, 0.09, 0.27, "step")
	if look["door"] == "plank":
		_fbox(f, Vector3(1.24, hh, 0.06), u, hh / 2.0, back, "trim")
		for i in range(1, 6):  # the joints between the boards
			_fbox(f, Vector3(0.02, hh - 0.04, 0.02), u - 0.62 + 1.24 * i / 6.0, hh / 2.0, back + 0.035, "trim_dark")
		_fbox(f, Vector3(0.07, 0.07, 0.05), u + 0.42, hh * 0.45, back + 0.06, "iron")  # the latch
		_fbox(f, Vector3(0.12, 0.03, 0.03), u + 0.46, hh * 0.45, back + 0.08, "iron")
		_head(f, u, hh, 1.24)
		return
	var leaf_h := hh * 0.8
	_fbox(f, Vector3(1.24, leaf_h, 0.06), u, leaf_h / 2.0, back, "trim")
	for py in [0.28, 0.66]:  # raised panels
		for px in [-0.25, 0.25]:
			_fbox(f, Vector3(0.36, leaf_h * 0.3, 0.03), u + px, leaf_h * py, back + 0.04, "trim_dark")
	_fbox(f, Vector3(0.06, 0.06, 0.06), u + 0.42, leaf_h * 0.48, back + 0.06, "brass")
	_fbox(f, Vector3(1.24, 0.06, 0.08), u, leaf_h + 0.03, back, "sash")
	_fbox(f, Vector3(1.16, hh - leaf_h - 0.06, 0.03), u, leaf_h + 0.06 + (hh - leaf_h - 0.06) / 2.0, back - 0.01, "glass_dark")
	for side in [-1.0, 1.0]:  # the doorcase: pilasters each side and a cornice over the door
		_fbox(f, Vector3(0.16, hh, 0.08), u + side * 0.72, hh / 2.0, 0.04, "doorcase")
	_fbox(f, Vector3(1.75, 0.1, 0.18), u, hh + 0.12, 0.09, "doorcase")
	_fbox(f, Vector3(1.6, 0.12, 0.08), u, hh + 0.03, 0.04, "doorcase")


## The ornaments hung on the front (assets/facade.yaml), by style; any not built yet are left off. Which house gets
## which is fixed by its name, so a house keeps its own.
## - a timber porch over the door of a cottage (plaster, timber, stone or flint, not a shop), two in three;
## - an iron lantern beside the door, lit at night;
## - a climbing rose up the wall on the door's other side (cottages, one in two), where no window is;
## - a box of flowers under each ground-floor window (plaster, timber and brick, one in three);
## - a pub sign on its bracket over the street beside a shop's door (two floors or more).
func _ornaments(facades: Array, levels: Array[Vector2], door_x: float, door_s: float, cols: Array) -> void:
	var front: Dictionary = facades[0]
	var seed := absi(hash(String(name)))
	var side := 1.0 if seed % 2 == 0 else -1.0  # the lantern's side of the door; the rose takes the other
	if shop_front:  # the side away from the shop window (_shop_front puts it left of a door right of centre)
		side = 1.0 if door_x >= 0.0 else -1.0
	var porch: Node3D = null
	if _gets_porch():
		# scaled down: as built it is a deep little hut (1.8 x 2.4 x 1.8 m); this makes it 1.55 m wide and 1 m
		# deep, a hood over the door rather than a room in front of it, and tall enough for its ridge to clear the
		# door's top, which its gable then hides, as far as the room under the eaves allows
		var tall := minf(maxf(PORCH_SCALE.y, (DOOR_TOP_M * door_s + 0.3) / 2.4), (size.y - 0.26) / 2.4)
		var ps := Vector3(PORCH_SCALE.x, tall, PORCH_SCALE.z)
		porch = _hang(front, "porch_timber_tiled", door_x, 0.0, 0.0, false, ps)
	var off := 1.2 if porch != null else 1.05  # the lantern's way from the door: clear of the porch
	# its wall plate is at its -x end, the lantern reaching out along +x: turned so the plate is on the wall
	var lamp := _hang(front, "lantern_wall_iron", door_x + side * off, minf(2.45 * door_s - 0.35, levels[0].y - 0.9), -90.0)
	if lamp != null:
		lamps.append(lamp)
	if _is_cottage() and (seed / 2) % 2 == 0:
		var u := door_x - side * (off + 0.05)
		var clear := true
		for hole in front["holes"]:
			var r := _rect(hole)
			if hole["kind"] == "window" and r[0] < u + 0.5 and r[1] > u - 0.5:
				clear = false
		if clear:
			_hang(front, "rose_climbing_wall", u, 0.0)
	if style in [Style.PLASTER, Style.TIMBER, Style.BRICK] and not shop_front and (seed / 6) % 3 == 0:
		var y := window_y(levels, 0)
		if not is_nan(y):
			for x in cols:
				if absf(x - door_x) >= 1.4:
					_hang(front, "window_box_flowers", x, y - WINDOW_H / 2.0 - FRAME_M - 0.08, 0.0, true)
	# a hanging sign over the street, past the lantern on the side away from the shop window, its post on the wall
	# and its board clear of heads
	var sign_u := door_x + side * 1.9
	if shop_front and levels.size() >= 2 and absf(sign_u) < size.x / 2.0 - 0.4:
		_hang(front, "sign_hanging_pub", sign_u, levels[0].y - 0.5, -90.0)


## An ornament (an asset) on a wall, its bottom at `v` (its top, with `top`), centred at `u`, its back flat against
## the wall's face; null if it is not built or would reach within 0.25 m of the walls' top. The assets face +z, as
## the wall's face does (`turn`, degrees about up, for one that does not: -90 for the lantern and the pub sign,
## whose wall plate and post are at their -x end). Its size comes from its own mesh, times `scale` (in the asset's
## own axes) for one built too big.
func _hang(f: Dictionary, id: String, u: float, v: float, turn := 0.0, top := false, scale := Vector3.ONE) -> Node3D:
	var path := "res://assets/%s.glb" % id
	if not ResourceLoader.exists(path):
		return null
	var node: Node3D = load(path).instantiate()
	var spin := Transform3D(Basis(Vector3.UP, deg_to_rad(turn)) * Basis.from_scale(scale), Vector3.ZERO)
	var box := AABB()
	var first := true
	for m in node.find_children("*", "MeshInstance3D", true, false):
		if not String(m.name).begins_with(id):
			continue  # the asset's own mesh, not its collision or shadow helpers
		var b: AABB = spin * _to_root(node, m) * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if top:
		v -= box.size.y
	if v < 0.0 or v + box.size.y > size.y - 0.25:
		node.free()  # a low wall: no room for it under the eaves
		return null
	# its back (the low z of its mesh) on the wall, its middle at u, its bottom at v
	var lift := Vector3(-(box.position.x + box.size.x / 2.0), -box.position.y, -box.position.z)
	node.transform = Transform3D(Basis(f["u"], Vector3.UP, f["n"]), _fp(f, u, v, 0.0)) * Transform3D(Basis(), lift) * spin
	_root.add_child(node)
	return node


static func _to_root(root: Node, n: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var k: Node = n
	while k != null and k != root:
		if k is Node3D:
			xf = (k as Node3D).transform * xf
		k = k.get_parent()
	return xf


## The plinth: a course of stone along the wall's foot, proud of it, broken by the door.
func _plinth(f: Dictionary, holes: Array) -> void:
	var half: float = f["width"] / 2.0
	var cuts := []
	for hole in holes:
		if hole["kind"] == "door":
			var r := _rect(hole)
			cuts.append([r[0], r[1]])
	cuts.sort_custom(func(a, b): return a[0] < b[0])
	var u := -half - 0.04
	for c in cuts + [[half + 0.04, half + 0.04]]:
		if c[0] - u > 0.01:
			_fbox(f, Vector3(c[0] - u, PLINTH_M, 0.08), (u + c[0]) / 2.0, PLINTH_M / 2.0, 0.0, "plinth")
		u = c[1]


## The cornice along the wall's top, under the eaves (all of it under the walls' top).
func _cornice(f: Dictionary, h: float) -> void:
	var wd: float = f["width"]
	match _look()["cornice"]:
		"dentil":  # a row of small blocks under a projecting course
			_fbox(f, Vector3(wd + 0.2, 0.08, 0.16), 0.0, h - 0.04, 0.08, "dress")
			var n := int(wd / 0.3)
			for i in n:
				_fbox(f, Vector3(0.12, 0.1, 0.08), -wd / 2.0 + wd * (i + 0.5) / n, h - 0.13, 0.04, "dress")


## Long and short blocks up the wall's two corners.
func _quoins(f: Dictionary, h: float) -> void:
	var half: float = f["width"] / 2.0
	for i in range(int((h - 0.8 - CORNICE_M - 0.05) / 0.5) + 1):
		var bw := 0.7 if i % 2 == 0 else 0.4
		for side in [-1.0, 1.0]:
			_fbox(f, Vector3(bw, 0.42, 0.05), side * (half - bw / 2.0), 0.8 + i * 0.5, 0.025, "dress")


## Timber framing: beams at every floor line, under the eaves and over the plinth, and corner posts.
func _timber(w: float, h: float, d: float, levels: Array[Vector2]) -> void:
	for line in _beam_lines(h, levels):
		for z_side in [1.0, -1.0]:
			_add(_box_mesh(Vector3(w + 0.04, 0.22, 0.08)), Transform3D(Basis(), Vector3(0, line, z_side * (d / 2.0 + 0.02))), "dress")
		for x_side in [1.0, -1.0]:
			_add(_box_mesh(Vector3(0.08, 0.22, d + 0.04)), Transform3D(Basis(), Vector3(x_side * (w / 2.0 + 0.02), line, 0)), "dress")
	for x in [-w / 2.0, w / 2.0]:  # corner posts
		for z in [-d / 2.0, d / 2.0]:
			_add(_box_mesh(Vector3(0.24, h, 0.24)), Transform3D(Basis(), Vector3(x, h / 2.0, z)), "dress")


## The heights of the timber beams: over the plinth, at each floor line, just under the eaves.
func _beam_lines(h: float, levels: Array[Vector2]) -> Array:
	var lines := [0.6]
	for lv in levels:
		lines.append(clampf(lv.y, 0.6, h - 0.12))
	return lines


## Close studding on a timber wall: upright posts STUD_M apart between the beams, stopping at the openings (and
## carrying on over and under them), and a curved brace (straight here) in each corner of each floor where no
## opening is.
func _studs(f: Dictionary, h: float, levels: Array[Vector2]) -> void:
	var half: float = f["width"] / 2.0
	var rects: Array = f["holes"].map(func(hole): return _rect(hole))
	var lines := _beam_lines(h, levels)
	var n := int((2.0 * half - 0.3) / STUD_M)
	for i in range(1, n):
		var u := -half + 2.0 * half * i / n
		for j in lines.size() - 1:
			var spans := [[lines[j] + 0.11, lines[j + 1] - 0.11]]
			for r in rects:
				if r[0] - 0.06 < u and r[1] + 0.06 > u:  # the opening is in the stud's way: cut it out of the spans
					var cut := []
					for s in spans:
						if r[3] + 0.08 <= s[0] or r[2] - 0.08 >= s[1]:
							cut.append(s)
							continue
						if r[2] - 0.08 > s[0]:
							cut.append([s[0], r[2] - 0.08])
						if r[3] + 0.08 < s[1]:
							cut.append([r[3] + 0.08, s[1]])
					spans = cut
			for s in spans:
				if s[1] - s[0] > 0.15:
					_fbox(f, Vector3(0.13, s[1] - s[0], 0.06), u, (s[0] + s[1]) / 2.0, 0.03, "dress")
	for j in lines.size() - 1:  # braces from the corner posts
		var v0: float = lines[j] + 0.11
		var v1: float = lines[j + 1] - 0.11
		var rise := v1 - v0
		if rise < 0.8:
			continue
		var run := minf(1.1, half * 0.5)
		for side in [-1.0, 1.0]:
			var u0: float = side * (half - 0.12)
			var u1: float = side * (half - 0.12 - run)
			var blocked := false
			for r in rects:
				if r[0] < maxf(u0, u1) + 0.1 and r[1] > minf(u0, u1) - 0.1 and r[2] < v1 and r[3] > v0:
					blocked = true
			if blocked:
				continue
			var length := sqrt(run * run + rise * rise)
			var deg: float = rad_to_deg(atan2(rise, run)) * (-side)
			_fbox_tilted(f, Vector3(length, 0.13, 0.06), (u0 + u1) / 2.0, (v0 + v1) / 2.0, 0.035, deg, "dress")


## The small window up in a gable, over the walls on the roof's end: a frame and glass on the face.
func _gable_window(at: Vector3, rot_deg: float) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation_degrees.y = rot_deg
	node.set_meta("roof", true)
	_root.add_child(node)
	var ww := WINDOW_W * 0.6
	var wh := WINDOW_H * 0.6
	var frame := MeshInstance3D.new()
	frame.mesh = _box_mesh(Vector3(ww + 2.0 * FRAME_M, wh + 2.0 * FRAME_M, 0.08))
	frame.position = Vector3(0, 0, 0.02)
	frame.material_override = _key_mat("sash")
	node.add_child(frame)
	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(ww, wh, 0.06)
	glass.mesh = gm
	glass.position = Vector3(0, 0, 0.05)
	glass.material_override = _mat_glass()
	node.add_child(glass)
	panes.append(glass)


func _shop_front(door_x: float, front_z: float, width: float, top: float) -> void:
	# one wide display window filling the front on the far side of the door, a sign board above it and a
	# striped awning, all under the ground floor's `top` (made for a 3 m floor: on a lower one all of it comes down
	# with the sign board, which keeps under the floor's top)
	var lift := minf(2.95, top - 0.25) - 2.95
	var lo := -width / 2.0 + 0.5 if door_x >= 0.0 else door_x + 1.0
	var hi := door_x - 1.0 if door_x >= 0.0 else width / 2.0 - 0.5
	var span := maxf(1.5, hi - lo)
	var cx := (lo + hi) / 2.0
	var glass_h := 1.7 + lift  # a lower floor: a lower window, its bottom staying 0.8 m up
	_add(_box_mesh(Vector3(span + 0.3, glass_h + 0.3, 0.12)), Transform3D(Basis(), Vector3(cx, 0.8 + glass_h / 2.0, front_z + 0.04)), "trim")
	_add(_box_mesh(Vector3(span + 0.5, 0.12, 0.25)), Transform3D(Basis(), Vector3(cx, 0.72, front_z + 0.1)), "sill")
	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(span, glass_h, 0.06)
	glass.mesh = gm
	glass.position = Vector3(cx, 0.8 + glass_h / 2.0, front_z + 0.08)
	glass.material_override = _mat_glass()
	_root.add_child(glass)
	panes.append(glass)
	for i in range(1, 3):  # glazing bars
		_add(_box_mesh(Vector3(0.05, glass_h, 0.04)), Transform3D(Basis(), Vector3(cx - span / 2.0 + span * i / 3.0, 0.8 + glass_h / 2.0, front_z + 0.12)), "trim")
	_add(_box_mesh(Vector3(span + 0.4, 0.45, 0.08)), Transform3D(Basis(), Vector3(cx, 2.95 + lift, front_z + 0.06)), "trim")
	_add(_box_mesh(Vector3(span + 0.5, 0.05, 0.1)), Transform3D(Basis(), Vector3(cx, 3.15 + lift, front_z + 0.08)), "brass")  # along the board's top
	var stripes := 6
	var aw := span + 0.6
	for i in stripes:
		var stripe := MeshInstance3D.new()
		stripe.mesh = _box_mesh(Vector3(aw / stripes, 0.04, 1.3))
		stripe.material_override = _mat(awning_color if i % 2 == 0 else Color(0.92, 0.90, 0.84))
		stripe.position = Vector3(cx - aw / 2.0 + aw * (i + 0.5) / stripes, 2.75 + lift, front_z + 0.6)
		stripe.rotation_degrees.x = 22
		_root.add_child(stripe)


## What is out of place: any part of the walls (windows, quoins, beams, the door, a shop front, an ornament) poking
## up over the walls' top onto the roof (only the parts marked "roof" may), a window frame within HEAD_M of its
## floor's top, or a sill below its floor or onto the plinth. Empty for a sound house; _rebuild warns of any, and
## godot/tests/house_windows.gd checks every wall height.
func layout_problems() -> Array[String]:
	var out: Array[String] = []
	for m in _root.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("roof") or m.get_parent().has_meta("roof"):
			continue
		var box: AABB = global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		if box.end.y > size.y + 0.001:
			out.append("a part of the walls reaches %.2f m, over their top" % box.end.y)
	var levels := storeys(size.y)
	for pane in panes:
		var y := to_local(pane.global_position).y
		if y > size.y:
			continue  # the small window up in a gable
		if (pane.mesh as BoxMesh).size.x > WINDOW_W + 0.01:
			continue  # a shop's display window
		var half := (pane.mesh as BoxMesh).size.y / 2.0 + FRAME_M
		var top := y + half
		var bottom := y - half - SILL_M
		var level := -1
		for f in levels.size():
			if y >= levels[f].x and y < levels[f].y:
				level = f
		if level < 0:
			out.append("a window at %.2f m is in no floor" % y)
			continue
		var lv: Vector2 = levels[level]
		if top > minf(lv.y, size.y) - HEAD_M + 0.001:
			out.append("a window on floor %d reaches %.2f m, within %.2f m of the floor's top at %.2f m" % [level,
					top, HEAD_M, lv.y])
		if bottom < (PLINTH_M if level == 0 else lv.x) - 0.001:
			out.append("a window on floor %d comes down to %.2f m, under the floor or onto the plinth" % [level, bottom])
	return out


## The floors of a house whose walls are `wall_h` high, ground floor first: Vector2(its bottom, its top). About
## FLOOR_M each, as many as fit (a ground floor of at least GROUND_MIN_M, upper floors of at least UPPER_MIN_M);
## the height is shared out evenly, the ground floor taking more where an even share would be too low for it.
static func storeys(wall_h: float) -> Array[Vector2]:
	var fit := 1 + maxi(0, floori((wall_h - GROUND_MIN_M) / UPPER_MIN_M + 0.001))
	var n := clampi(roundi(wall_h / FLOOR_M), 1, fit)
	var ground := maxf(wall_h / n, GROUND_MIN_M) if n > 1 else wall_h
	var upper := (wall_h - ground) / (n - 1) if n > 1 else 0.0
	var out: Array[Vector2] = [Vector2(0.0, ground)]
	for i in range(1, n):
		out.append(Vector2(ground + (i - 1) * upper, ground + i * upper))
	return out


## Where the middle of a window on floor `f` of `levels` (storeys()) goes: WINDOW_Y up, or lower where the floor
## is too low for that, so that HEAD_M of wall stays clear above its frame; NAN if no window fits (its sill would
## come down onto the plinth or the floor below).
static func window_y(levels: Array[Vector2], f: int) -> float:
	var lv: Vector2 = levels[f]
	var half := WINDOW_H / 2.0 + FRAME_M
	var y := minf(lv.x + WINDOW_Y, lv.y - HEAD_M - half)
	var lowest := (PLINTH_M if f == 0 else lv.x + SILL_GAP_M) + SILL_M + half
	return y if y >= lowest - 0.001 else NAN


## Window centres across a wall of this width: about one per 2.4 m, at least one.
func _columns(width: float) -> Array:
	var n := maxi(1, int((width - 0.8) / 2.4))
	var out: Array = []
	for i in n:
		out.append(-width / 2.0 + width * (i + 0.5) / n)
	return out


# --- merged meshes -------------------------------------------------------------------------------------------------

func _box_mesh(s: Vector3) -> BoxMesh:
	var key := "%.3f,%.3f,%.3f" % [s.x, s.y, s.z]
	if not _boxes.has(key):
		var b := BoxMesh.new()
		b.size = s
		_boxes[key] = b
	return _boxes[key]


## The SurfaceTool gathering everything drawn with the material `key` (the roof's parts apart from the walls').
func _st(key: String, roof := false) -> SurfaceTool:
	var k := key + ("|roof" if roof else "")
	if not _surfaces.has(k):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surfaces[k] = [st, _key_mat(key), roof]
	return _surfaces[k][0]


func _add(mesh: Mesh, xf: Transform3D, key: String, roof := false) -> void:
	_st(key, roof).append_from(mesh, 0, xf)


## A quad a-b-c-d (d may equal c: a triangle), its face towards `n` (wound for Godot's clockwise front faces,
## whichever way round it is given). With `uv_scale`, UVs in metres along a-b and across it, times the scale (the
## roof's texture follows its slope); without, none (the walls' materials are triplanar).
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, uv_scale := 0.0) -> void:
	var tris := [[a, b, c], [a, c, d]]
	if (b - a).cross(c - a).dot(n) > 0.0:  # counter-clockwise seen from n: reverse
		tris = [[a, c, b], [a, d, c]]
	var along := (b - a).normalized()
	var across := n.cross(along).normalized()
	for t in tris:
		for p in t:
			st.set_normal(n)
			if uv_scale > 0.0:
				st.set_uv(Vector2(p.dot(along), p.dot(across)) * uv_scale)
			st.add_vertex(p)


## Each material's merged mesh, as one MeshInstance (the roof's marked "roof", for layout_problems).
func _commit() -> void:
	for k in _surfaces:
		var entry: Array = _surfaces[k]
		var st: SurfaceTool = entry[0]
		if String(k).begins_with("roof|"):
			st.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = entry[1]
		if entry[2]:
			mi.set_meta("roof", true)
		_root.add_child(mi)


# --- materials -------------------------------------------------------------------------------------------------------

## The material for a part: its texture set and colour by the style (LOOKS) and roof (ROOFS).
func _key_mat(key: String) -> Material:
	var look := _look()
	var dress: String = look["dress"]
	match key:
		"wall":
			return _surface(look["wall"], wall_color)
		"plinth":
			return _surface("ashlar", Color(0.42, 0.40, 0.37))
		"dress":
			if dress == "timber":
				return _mat(DRESS_COLORS["timber"])
			if dress == look["wall"]:
				return _surface(dress, wall_color.lightened(0.12))  # brick heads: the wall's brick, a shade lighter
			return _surface(dress, DRESS_COLORS[dress])
		"sill":
			return _surface("ashlar", Color(0.62, 0.60, 0.56))
		"stack", "stack_cap":
			var stone := style in [Style.STONE]
			var c := Color(0.45, 0.25, 0.2) if not stone else wall_color
			return _surface("rubble" if stone else "brick", c.darkened(0.15) if key == "stack_cap" else c)
		"pot":
			return _mat(Color(0.55, 0.30, 0.2))
		"roof":
			return _surface(ROOFS[_roofing()]["set"], roof_color, true)
		"thatch_ridge":
			return _surface("thatch", roof_color.darkened(0.12))
		"ligger":
			return _mat(Color(0.42, 0.33, 0.2))
		"ridge":
			return _mat(roof_color.darkened(0.3))
		"sash":
			return _mat(Color(0.90, 0.89, 0.84))
		"lead":
			return _mat(Color(0.18, 0.18, 0.19))
		"trim":
			return _mat(trim_color)
		"trim_dark":
			return _mat(trim_color.darkened(0.35))
		"doorcase":
			return _mat(Color(0.92, 0.91, 0.87))
		"brass":
			return _metal(Color(0.78, 0.6, 0.28))
		"iron":
			return _metal(Color(0.12, 0.12, 0.12))
		"step":
			return _surface("ashlar", Color(0.5, 0.48, 0.45))
		"glass_dark":
			return _mat(Color(0.10, 0.13, 0.17))
	return _mat(Color.MAGENTA)


## How many metres a texture set covers (sets.json); 2 m until it is made.
func _set_size(set_name: String) -> float:
	var t := _texture_set(set_name)
	return 2.0 if t.is_empty() else float(t["size_m"])


## A tiling texture set from res://textures/buildings, tinted so its mean colour comes out as `color`; flat colour
## with a little noise where the set is not made yet. Walls are mapped triplanar in world space; a roof (`planar`)
## by its own UVs, along its slope.
func _surface(set_name: String, color: Color, planar := false) -> Material:
	var key := "tex|%s|%s|%s" % [set_name, color.to_html(), planar]
	if _materials.has(key):
		return _materials[key]
	var t := _texture_set(set_name)
	if t.is_empty():
		var rough := set_name in ["ashlar", "rubble", "flint", "brick", "stone_slate", "thatch"]
		_materials[key] = _mat(color, not rough, rough)
		return _materials[key]
	var mat := StandardMaterial3D.new()
	var mean: Color = t["mean"]
	mat.albedo_color = Color(clampf(color.r / maxf(mean.r, 0.02), 0.0, 2.5), clampf(color.g / maxf(mean.g, 0.02), 0.0, 2.5),
			clampf(color.b / maxf(mean.b, 0.02), 0.0, 2.5))
	mat.albedo_texture = t["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = t["normal"]
	mat.roughness_texture = t["rough"]
	mat.roughness = 1.0
	mat.metallic_specular = 0.3
	if not planar:
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_triplanar_sharpness = 8.0
		mat.uv1_scale = Vector3.ONE / float(t["size_m"])
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_materials[key] = mat
	return mat


static func _texture_set(set_name: String) -> Dictionary:
	if _tex.has(set_name):
		return _tex[set_name]
	var out := {}
	var base := TEX_DIR + set_name
	if ResourceLoader.exists(base + "_albedo.png") and ResourceLoader.exists(base + "_normal.png"):
		var info := {}
		var f := FileAccess.open(TEX_DIR + "sets.json", FileAccess.READ)
		if f != null:
			info = JSON.parse_string(f.get_as_text()).get(set_name, {})
		var m: Array = info.get("mean", [0.5, 0.5, 0.5])
		out = {"albedo": load(base + "_albedo.png"), "normal": load(base + "_normal.png"),
			"rough": load(base + "_rough.png") if ResourceLoader.exists(base + "_rough.png") else null,
			"mean": Color(m[0], m[1], m[2]), "size_m": info.get("size_m", 2.0)}
	_tex[set_name] = out
	return out


func _metal(color: Color) -> StandardMaterial3D:
	var key := "metal|%s" % color.to_html()
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.metallic = 0.85
		mat.roughness = 0.35
		_materials[key] = mat
	return _materials[key]


## Window glass: each house's panes share it; night_lights.gd swaps a lit pane's material.
func _mat_glass() -> StandardMaterial3D:
	return _mat(Color(0.10, 0.13, 0.17), false, false, true)


func _mat(color: Color, textured := false, rough_stone := false, glass := false) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [color.to_html(), textured, rough_stone, glass]
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	if glass:
		mat.metallic = 0.6
		mat.roughness = 0.15
	if textured or rough_stone:
		# world-space noise so plaster and stone are not flat colour; stone gets coarser, stronger noise
		var noise := FastNoiseLite.new()
		noise.frequency = 0.08 if rough_stone else 0.25
		noise.fractal_octaves = 4
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.72, 0.72, 0.72) if rough_stone else Color(0.86, 0.86, 0.86))
		ramp.set_color(1, Color(1, 1, 1))
		var tex := NoiseTexture2D.new()
		tex.noise = noise
		tex.color_ramp = ramp
		tex.seamless = true
		tex.width = 256
		tex.height = 256
		mat.albedo_texture = tex
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE * (0.5 if rough_stone else 0.35)
	_materials[key] = mat
	return mat
