@tool
extends Node3D
## Stand-in house until the modular building kit exists, built from primitives with collision.
## Centred on this node, sitting on the ground. The front (door side) faces +Z, like the assets; the roof
## ridge runs along X, so the gable ends are the side walls.
##
## Styles: plaster (textured render), timber (half-timbered: dark beams over light infill), stone (with
## lighter corner quoins). Windows are framed, with sills and shutters in the trim colour, spaced to fit the
## width, on every floor of the front and back and one per floor on each gable end.
##
## Floors (storeys) are fitted to the wall height (storeys()): about 3 m each, as many as fit with a ground
## floor at least GROUND_MIN_M and upper floors at least UPPER_MIN_M high, the height shared out between them.
## Each window sits in its floor with HEAD_M clear above its frame (under the floor above, or the eaves), so no
## window ever reaches the roof; a wall too low for a window gets none.

enum Style { PLASTER, TIMBER, STONE }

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

@export var size := Vector3(8, 6, 8):  ## width (x), wall height (y), depth (z), metres
	set(v):
		size = v
		_rebuild()
@export var style: Style = Style.PLASTER:
	set(v):
		style = v
		_rebuild()
@export var wall_color := Color(0.82, 0.77, 0.66):
	set(v):
		wall_color = v
		_rebuild()
@export var roof_color := Color(0.45, 0.20, 0.15):
	set(v):
		roof_color = v
		_rebuild()
@export var trim_color := Color(0.25, 0.38, 0.30):  ## door and shutters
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

var _root: Node3D
var _materials := {}


func _ready() -> void:
	_rebuild()


## Where smoke leaves the chimney (this house's frame), or Vector3.INF if it has none (smoke.gd).
func chimney_top() -> Vector3:
	return Vector3(size.x * 0.3, size.y + roof_height + 1.13, -size.z * 0.12) if chimney else Vector3.INF


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _root != null:
		_root.queue_free()
	_root = Node3D.new()
	add_child(_root, false, Node.INTERNAL_MODE_FRONT)
	_materials.clear()
	panes.clear()

	var w := size.x
	var h := size.y
	var d := size.z
	var levels := storeys(h)
	var timber := Color(0.20, 0.13, 0.08)
	var stone := Color(0.42, 0.40, 0.37)

	# walls, plinth, roof
	_box(Vector3(w, h, d), Vector3(0, h / 2.0, 0), wall_color, style != Style.STONE, style == Style.STONE)
	_box(Vector3(w + 0.08, 0.55, d + 0.08), Vector3(0, 0.275, 0), stone, false, true)
	var roof := PrismMesh.new()  # triangle in XY, extruded along Z: turned so the ridge runs along X
	roof.size = Vector3(d + 0.7, roof_height, w + 0.5)
	var roof_node := _mesh(roof, Vector3(0, h + roof_height / 2.0, 0), _mat(roof_color))
	roof_node.rotation_degrees.y = 90
	roof_node.set_meta("roof", true)  # the roof's parts: the rest must keep to the walls (layout_problems)
	_box(Vector3(w + 0.5, 0.12, d + 0.7), Vector3(0, h + 0.02, 0), roof_color.darkened(0.3)).set_meta("roof", true)  # eaves
	if chimney:
		_box(Vector3(0.7, roof_height + 1.0, 0.7), Vector3(w * 0.3, h + roof_height * 0.5 + 0.5, -d * 0.12), stone, false,
				true).set_meta("roof", true)
		_box(Vector3(0.85, 0.15, 0.85), Vector3(w * 0.3, h + roof_height + 1.05, -d * 0.12), stone.darkened(0.2)).set_meta("roof",
				true)

	# style details
	if style == Style.TIMBER:
		var lines := [0.0]
		for lv in levels:
			lines.append(lv.y)
		for line in lines:  # beams at every floor line, under the eaves and above the plinth
			var y := clampf(line, 0.6, h - 0.12)  # the top one just under the eaves (the beam is 0.22 m deep)
			for z_side in [1.0, -1.0]:
				_box(Vector3(w + 0.04, 0.22, 0.08), Vector3(0, y, z_side * (d / 2.0 + 0.02)), timber)
			for x_side in [1.0, -1.0]:
				_box(Vector3(0.08, 0.22, d + 0.04), Vector3(x_side * (w / 2.0 + 0.02), y, 0), timber)
		for x in [-w / 2.0, w / 2.0]:  # corner posts
			for z in [-d / 2.0, d / 2.0]:
				_box(Vector3(0.24, h, 0.24), Vector3(x, h / 2.0, z), timber)
	elif style == Style.STONE:
		var quoin := wall_color.lightened(0.25)
		for i in range(int((h - 0.8 - 0.21 - 0.05) / 0.5) + 1):  # alternating long and short blocks up each corner,
			# from 0.8 m (over the plinth) to just under the eaves
			var long := i % 2 == 0
			for x_side in [1.0, -1.0]:
				for z_side in [1.0, -1.0]:
					var bw := 0.7 if long else 0.4
					_box(Vector3(bw, 0.42, 0.06), Vector3(x_side * (w / 2.0 - bw / 2.0), 0.8 + i * 0.5, z_side * (d / 2.0 + 0.02)), quoin, false, true)

	# front: door, ground-floor windows or shop front, upper windows
	var door_x := door_offset * (w - 2.0)
	_door(Vector3(door_x, 0, d / 2.0), 0.0, levels[0].y)
	var columns := _columns(w)
	for f in levels.size():
		var y := window_y(levels, f)
		if f == 0 and shop_front:
			_shop_front(door_x, d / 2.0, w, levels[0].y)
			continue
		if is_nan(y):
			continue
		for x in columns:
			if f == 0 and absf(x - door_x) < 1.4:
				continue
			_window(Vector3(x, y, d / 2.0), 0.0, f > 0)
	# back
	for f in levels.size():
		var y := window_y(levels, f)
		if not is_nan(y):
			for x in columns:
				_window(Vector3(x, y, -d / 2.0), 180.0, f > 0)
	# gable ends: one window per floor, and a small one up in the gable
	for x_side in [1.0, -1.0]:
		var rot := 90.0 if x_side > 0 else -90.0
		for f in levels.size():
			var y := window_y(levels, f)
			if not is_nan(y):
				_window(Vector3(x_side * w / 2.0, y, 0), rot, f > 0)
		if roof_height > 1.8:
			_window(Vector3(x_side * w / 2.0, h + roof_height * 0.35, 0), rot, false, 0.6).set_meta("roof", true)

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


## What is out of place: any part of the walls (windows, quoins, beams, the door, a shop front) poking up over
## the walls' top onto the roof (only the parts marked "roof" may), a window frame within HEAD_M of its floor's
## top, or a sill below its floor or onto the plinth. Empty for a sound house; _rebuild warns of any, and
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


## A window centred at `at` on a wall facing `rot_deg` (0 = +Z). Shutters on the upper floors.
func _window(at: Vector3, rot_deg: float, shutters: bool, scale := 1.0) -> Node3D:
	var node := Node3D.new()
	node.position = at
	node.rotation_degrees.y = rot_deg
	_root.add_child(node)
	var frame := Color(0.88, 0.86, 0.80)
	var ww := 0.95 * scale
	var wh := WINDOW_H * scale
	_box(Vector3(ww + 2.0 * FRAME_M, wh + 2.0 * FRAME_M, 0.08), Vector3(0, 0, 0.02), frame, false, false, node)
	_box(Vector3(ww, wh, 0.06), Vector3(0, 0, 0.05), Color(0.10, 0.13, 0.17), false, false, node, true)
	_box(Vector3(0.05, wh, 0.07), Vector3(0, 0, 0.07), frame, false, false, node)  # mullion
	_box(Vector3(ww, 0.05, 0.07), Vector3(0, wh * 0.1, 0.07), frame, false, false, node)  # transom
	_box(Vector3(ww + 0.35, 0.07, 0.22), Vector3(0, -wh / 2.0 - 0.1, 0.1), Color(0.55, 0.53, 0.50), false, true, node)  # sill
	if shutters:
		for side in [-1.0, 1.0]:
			_box(Vector3(ww * 0.5, wh + 0.1, 0.05), Vector3(side * (ww * 0.75 + 0.12), 0, 0.05), trim_color, false, false, node)
	return node


## The front door; on a ground floor lower than DOOR_TOP_M + HEAD_M it is made shorter to keep under the floor's
## `top` (the floor beam, or the windows above).
func _door(at: Vector3, rot_deg: float, top: float) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation_degrees.y = rot_deg
	node.scale.y = minf(1.0, (top - HEAD_M) / DOOR_TOP_M)
	_root.add_child(node)
	var frame := Color(0.88, 0.86, 0.80) if style != Style.TIMBER else Color(0.20, 0.13, 0.08)
	_box(Vector3(1.45, 2.45, 0.1), Vector3(0, 1.4, 0.03), frame, false, false, node)
	_box(Vector3(1.1, 2.2, 0.08), Vector3(0, 1.3, 0.07), trim_color, false, false, node)
	_box(Vector3(0.08, 0.08, 0.06), Vector3(0.38, 1.2, 0.13), Color(0.75, 0.62, 0.30), false, false, node)  # handle
	_box(Vector3(1.7, 0.18, 0.55), Vector3(0, 0.09, 0.3), Color(0.50, 0.48, 0.45), false, true, node)  # step


func _shop_front(door_x: float, front_z: float, width: float, top: float) -> void:
	# one wide display window filling the front on the far side of the door, a sign board above it and a
	# striped awning, all under the ground floor's `top` (made for a 3 m floor: on a lower one all of it comes down
	# with the sign board, which keeps under the floor's top)
	var lift := minf(2.95, top - 0.25) - 2.95
	var lo := -width / 2.0 + 0.5 if door_x >= 0.0 else door_x + 1.0
	var hi := door_x - 1.0 if door_x >= 0.0 else width / 2.0 - 0.5
	var span := maxf(1.5, hi - lo)
	var cx := (lo + hi) / 2.0
	var frame := Color(0.88, 0.86, 0.80)
	var glass_h := 1.7 + lift  # a lower floor: a lower window, its bottom staying 0.8 m up
	_box(Vector3(span + 0.2, glass_h + 0.2, 0.1), Vector3(cx, 0.8 + glass_h / 2.0, front_z + 0.03), frame)
	_box(Vector3(span, glass_h, 0.06), Vector3(cx, 0.8 + glass_h / 2.0, front_z + 0.07), Color(0.10, 0.13, 0.17), false,
			false, null, true)
	_box(Vector3(span + 0.4, 0.45, 0.06), Vector3(cx, 2.95 + lift, front_z + 0.05), trim_color)
	var stripes := 6
	var aw := span + 0.6
	for i in stripes:
		var stripe := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(aw / stripes, 0.04, 1.3)
		stripe.mesh = bm
		stripe.material_override = _mat(awning_color if i % 2 == 0 else Color(0.92, 0.90, 0.84))
		stripe.position = Vector3(cx - aw / 2.0 + aw * (i + 0.5) / stripes, 2.75 + lift, front_z + 0.6)
		stripe.rotation_degrees.x = 22
		_root.add_child(stripe)


func _box(box_size: Vector3, at: Vector3, color: Color, textured := false, rough_stone := false,
		parent: Node3D = null, glass := false) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = box_size
	var node := MeshInstance3D.new()
	node.mesh = m
	node.position = at
	node.material_override = _mat(color, textured, rough_stone, glass)
	(parent if parent != null else _root).add_child(node)
	if glass:
		panes.append(node)
	return node


func _mesh(mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = mat
	_root.add_child(node)
	return node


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
