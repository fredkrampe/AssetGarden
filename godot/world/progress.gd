extends CanvasLayer
## How far you have got (world.gd adds it when walking): the counts across everything there is to do, and titles
## earned at milestones along the way. The journal's last page (Tab, finds.gd) shows it: the stories, the field
## guide, the finds, the happenings, the photos, the errands and the villagers met, then the titles, earned and
## not. Your title is the grandest one earned (the last in MILESTONES).
##
## Nothing new is counted here: each count is read from the node that keeps it (finds.gd, field_guide.gd, events.gd,
## photos.gd, errands.gd, talk.gd), every CHECK_S. A title earned shows a note at the top of the view; those already
## earned when the walk starts (from the saves) are granted quietly.
##
## With all four stories complete, folk gather round the fire on Fair Green every evening (gathering.gd), and the
## first time you join them the epilogue plays.
##
## The note at the top of the view also gives one hint a walk: on the first dark night (little moon, or cloud)
## with your glow out, that L lights it.
##
## The titles earned, and the day you joined the gathering, are kept in user://progress.json.

const STORIES := preload("res://world/stories.gd")
const GATHERING := preload("res://world/gathering.gd")
const SAVE := "user://progress.json"
const DAYLIGHT := preload("res://world/daylight.gd")
const CHECK_S := 1.0
const DARK_AMBIENT := 0.5  # a night this dark (the environment's ambient light) is worth a hint about the glow
const NOTE_S := 6.0
const BG := Color(0.05, 0.07, 0.06, 0.80)
const EDGE := Color(1.0, 1.0, 1.0, 0.10)
const TITLE := Color(0.97, 0.94, 0.86)
const SUBTLE := Color(0.72, 0.74, 0.70)
const GOLD := Color(0.86, 0.74, 0.48)
const HEAD := Color(0.55, 0.70, 0.58)

## The titles, from the first to the grandest: id, title, what earns it, and the test on the counts (_counts).
const MILESTONES := [
	["watcher", "Watcher", "See five kinds of wildlife.", "kinds >= 5"],
	["known_face", "Known face", "Meet all four villagers.", "met >= met_total"],
	["collector", "Collector", "Look closer at ten finds.", "finds >= 10"],
	["photographer", "Photographer", "Take ten of the photos on the list.", "shots >= 10"],
	["night_owl", "Night owl", "See four of the happenings.", "events >= 4"],
	["sleuth", "Sleuth", "Complete a story.", "stories >= 1"],
	["good_neighbour", "Good neighbour", "Do five errands.", "errands >= 5"],
	["naturalist", "Naturalist", "See half the wildlife in the field guide.", "kinds * 2 >= kinds_total"],
	["antiquarian", "Antiquarian", "Find one of every set of finds.", "sets >= sets_total"],
	["friend", "Friend of the valley", "Do an errand for each of the villagers.", "helped >= met_total"],
	["witness", "Witness", "See every happening.", "events >= events_total"],
	["keeper", "Keeper of tales", "Complete all four stories.", "stories >= stories_total"],
	["master_naturalist", "Master naturalist", "See every kind of wildlife in the field guide.", "kinds >= kinds_total"],
	["chronicler", "Chronicler", "Take every photo on the list.", "shots >= shots_total"],
]

var world: Node3D  # world.gd: set before adding to the tree
var walker: CharacterBody3D  # walker.gd
var gathering: Node3D  # gathering.gd

var earned := {}  # milestone id -> {"day", "time"}
var gathered := 0  # the day you first joined the gathering (0: not yet)
var _tests := {}  # milestone id -> Expression
var _first := true  # the first check grants quietly
var _hinted := false  # the dark night's hint has been given this walk
var _wait := 0.5
var _note: PanelContainer
var _note_head: Label
var _note_title: Label
var _note_text: Label
var _note_tween: Tween


func _ready() -> void:
	layer = 12
	for m in MILESTONES:
		var e := Expression.new()
		if e.parse(m[3], PackedStringArray(_counts_keys())) != OK:
			push_error("progress: bad test for %s: %s" % [m[0], m[3]])
			continue
		_tests[m[0]] = e
	_load()
	_build_note()
	gathering = GATHERING.new()
	gathering.world = world
	gathering.walker = walker
	gathering.progress = self
	world.add_child.call_deferred(gathering)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = CHECK_S
	check()
	_dark_hint()


## On the first dark night of a walk with the glow out: L lights it.
func _dark_hint() -> void:
	if _hinted or not world.clock_runs or walker == null or world._env == null:
		return
	if world._env.ambient_light_energy >= DARK_AMBIENT or DAYLIGHT.sun_elevation(world.hour) > -6.0:
		return
	_hinted = true
	if walker._glow.lit:
		return
	var phase := DAYLIGHT.moon_phase(DAYLIGHT.moon_age(world.day, world.hour))
	var why := "Cloud hides the moon" if world.weather_now()["cover"] > 0.8 else "Hardly any moon tonight"
	_show_note("A DARK NIGHT", phase.capitalize(), "%s. L lights your glow, to see the way." % why)


## Grants any title newly earned (a note for each, unless this is the first check of the walk).
func check() -> void:
	var c := counts()
	if c.is_empty():
		return
	var values := []
	for k in _counts_keys():
		values.append(c[k])
	var new := []
	for m in MILESTONES:
		if earned.has(m[0]) or not _tests.has(m[0]):
			continue
		var e: Expression = _tests[m[0]]
		if e.execute(values) == true:
			earned[m[0]] = {"day": world.day, "time": world.clock()}
			new.append(m)
	if new.is_empty():
		_first = false
		return
	_save()
	for m in new:
		print("progress: title earned: %s" % m[1])
	if not _first:
		var m: Array = new[-1]
		var more := "" if new.size() == 1 else "  (and %d more)" % (new.size() - 1)
		var text: String = m[2] + more + "  · Tab, then Left, for your progress"
		if m[0] == "keeper":
			text = "All four stories are told. The villagers are gathering at the fire on Fair Green, after dusk."
		_show_note("A TITLE EARNED", m[1], text)
	_first = false


## Your title: the grandest earned, or "" for none yet.
func title() -> String:
	var best := ""
	for m in MILESTONES:
		if earned.has(m[0]):
			best = m[1]
	return best


func stories_done() -> bool:
	var finds := _node("_story")
	if finds == null:
		return false
	for t in STORIES.THREADS:
		if finds._story.get(t["id"], 0) < t["clues"].size():
			return false
	return true


## Joined the gathering: the first time is kept.
func joined() -> void:
	if gathered == 0:
		gathered = world.day
		_save()


## The counts, read from the nodes that keep them ({} if the finds are not there yet).
func counts() -> Dictionary:
	var finds := _node("_story")
	if finds == null:
		return {}
	var c := {}
	c["stories"] = 0
	c["stories_total"] = STORIES.THREADS.size()
	c["clues"] = 0
	c["clues_total"] = 0
	for t in STORIES.THREADS:
		var read: int = mini(finds._story.get(t["id"], 0), t["clues"].size())
		c["clues"] += read
		c["clues_total"] += t["clues"].size()
		if read >= t["clues"].size():
			c["stories"] += 1
	c["finds"] = 0
	c["finds_total"] = 0
	c["sets"] = 0
	c["sets_total"] = 0
	for s in finds._sets:
		var have: Array = finds._have.get(s, [])
		if have.is_empty():
			continue  # no section in this world has one
		var n: int = finds._found_here(s)
		c["finds"] += n
		c["finds_total"] += have.size()
		c["sets_total"] += 1
		if n > 0:
			c["sets"] += 1
	var guide := _node("_kinds")
	c["kinds"] = guide._seen.size() if guide != null else 0
	c["kinds_total"] = guide._order.size() if guide != null else 1
	var photos := _node("_got")
	c["shots"] = photos._got.size() if photos != null else 0
	c["shots_total"] = photos.SHOTS.size() if photos != null else 1
	var ev := _events()
	c["events"] = ev._seen.size() if ev != null else 0
	c["events_total"] = ev.EVENTS.size() if ev != null else 1
	var actions: Node = finds._actions
	var errands: Node = actions.errands if actions != null else null
	c["errands"] = errands.done.size() if errands != null else 0
	var kinds := {}
	var givers := {}
	if errands != null:
		for d in errands.done:
			kinds["%s:%d" % [d["giver"], int(d["index"])]] = true
			givers[d["giver"]] = true
	c["errands_kinds"] = kinds.size()
	c["errands_total"] = 0
	if errands != null:
		for g in errands.ERRANDS:
			c["errands_total"] += errands.ERRANDS[g].size()
	c["helped"] = givers.size()
	var talk: RefCounted = actions._talk if actions != null else null
	c["met"] = talk._met.size() if talk != null else 0
	c["met_total"] = talk.PEOPLE.size() if talk != null else 4
	return c


## The journal's progress page (finds.gd): [title, [[name, count, done]...], [[title, what, earned, when]...]].
func journal() -> Array:
	var c := counts()
	if c.is_empty():
		return ["Progress", [], []]
	var rows := [
		["Stories", "%d of %d complete  · %d of %d clues" % [c["stories"], c["stories_total"], c["clues"], c["clues_total"]],
			c["stories"] >= c["stories_total"]],
		["Field guide", "%d of %d kinds seen" % [c["kinds"], c["kinds_total"]], c["kinds"] >= c["kinds_total"]],
		["Finds", "%d of %d found" % [c["finds"], c["finds_total"]], c["finds"] >= c["finds_total"]],
		["Happenings", "%d of %d seen" % [c["events"], c["events_total"]], c["events"] >= c["events_total"]],
		["Photos", "%d of %d on the list" % [c["shots"], c["shots_total"]], c["shots"] >= c["shots_total"]],
		["Errands", "%d done  · %d of %d different" % [c["errands"], c["errands_kinds"], c["errands_total"]],
			c["errands_kinds"] >= c["errands_total"]],
		["Villagers", "%d of %d met" % [c["met"], c["met_total"]], c["met"] >= c["met_total"]],
	]
	if c["stories"] >= c["stories_total"]:
		rows.append(["The gathering", ("Joined on day %d. The fire is lit on Fair Green every evening." % gathered)
				if gathered > 0 else "Folk gather round the fire on Fair Green after dusk. Go and join them.", gathered > 0])
	var titles := []
	for m in MILESTONES:
		var e: Dictionary = earned.get(m[0], {})
		titles.append([m[1], m[2], not e.is_empty(), "" if e.is_empty() else "day %d" % int(e["day"])])
	var t := title()
	return ["Progress   %s" % (t if t != "" else "no title yet"), rows, titles]


static func _counts_keys() -> Array:
	return ["stories", "stories_total", "clues", "clues_total", "finds", "finds_total", "sets", "sets_total",
		"kinds", "kinds_total", "shots", "shots_total", "events", "events_total", "errands", "errands_kinds",
		"errands_total", "helped", "met", "met_total"]


## A node of world's with this property (the finds, the field guide, the photos).
func _node(prop: String) -> Node:
	for n in world.get_children():
		if prop in n:
			return n
	return null


func _events() -> Node:
	for n in world._life:
		if is_instance_valid(n) and n.has_method("journal_lines"):
			return n
	return null


# -- the note ------------------------------------------------------------------------------------------------

func _build_note() -> void:
	_note = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = BG
	style.border_color = EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(16)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 8
	_note.add_theme_stylebox_override("panel", style)
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_note)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	_note.add_child(box)
	_note_head = _label(12, HEAD)
	box.add_child(_note_head)
	_note_title = _label(24, GOLD)
	box.add_child(_note_title)
	_note_text = _label(13, SUBTLE)
	_note_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_text.custom_minimum_size.x = 420.0
	box.add_child(_note_text)
	_note.modulate.a = 0.0
	_note.visible = false


func _show_note(head: String, title_text: String, text: String) -> void:
	_note_head.text = head
	_note_title.text = title_text
	_note_text.text = text
	_note.visible = true
	_note.reset_size()
	var view := get_viewport().get_visible_rect().size
	_note.position = Vector2((view.x - _note.size.x) / 2.0, 60.0)
	if _note_tween != null:
		_note_tween.kill()
	_note_tween = create_tween()
	_note_tween.tween_property(_note, "modulate:a", 1.0, 0.4)
	_note_tween.tween_interval(NOTE_S)
	_note_tween.tween_property(_note, "modulate:a", 0.0, 0.8)
	_note_tween.tween_callback(func() -> void: _note.visible = false)


func _label(size: int, colour: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# -- keeping it ----------------------------------------------------------------------------------------------

func _load() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not data is Dictionary:
		return
	if data.get("earned") is Dictionary:
		for id in data["earned"]:
			if data["earned"][id] is Dictionary:
				earned[id] = data["earned"][id]
	gathered = int(data.get("gathered", 0))


func _save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"earned": earned, "gathered": gathered}, "\t"))
