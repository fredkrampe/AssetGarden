extends CanvasLayer
## The destination picker (world.gd adds it; F opens it): every section, nearest first by the walk paths, with
## how far each is. Type to narrow the list (any part of the name), Up and Down to choose, Enter to walk there
## (world.gd walk_to: the shortest way, then strolling on), Shift+Enter to fly there (flight.gd: as a bird, on the
## magic carpet, in a balloon, on a broomstick, as a will-o'-the-wisp or as
## thistledown; Tab switches),
## Ctrl+Enter to jump straight there (jump_to), Esc to close. While it is open the walker leaves its keys alone (world.gd `picking`).

const ROWS := 12  # sections listed at once
const WIDTH := 420.0
const BG := Color(0.05, 0.07, 0.06, 0.86)
const EDGE := Color(1.0, 1.0, 1.0, 0.10)
const TITLE := Color(0.97, 0.94, 0.86)
const SUBTLE := Color(0.72, 0.74, 0.70)
const KEY := Color(0.86, 0.74, 0.48)
const VALUE := Color(0.94, 0.95, 0.92)
const PICKED := Color(0.86, 0.74, 0.48, 0.22)
const NOTE_S := 4.0  # how long the line saying what it did stays up after closing

var world: Node  # world.gd: set before adding to the tree

var _panel: PanelContainer
var _filter_label: Label
var _rows: Array[PanelContainer] = []
var _names: Array[Label] = []
var _far: Array[Label] = []
var _note: Label
var _keys: Label  # the keys along the bottom, saying which way Shift+Enter flies
var _note_s := 0.0
var _filter := ""
var _reach := {}  # section name -> metres along the paths (world.gd distances)
var _shown: Array = []  # the section names listed, in order
var _at := 0  # which of them is chosen


func _ready() -> void:
	layer = 20
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = BG
	style.border_color = EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(18)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.custom_minimum_size.x = WIDTH
	_panel.visible = false
	centre.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	_panel.add_child(box)
	box.add_child(_label("Where to?", 22, TITLE))
	_filter_label = _label("", 15, KEY)
	box.add_child(_filter_label)
	for i in ROWS:
		var row := PanelContainer.new()
		var pick := StyleBoxFlat.new()
		pick.bg_color = Color(0, 0, 0, 0)
		pick.set_corner_radius_all(6)
		pick.content_margin_left = 8
		pick.content_margin_right = 8
		row.add_theme_stylebox_override("panel", pick)
		var line := HBoxContainer.new()
		row.add_child(line)
		var nm := _label("", 15, VALUE)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(nm)
		var far := _label("", 14, SUBTLE)
		line.add_child(far)
		box.add_child(row)
		_rows.append(row)
		_names.append(nm)
		_far.append(far)
	_keys = _label("", 12, SUBTLE)
	box.add_child(_keys)
	_show_keys()
	_note = _label("", 16, TITLE)
	_note.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_note.position = Vector2(-300, 24)
	_note.custom_minimum_size.x = 600
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_note.visible = false
	add_child(_note)


func open() -> void:
	if _panel.visible:
		return
	_reach = world.distances()
	_filter = ""
	_at = 0
	_show_keys()
	_refresh()
	_panel.visible = true
	world.picking = true


func close() -> void:
	_panel.visible = false
	world.picking = false


func _input(event: InputEvent) -> void:
	if not _panel.visible or not (event is InputEventKey) or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	match event.physical_keycode:
		KEY_ESCAPE:
			close()
		KEY_UP:
			_at = maxi(_at - 1, 0)
			_refresh()
		KEY_DOWN:
			_at = mini(_at + 1, maxi(_shown.size() - 1, 0))
			_refresh()
		KEY_ENTER, KEY_KP_ENTER:
			if _shown.is_empty():
				return
			var sec: String = _shown[_at]
			close()
			if event.ctrl_pressed:
				world.jump_to(sec)
				_say("Jumped to %s" % world.title_of(sec))
			elif event.shift_pressed:
				_say(world.fly_to(sec))
			else:
				_say(world.walk_to(sec))
		KEY_TAB:  # bird or carpet
			if world.flight != null:
				world.flight.next_way()
				_show_keys()
		KEY_BACKSPACE:
			_filter = _filter.left(-1)
			_at = 0
			_refresh()
		_:
			if event.unicode >= 32 and not event.ctrl_pressed:
				_filter += char(event.unicode).to_lower()
				_at = 0
				_refresh()


func _process(delta: float) -> void:
	if _note_s > 0.0:
		_note_s -= delta
		_note.modulate.a = clampf(_note_s, 0.0, 1.0)
		_note.visible = _note_s > 0.0


func _show_keys() -> void:
	var how: String = world.flight.way_name() if world.flight != null else "as a bird"
	_keys.text = "Enter walk  ·  Shift+Enter fly %s (Tab to change)  ·  Ctrl+Enter jump  ·  Esc close" % how


func _say(text: String) -> void:
	_note.text = text
	_note_s = NOTE_S
	_note.visible = true


func _refresh() -> void:
	var names: Array = world.descriptions.keys()
	var want := _filter.replace("_", " ")
	names = names.filter(func(n): return want == "" or String(n).replace("_", " ").contains(want))
	names.sort_custom(func(a, b): return _reach.get(a, INF) < _reach.get(b, INF) \
			or (_reach.get(a, INF) == _reach.get(b, INF) and a < b))
	_shown = names
	_filter_label.text = ("> " + _filter + "_") if _filter != "" else "type to narrow the list"
	var first := clampi(_at - ROWS + 1, 0, maxi(names.size() - ROWS, 0))  # keep the chosen one in view
	for i in ROWS:
		var n := first + i
		_rows[i].visible = n < names.size()
		if n >= names.size():
			continue
		var sec: String = names[n]
		_names[i].text = world.title_of(sec)
		var m: float = _reach.get(sec, -1.0)
		_far[i].text = "here" if m == 0.0 else ("no way there" if m < 0.0 else world._metres(m))
		(_rows[i].get_theme_stylebox("panel") as StyleBoxFlat).bg_color = PICKED if n == _at else Color(0, 0, 0, 0)


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
