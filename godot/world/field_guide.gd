extends CanvasLayer
## The field guide (world.gd adds it when walking; J shows it, J again hides it): every kind of wildlife there
## is to see, and which you have seen. A creature counts as seen when you look at it a moment (LOOK_S, its
## own for some): near the middle of the view (LOOK_DEG), close enough to make out (each kind's `see` metres),
## with nothing solid in between. The first sighting of each kind is noted (the day, the time, where, the
## weather) and a note comes up on the screen; later ones add to its count, one per sighting (a kind looked at
## again within AGAIN_S is the same sighting). Kinds not yet seen show a hint of where and when to look.
##
## The wildlife is critters.gd, beasts.gd and birds.gd's (each has sightings(): what is on show and where); the
## guide asks the nodes world.gd made (world._life), so a reload of the sections changes nothing here.
## What you have seen is kept in user://field_guide.json, so it carries on from one walk to the next.

const SAVE := "user://field_guide.json"
const SCAN_S := 0.1
const LOOK_DEG := 20.0
const LOOK_S := 0.8
const AGAIN_S := 120.0
const CLEAR_M := 0.6  # a ray that stops this near the creature is not blocked (the creature's own perch)
const FADE_S := 0.18
const NOTE_S := 4.5
const COL_W := 330.0
const BG := Color(0.05, 0.07, 0.06, 0.74)
const EDGE := Color(1.0, 1.0, 1.0, 0.10)
const TITLE := Color(0.97, 0.94, 0.86)
const SUBTLE := Color(0.72, 0.74, 0.70)
const SEEN := Color(0.86, 0.74, 0.48)  # gold, as the info panel's row names
const UNSEEN := Color(0.6, 0.62, 0.58)
const HEAD := Color(0.55, 0.70, 0.58)

## The kinds, in groups (the left column's groups, then the right's): id (as sightings() names it), name,
## how far off it can be made out (m), how long to look (s; 0 for LOOK_S), and the hint shown until it is seen.
const GROUPS := [
	["On the ground", 0, [
		["rabbit", "Rabbit", 30.0, 0.0, "On open grass in the country, most at dawn and dusk. It bolts for cover if you come close."],
		["squirrel", "Squirrel", 25.0, 0.0, "Round the trees by day, mostly in the woods. Come close and it races up a trunk."],
		["deer", "Roe deer", 60.0, 0.0, "At the edge of the woods at dawn and dusk, a few together. They watch you, then bound off."],
		["fox", "Fox", 40.0, 0.0, "Trots along hedges, walls and fences from dusk until dawn."],
		["hedgehog", "Hedgehog", 10.0, 0.0, "Snuffles along hedges and bushes at night, spring to autumn. Too close and it curls up."],
	]],
	["In the air", 0, [
		["rook", "Rook", 120.0, 0.0, "Crosses over the land in flocks by day. Look up."],
		["songbird", "Small bird", 25.0, 0.0, "Flits from tree to hedge to fence by day, wherever there is a perch."],
		["pigeon", "Pigeon", 30.0, 0.0, "Feeds in flocks on the cobbles and dirt paths by day."],
		["bat", "Bat", 45.0, 0.0, "Flutters over the roofs at dusk and before first light, spring to autumn."],
		["owl", "Barn owl", 35.0, 0.0, "Sits on a post, a stump, a wall or a stone at night, then glides off without a sound."],
		["robin", "Robin", 20.0, 0.0, "Among the small birds on the hedges and fences, most of them in winter. Look for the orange breast."],
		["redwing", "Redwing", 60.0, 0.0, "Flocks fly low over the fields from late autumn through the winter, calling thinly."],
		["goose", "Wild goose", 220.0, 0.0, "Skeins pass high over in autumn, in a ragged V, honking. Listen, then look up."],
	]],
	["By the water", 1, [
		["duck", "Duck", 50.0, 0.0, "On the lakes by day, paddling about in a little group."],
		["frog", "Frog", 12.0, 0.0, "At the water's edge from morning into the night, spring to autumn. Step softly or it plops in."],
		["fish", "Jumping fish", 40.0, 0.25, "Leaps from a lake now and then by day. Watch the water a while."],
		["swallow", "Swallow", 50.0, 0.0, "Skims low over the lakes in the morning and the evening, from spring until early autumn."],
	]],
	["Small things", 1, [
		["butterfly", "Butterfly", 12.0, 0.0, "Round the flowers in sunshine by day, spring to early autumn."],
		["bee", "Bee", 8.0, 0.0, "Round the beehives in sunshine, flying out to the flowers, spring to early autumn."],
		["firefly", "Firefly", 25.0, 0.0, "Blinks low over the grass after dusk, on summer nights."],
	]],
	["Strange things", 1, [
		["wisp", "Will-o'-the-wisp", 35.0, 0.0, "Drifts round the mystic places at night. Walk up and it comes to you."],
		["fairy", "Fairy", 20.0, 0.0, "Flits among the glowing things from dusk until dawn."],
		["dragon", "Dragon", 5000.0, 2.0, "Very rarely, on a clear day, it circles over the mountain in the east."],
	]],
]

var world: Node3D  # world.gd: set before adding to the tree
var walker: CharacterBody3D  # walker.gd

var _kinds := {}  # id -> [name, see m, look s, hint]
var _order := []  # the ids, as listed
var _seen := {}  # id -> {"count", "day", "time", "where", "weather"}
var _look := {}  # id -> how long it has been looked at, running
var _last := {}  # id -> when (_t) it was last sighted
var _t := 0.0
var _wait := 0.0
var _panel: PanelContainer
var _count: Label
var _rows := {}  # id -> [name Label, count Label, note Label]
var _shown := false
var _tween: Tween
var _note: PanelContainer
var _note_title: Label
var _note_text: Label
var _note_tween: Tween


func _ready() -> void:
	layer = 11
	for g in GROUPS:
		for k in g[2]:
			_kinds[k[0]] = [k[1], k[2], k[3] if k[3] > 0.0 else LOOK_S, k[4]]
			_order.append(k[0])
	_load()
	_build_panel()
	_build_note()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_J:
		toggle()


## Show the guide, or hide it if it is showing.
func toggle() -> void:
	_shown = not _shown
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if _shown:
		_refresh()
		_panel.visible = true
		_place_panel()
		_tween.tween_property(_panel, "modulate:a", 1.0, FADE_S)
	else:
		_tween.tween_property(_panel, "modulate:a", 0.0, FADE_S)
		_tween.tween_callback(func() -> void: _panel.visible = false)


func _process(delta: float) -> void:
	_t += delta
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = SCAN_S
	var camera := get_viewport().get_camera_3d()
	if camera == null or world == null:
		return
	var looked := _looked_at(camera)
	for id in _order:
		if not looked.has(id):
			_look[id] = 0.0
			continue
		_look[id] = _look.get(id, 0.0) + SCAN_S
		if _look[id] >= _kinds[id][2] and _t - _last.get(id, -INF) > AGAIN_S:
			_sighted(id)
		if _look[id] >= _kinds[id][2]:
			_last[id] = _t  # still watching it: the same sighting goes on


## The kinds being looked at now: on show, near the middle of the view, close enough, nothing in the way.
func _looked_at(camera: Camera3D) -> Dictionary:
	var out := {}
	var eye := camera.global_position
	var fwd := -camera.global_basis.z
	var cos_look := cos(deg_to_rad(LOOK_DEG))
	var space := camera.get_world_3d().direct_space_state
	var rays := 0
	for node in world._life:
		if not is_instance_valid(node) or not node.has_method("sightings"):
			continue
		for s in node.sightings():
			var id: String = s[0]
			if out.has(id) or not _kinds.has(id):
				continue
			var to: Vector3 = s[1] - eye
			var d := to.length()
			if d > _kinds[id][1] or d < 0.05 or fwd.dot(to / d) < cos_look:
				continue
			if rays >= 24:  # enough for one scan; the rest are looked at next time
				break
			rays += 1
			var q := PhysicsRayQueryParameters3D.create(eye, s[1])
			if walker != null:
				q.exclude = [walker.get_rid()]
			var hit := space.intersect_ray(q)
			if hit.is_empty() or eye.distance_to(hit["position"]) > d - CLEAR_M:
				out[id] = true
	return out


func _sighted(id: String) -> void:
	var first := not _seen.has(id)
	if first:
		var p := walker.global_position if walker != null else Vector3.ZERO
		var sec: Node3D = world.section_at(p.x, p.z)
		_seen[id] = {"count": 0, "day": world.day, "time": world.clock(), "weather": world.weather_name(),
				"where": String(sec.section_name).capitalize() if sec != null else "beyond the paths"}
	_seen[id]["count"] += 1
	_save()
	if first:
		print("field guide: %s (%d of %d)" % [_kinds[id][0], _seen.size(), _order.size()])
		_show_note(_kinds[id][0])
	if _shown:
		_refresh()


# -- the panel -----------------------------------------------------------------------------------------------

func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _style())
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_panel.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	var title := _label(24, TITLE)
	title.text = "Field guide"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_count = _label(14, SUBTLE)
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_count)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 26)
	box.add_child(cols)
	var col := [VBoxContainer.new(), VBoxContainer.new()]
	for c in col:
		c.custom_minimum_size.x = COL_W
		c.add_theme_constant_override("separation", 3)
		cols.add_child(c)
	for g in GROUPS:
		var c: VBoxContainer = col[g[1]]
		c.add_child(_gap(6))
		var head := _label(12, HEAD)
		head.text = String(g[0]).to_upper()
		c.add_child(head)
		var rule := ColorRect.new()
		rule.color = Color(HEAD, 0.35)
		rule.custom_minimum_size.y = 1
		c.add_child(rule)
		for k in g[2]:
			var line := HBoxContainer.new()
			c.add_child(line)
			var name := _label(16, UNSEEN)
			name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(name)
			var n := _label(13, SUBTLE)
			n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(n)
			var note := _label(12, Color(SUBTLE, 0.85))
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			note.custom_minimum_size.x = COL_W
			c.add_child(note)
			_rows[k[0]] = [name, n, note]
	box.add_child(_gap(6))
	var foot := _label(12, Color(SUBTLE, 0.7))
	foot.text = "J to hide"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(foot)
	_panel.modulate.a = 0.0
	_panel.visible = false


func _place_panel() -> void:
	var view := get_viewport().get_visible_rect().size
	_panel.reset_size()
	_panel.position = Vector2(maxf(20.0, view.x - _panel.size.x - 20.0), 20.0)


func _refresh() -> void:
	_count.text = "%d of %d seen" % [_seen.size(), _order.size()]
	for id in _order:
		var row: Array = _rows[id]
		var name: Label = row[0]
		if _seen.has(id):
			var s: Dictionary = _seen[id]
			name.text = _kinds[id][0]
			name.add_theme_color_override("font_color", SEEN)
			row[1].text = "seen once" if int(s["count"]) == 1 else "seen %d times" % int(s["count"])
			row[2].text = "First seen on day %d at %s, %s, %s." % [int(s["day"]), s["time"], s["where"], _weather(s["weather"])]
		else:
			name.text = _kinds[id][0] if _kinds[id][0] != "Dragon" else "?"
			name.add_theme_color_override("font_color", UNSEEN)
			row[1].text = ""
			row[2].text = _kinds[id][3]


static func _weather(w: String) -> String:
	return {"fair": "in fair weather", "overcast": "under a grey sky", "rain": "in the rain", "fog": "in the fog",
			"snow": "in the snow"}.get(w, w)


# -- the note when something new is seen ---------------------------------------------------------------------

func _build_note() -> void:
	_note = PanelContainer.new()
	_note.add_theme_stylebox_override("panel", _style())
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_note)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	_note.add_child(box)
	var head := _label(12, HEAD)
	head.text = "NEW IN THE FIELD GUIDE"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	_note_title = _label(22, TITLE)
	_note_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_note_title)
	_note_text = _label(13, SUBTLE)
	_note_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_note_text)
	_note.modulate.a = 0.0
	_note.visible = false


func _show_note(title: String) -> void:
	_note_title.text = title
	_note_text.text = "%d of %d seen  · J for the guide" % [_seen.size(), _order.size()]
	_note.visible = true
	_note.reset_size()
	var view := get_viewport().get_visible_rect().size
	_note.position = Vector2((view.x - _note.size.x) / 2.0, view.y - _note.size.y - 70.0)
	if _note_tween != null:
		_note_tween.kill()
	_note_tween = create_tween()
	_note_tween.tween_property(_note, "modulate:a", 1.0, 0.4)
	_note_tween.tween_interval(NOTE_S)
	_note_tween.tween_property(_note, "modulate:a", 0.0, 0.8)
	_note_tween.tween_callback(func() -> void: _note.visible = false)


# -- keeping it ----------------------------------------------------------------------------------------------

func _load() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if data is Dictionary and data.get("seen") is Dictionary:
		for id in data["seen"]:
			if _kinds.has(id) and data["seen"][id] is Dictionary:
				_seen[id] = data["seen"][id]


func _save() -> void:
	if world != null and world.trial:  # a test run (--fly-shots) leaves the player's saves alone
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"seen": _seen}, "\t"))


# -- helpers -------------------------------------------------------------------------------------------------

func _style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = BG
	style.border_color = EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(18)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 8
	return style


func _label(size: int, colour: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c
