extends CanvasLayer
## The map (world.gd adds it when walking; M opens it, M or Esc closes it): the sections you have explored,
## drawn from what they hold (the ground by theme, lakes and streams, the paths, buildings in their roof colour,
## trees, bushes, rocks, hedges, walls and fences), and round them, as a "?", the sections next to those not
## yet walked into. Everything else stays dark, so the map grows as you explore; it is scaled to fit what is
## shown. An arrow marks where you are and which way you face, a gold edge the section the walker is walking to.
##
## While it is open the mouse is free: point at a section for its name and description, click to walk there
## (world.gd walk_to), Shift+click to fly there (fly_to), Ctrl+click to jump there (jump_to). The walker leaves its keys alone (world.gd `picking`).
##
## A section is explored once you have stood in it. Which have been is kept in user://map.json, so the map
## carries on from one walk to the next (sections no longer in the world are left out).

const SAVE := "user://map.json"
const TILE_M := 48.0
const CHECK_S := 0.25
const FADE_S := 0.18
const MIN_TILES := 5  # the map shows at least this many tiles across and down, so one section is not huge
const TILE_PX := Vector2(18.0, 120.0)  # the size of a tile on screen is kept within these
const BG := Color(0.05, 0.07, 0.06, 0.86)
const EDGE := Color(1.0, 1.0, 1.0, 0.10)
const TITLE := Color(0.97, 0.94, 0.86)
const SUBTLE := Color(0.72, 0.74, 0.70)
const GOLD := Color(0.86, 0.74, 0.48)
const SEA := Color(0.10, 0.12, 0.11)  # the dark round what is known
const GROUND := {"woods": Color(0.27, 0.37, 0.22), "street": Color(0.60, 0.57, 0.50), "countryside": Color(0.52, 0.62, 0.36),
		"moor": Color(0.50, 0.46, 0.34)}
const MYSTIC := Color(0.50, 0.42, 0.66)
const UNKNOWN := Color(0.24, 0.26, 0.23)
const WATER := Color(0.30, 0.48, 0.62)
const PATH := Color(0.80, 0.70, 0.52)
const TREE := Color(0.17, 0.29, 0.15)
const BUSH := Color(0.25, 0.38, 0.19)
const ROCK := Color(0.58, 0.58, 0.55)
const WALL := Color(0.66, 0.64, 0.58)
const FENCE := Color(0.50, 0.38, 0.24)

var world: Node3D  # world.gd: set before adding to the tree
var walker: CharacterBody3D  # walker.gd

var _explored := {}  # section name -> true
var _cache := {}  # section name -> [the node's instance id, what is drawn of it (_gather)]
var _wait := 0.0
var _shown := false
var _mouse_was := Input.MOUSE_MODE_CAPTURED
var _tween: Tween
var _dim: ColorRect
var _panel: PanelContainer
var _count: Label
var _canvas: Control
var _marker: Control
var _hover_name: Label
var _hover_desc: Label
# the frame of what is drawn: the grid bounds (col, row) of the tiles shown, the size of a tile on screen
var _lo := Vector2i.ZERO
var _hi := Vector2i.ZERO
var _px := 40.0
var _hover := Vector2i(1 << 20, 0)


func _ready() -> void:
	layer = 12
	_load()
	_build()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M \
			and not _shown and not world.picking:
		open()


func _input(event: InputEvent) -> void:
	if not _shown or not (event is InputEventKey) or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	if not event.echo and event.physical_keycode in [KEY_M, KEY_ESCAPE]:
		close()


func open() -> void:
	_shown = true
	world.picking = true
	_mark_here()
	_mouse_was = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_layout()
	_dim.visible = true
	_fade(1.0)


func close() -> void:
	_shown = false
	world.picking = false
	Input.mouse_mode = _mouse_was if _mouse_was != Input.MOUSE_MODE_VISIBLE else Input.MOUSE_MODE_CAPTURED
	_fade(0.0)


func _fade(to: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_dim, "modulate:a", to, FADE_S)
	if to == 0.0:
		_tween.tween_callback(func() -> void: _dim.visible = false)


func _process(delta: float) -> void:
	if _shown:
		_marker.queue_redraw()
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = CHECK_S
	_mark_here()


## Notes the section the walker stands in as explored (and redraws the map if it is new and showing).
func _mark_here() -> void:
	if walker == null:
		return
	if walker.flying:  # flown over, not stood in
		return
	var sec: Node3D = world.section_at(walker.global_position.x, walker.global_position.z)
	if sec == null or _explored.has(sec.section_name):
		return
	_explored[sec.section_name] = true
	_save()
	if _shown:
		_layout()


# -- what is shown ---------------------------------------------------------------------------------------------

## The tiles drawn: explored (true) and the unexplored ones next to them (false), by grid.
func _tiles() -> Dictionary:
	var out := {}
	for grid in world._sections:
		if _explored.has(world._sections[grid].section_name):
			out[grid] = true
	for grid in out.keys():
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = grid + step
			if world._sections.has(n) and not out.has(n):
				out[n] = false
	return out


## Sizes the map to what is shown and redraws it.
func _layout() -> void:
	var tiles := _tiles()
	if tiles.is_empty():
		tiles[Vector2i.ZERO] = false
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := -lo
	for g in tiles:
		lo = Vector2i(mini(lo.x, g.x), mini(lo.y, g.y))
		hi = Vector2i(maxi(hi.x, g.x), maxi(hi.y, g.y))
	for axis in 2:  # at least MIN_TILES across and down, centred
		var short := MIN_TILES - (hi[axis] - lo[axis] + 1)
		if short > 0:
			lo[axis] -= short / 2
			hi[axis] += short - short / 2
	_lo = lo
	_hi = hi
	var view := get_viewport().get_visible_rect().size
	var n := Vector2(hi.x - lo.x + 1, hi.y - lo.y + 1)
	_px = floorf(clampf(minf((view.x - 120.0) / n.x, (view.y - 230.0) / n.y), TILE_PX.x, TILE_PX.y))
	_canvas.custom_minimum_size = n * _px
	_count.text = "%d of %d explored" % [_explored_here(), world._sections.size()]
	_panel.reset_size()
	_panel.position = (view - _panel.get_combined_minimum_size()) / 2.0
	_hover = Vector2i(1 << 20, 0)
	_show_hover()
	_canvas.queue_redraw()


func _explored_here() -> int:
	var n := 0
	for sec in world._sections.values():
		if _explored.has(sec.section_name):
			n += 1
	return n


## World (x, z) to a point on the canvas: north up, as the grid's rows run.
func _to_map(x: float, z: float) -> Vector2:
	return Vector2((x / TILE_M - _lo.x + 0.5) * _px, (_hi.y + 0.5 + z / TILE_M) * _px)


func _grid_at(p: Vector2) -> Vector2i:
	return Vector2i(_lo.x + floori(p.x / _px), _hi.y - floori(p.y / _px))


func _tile_rect(g: Vector2i) -> Rect2:
	return Rect2(Vector2(g.x - _lo.x, _hi.y - g.y) * _px, Vector2.ONE * _px)


func _draw_map() -> void:
	var c := _canvas
	c.draw_rect(Rect2(Vector2.ZERO, c.custom_minimum_size), SEA)
	var tiles := _tiles()
	var k := _px / TILE_M  # pixels a metre
	var font := ThemeDB.fallback_font
	for g in tiles:
		var r := _tile_rect(g)
		if not tiles[g]:
			c.draw_rect(r.grow(-1.0), UNKNOWN)
			var fs := int(clampf(_px * 0.45, 9.0, 30.0))
			c.draw_string(font, r.position + Vector2(0, r.size.y / 2.0 + fs * 0.35), "?", HORIZONTAL_ALIGNMENT_CENTER,
					r.size.x, fs, Color(SUBTLE, 0.6))
			continue
		var sec: Node3D = world._sections[g]
		c.draw_rect(r, _ground(String(sec.theme)))
	# lakes, clipped to the explored tiles
	for lake in world.lakes:
		var lr: Array = lake["rect"]
		var a := _to_map(lr[0], lr[1])
		var rect := Rect2(a, _to_map(lr[2], lr[3]) - a)
		for g in tiles:
			if tiles[g]:
				var clip := rect.intersection(_tile_rect(g))
				if clip.has_area():
					c.draw_rect(clip, WATER)
	for g in tiles:
		if not tiles[g]:
			continue
		var d := _gather(world._sections[g])
		for s in d["streams"]:
			c.draw_polyline(_pts(s[0]), WATER, maxf(1.5, s[1] * 2.0 * k), true)
		for p in d["paths"]:
			c.draw_polyline(_pts(p), PATH, maxf(1.0, 1.7 * k), true)
		for e in d["edges"]:
			c.draw_circle(_to_map(e[0].x, e[0].y), maxf(0.6, e[1] * k), e[2])
		for t in d["dots"]:
			c.draw_circle(_to_map(t[0].x, t[0].y), maxf(0.8, t[1] * k), t[2])
		for h in d["houses"]:
			var corners := PackedVector2Array()
			for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var off: Vector2 = (q * h[1] / 2.0).rotated(h[2])
				corners.append(_to_map(h[0].x + off.x, h[0].y + off.y))
			c.draw_colored_polygon(corners, h[3])
			corners.append(corners[0])
			c.draw_polyline(corners, Color(0, 0, 0, 0.45), 1.0)
	# the edges between explored tiles, faintly
	for g in tiles:
		if tiles[g]:
			c.draw_rect(_tile_rect(g), Color(0, 0, 0, 0.18), false, 1.0)
	if world.destination != "" and not world.arrived and world._by_name.has(world.destination):
		var dest: Node3D = world._by_name[world.destination]
		var dg := Vector2i(roundi(dest.position.x / TILE_M), -roundi(dest.position.z / TILE_M))
		if tiles.has(dg):
			c.draw_rect(_tile_rect(dg).grow(-1.0), GOLD, false, 2.5)


func _draw_marker() -> void:
	if walker == null:
		return
	var p := walker.global_position
	var at := _to_map(p.x, p.z)
	var cam := get_viewport().get_camera_3d()
	var f := Vector2(0, -1)
	if cam != null:
		var fwd := -cam.global_basis.z
		if Vector2(fwd.x, fwd.z).length() > 0.01:
			f = Vector2(fwd.x, fwd.z).normalized()
	var s := clampf(_px * 0.22, 7.0, 16.0)
	var side := Vector2(-f.y, f.x)
	var tri := PackedVector2Array([at + f * s, at - f * s * 0.6 + side * s * 0.65, at - f * s * 0.3,
			at - f * s * 0.6 - side * s * 0.65])
	_marker.draw_colored_polygon(tri, Color(1.0, 0.97, 0.88))
	tri.append(tri[0])
	_marker.draw_polyline(tri, Color(0.1, 0.08, 0.05), 1.5, true)


func _pts(world_pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in world_pts:
		out.append(_to_map(q.x, q.y))
	return out


static func _ground(theme: String) -> Color:
	var col: Color = GROUND["countryside"]
	for key in GROUND:
		if theme.begins_with(key) or (theme.begins_with("mystic") and theme.contains(key)):
			col = GROUND[key]
			break
	return col.lerp(MYSTIC, 0.3) if theme.contains("mystic") else col


## What is drawn of a section, from its nodes, in world x and z (made once per section node, again when it is
## swapped in after an edit): paths, streams, buildings, and dots for trees, bushes, rocks and boundaries.
func _gather(sec: Node3D) -> Dictionary:
	var key: String = sec.section_name
	if _cache.has(key) and _cache[key][0] == sec.get_instance_id():
		return _cache[key][1]
	var d := {"paths": [], "streams": [], "houses": [], "dots": [], "edges": []}
	for piece in sec.walk_pieces():
		var pts := PackedVector2Array()
		for q in piece.curve.get_baked_points():
			var w: Vector3 = piece.to_global(q)
			pts.append(Vector2(w.x, w.z))
		d["paths"].append(pts)
	var streams := sec.get_node_or_null("Streams")
	if streams != null:
		for s in streams.get_children():
			if s.get("points") is PackedVector3Array:
				var pts := PackedVector2Array()
				for q in s.points:
					var w: Vector3 = s.to_global(q)
					pts.append(Vector2(w.x, w.z))
				d["streams"].append([pts, float(s.half_width)])
	var buildings := sec.get_node_or_null("Buildings")
	if buildings != null:
		for b in buildings.get_children():
			if b is Node3D and b.get("size") is Vector3:
				var size: Vector3 = b.size
				var fwd: Vector3 = b.global_basis.x
				d["houses"].append([Vector2(b.global_position.x, b.global_position.z), Vector2(size.x, size.z),
						atan2(fwd.z, fwd.x), b.roof_color if b.get("roof_color") is Color else Color(0.45, 0.2, 0.15)])
	for group in ["Props", "Boundaries"]:
		var holder := sec.get_node_or_null(group)
		if holder == null:
			continue
		for prop in _props(holder):
			var id: String = prop.scene_file_path.get_file().get_basename()
			var at := Vector2(prop.global_position.x, prop.global_position.z)
			var sc: float = prop.global_basis.get_scale().x
			if id.begins_with("tree_"):
				d["dots"].append([at, 2.4 * sc, TREE])
			elif id.begins_with("bush") or id.begins_with("shrub"):
				d["dots"].append([at, 0.9 * sc, BUSH])
			elif id.begins_with("boulder") or id.begins_with("rock"):
				d["dots"].append([at, 0.8 * sc, ROCK])
			elif id.begins_with("hedge"):
				d["edges"].append([at, 0.8, BUSH])
			elif id.begins_with("wall"):
				d["edges"].append([at, 0.45, WALL])
			elif id.begins_with("fence") or id.begins_with("gate"):
				d["edges"].append([at, 0.35, FENCE])
	_cache[key] = [sec.get_instance_id(), d]
	return d


## The prop instances under `holder`, looking into any plain node that groups them.
static func _props(holder: Node) -> Array:
	var out := []
	for n in holder.get_children():
		if n is Node3D and n.scene_file_path != "":
			out.append(n)
		elif n.get_child_count() > 0:
			out.append_array(_props(n))
	return out


# -- pointing and clicking -------------------------------------------------------------------------------------

func _on_canvas_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var g := _grid_at(event.position)
		if g != _hover:
			_hover = g
			_show_hover()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_canvas.accept_event()
		var g := _grid_at(event.position)
		if not _tiles().has(g):
			return
		var name: String = world._sections[g].section_name
		var ctrl: bool = event.ctrl_pressed
		var shift: bool = event.shift_pressed
		close()
		if ctrl:
			world.jump_to(name)
			_note("Jumped to %s" % world.title_of(name))
		elif shift:
			_note(world.fly_to(name))
		else:
			_note(world.walk_to(name))


func _show_hover() -> void:
	var tiles := _tiles()
	if not tiles.has(_hover):
		var here: Node3D = world.section_at(walker.global_position.x, walker.global_position.z) if walker != null else null
		_hover_name.text = world.title_of(here.section_name) if here != null else "Beyond the paths"
		_hover_desc.text = "You are here."
		return
	var name: String = world._sections[_hover].section_name
	if tiles[_hover]:
		_hover_name.text = world.title_of(name)
		_hover_desc.text = world.descriptions.get(name, "")
	else:
		_hover_name.text = "Unexplored"
		_hover_desc.text = "Not walked into yet. Click to walk there."


func _note(text: String) -> void:
	if world.get("_link") != null and world._link.has_method("note"):
		world._link.note(text)


# -- building it -----------------------------------------------------------------------------------------------

func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.35)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_dim.accept_event()
			close())
	add_child(_dim)
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = BG
	style.border_color = EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(18)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 8
	_panel.add_theme_stylebox_override("panel", style)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	var title := _label(24, TITLE)
	title.text = "Map"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_count = _label(14, SUBTLE)
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_count)
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_canvas.clip_contents = true
	_canvas.draw.connect(_draw_map)
	_canvas.gui_input.connect(_on_canvas_input)
	box.add_child(_canvas)
	_marker = Control.new()
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marker.draw.connect(_draw_marker)
	_canvas.add_child(_marker)
	_hover_name = _label(17, GOLD)
	box.add_child(_hover_name)
	_hover_desc = _label(13, SUBTLE)
	_hover_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hover_desc.max_lines_visible = 3
	_hover_desc.custom_minimum_size.x = 420.0
	_hover_desc.size_flags_horizontal = Control.SIZE_FILL
	box.add_child(_hover_desc)
	var foot := _label(12, Color(SUBTLE, 0.7))
	foot.text = "Click a section to walk there, Shift+click to fly, Ctrl+click to jump  · M to close"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(foot)
	_dim.modulate.a = 0.0
	_dim.visible = false


func _label(size: int, colour: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# -- keeping it ------------------------------------------------------------------------------------------------

func _load() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if data is Dictionary and data.get("explored") is Array:
		for name in data["explored"]:
			_explored[String(name)] = true


func _save() -> void:
	if world != null and world.trial:  # a test run (--fly-shots) leaves the player's saves alone
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		var names := _explored.keys()
		names.sort()
		f.store_string(JSON.stringify({"explored": names}, "\t"))
