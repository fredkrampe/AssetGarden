extends Node3D
## The ending (progress.gd makes it): once all four stories are complete, the four villagers gather round the
## roasting hearth on Fair Green every evening (HOURS), with a fire lit in it. While they are there they are not
## out on the paths (folk.gd asks present()).
##
## Come near and look at the fire, and the prompt (finds.gd, through interactions.gd) offers to join them. The first
## time, the epilogue plays: a card for each of them, telling what the stories meant to them, then the end. Q turns
## to the next card (each also turns on by itself). The one speaking turns to you. After that, joining them again
## shows one line of fireside talk.

const SECTION := "fair_green"
const HEARTH := Vector2(9.0, 0.0)  # the hearth in the section's frame
const FIRE_Y := 0.25  # the fire sits this high over the ground at the hearth
const FIRE_SIZE := 0.8
const HOURS := Vector2(-1.0, 23.5)  # from this long after today's sunset (daylight.gd), till this clock hour
const UPDATE_S := 0.5
const JOIN_M := 7.5  # the prompt comes up this near the hearth...
const LOOK_DEG := 40.0  # ...looking towards it
const DAYLIGHT := preload("res://world/daylight.gd")
const GONE_M := 40.0  # out of hours, it goes once you are this far off or it is out of view
const TURN_RATE := 3.0
const BLEND_S := 0.3
const FADE_S := 0.3
const WIDTH := 520.0

## Who stands where round the hearth (in the section's frame), clear of the hay bales, crates and stalls.
const SPOTS := [
	["villager_traveller", 6.6, -0.8],
	["villager_farmer", 11.4, -0.6],
	["villager_farmwife", 9.0, 2.5],
	["villager_shepherd", 7.3, -2.7],
]

const NAMES := {"villager_shepherd": ["THE SHEPHERD", "Tom Hesketh"], "villager_farmwife": ["THE FARMWIFE", "Martha Pike"],
	"villager_farmer": ["THE FARMER", "Will Garrow"], "villager_traveller": ["THE TRAVELLER", "Wren Mallory"]}

## The epilogue: [who speaks ("" for none), head, title, text].
const EPILOGUE := [
	["", "THE GATHERING", "Fair Green, after dark",
		"The fire in the old hearth is lit, and the folk you have met along the roads are round it. They make room for you, and someone puts a cup of hot cider in your hands. Word has gone round about what you found."],
	["villager_traveller", "", "",
		"\"I'll tell you one I heard in the south, years back. An old woman in a cottage by the sea, with burn scars on her hands and a thatcher's ladder by the door. She said her name was Vane. I never knew what it meant until now.\""],
	["villager_farmer", "", "",
		"\"Rudd's gold, under a dragon. My grandad dug up half of Gallows Hill looking for that chest. I say leave it where it is. Some debts are better left unpaid.\""],
	["villager_farmwife", "", "",
		"\"I heard it last night, you know. The bell, out on the black water. Six strokes, clear as anything. All my life here and I never heard it once, not till you went looking.\""],
	["villager_shepherd", "", "",
		"\"My gran used to say there was a lad with bare feet who sat on the bench by the fairy ring of an evening, like he was waiting for someone. She left him bread. It was always gone by morning. I'll take him some myself, I think.\""],
	["", "THE GATHERING", "The fire burns low",
		"The talk turns to the weather, and the price of wool, and whose turn it is to fetch more cider. Somewhere out in the dark a whistle plays a few notes, and nobody says anything about it. The valley's old stories are told, and its days go on."],
]

## Fireside talk, joining them again.
const AGAIN := [
	"You sit with them a while. Tom is telling the one about the ewe that got onto the church roof, again.",
	"Martha passes round a loaf still warm from the oven. Will says it's the best yet, and she says he says that every time.",
	"Wren sings a song from the coast, about a ship that never came home. Everyone joins in for the last verse.",
	"The fire cracks and spits. Nobody says much, and nobody needs to.",
	"Will wants to know if you've found any more treasure. Martha tells him to mind his own business, and then asks you herself.",
	"Someone hears a whistle out in the dark. Tom just nods, and puts another log on.",
]

var world: Node3D  # world.gd: set before adding to the tree
var walker: CharacterBody3D  # walker.gd
var progress: CanvasLayer  # progress.gd

var playing := false  # the epilogue is showing
var _root: Node3D  # what stands there now (null: nothing)
var _sec: Node3D
var _fire: OmniLight3D
var _fire_energy := 0.0
var _people := []  # [{"id", "node", "ap", "anim", "yaw", "face"}...]
var _wait := 0.0
var _t := 0.0
var _step := 0
var _step_left := 0.0
var _last_again := -1
var _layer: CanvasLayer
var _card: PanelContainer
var _card_head: Label
var _card_title: Label
var _card_text: Label
var _card_foot: Label
var _tween: Tween


func _ready() -> void:
	_build_card()


func _process(delta: float) -> void:
	_t += delta
	if _fire != null and is_instance_valid(_fire):
		_fire.light_energy = _fire_energy * (0.85 + 0.1 * sin(_t * 7.3) + 0.05 * sin(_t * 17.9))
	for p in _people:
		var node: Node3D = p["node"]
		node.rotation.y = lerp_angle(node.rotation.y, p["yaw"], minf(1.0, TURN_RATE * delta))
	if playing:
		_step_left -= delta
		if _step_left <= 0.0:
			_next()
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = UPDATE_S
	var wanted := _wanted()
	if wanted and _root == null:
		_build()
	elif not wanted and _root != null and not playing:
		var cam := _camera_pos()
		var at := _root.global_position
		var far := Vector2(at.x - cam.x, at.z - cam.z).length() > GONE_M
		if far or not _in_view(at):
			_clear()
	if _root != null and not is_instance_valid(_sec):
		_clear()  # the section was swapped (world.gd reload)


func _input(event: InputEvent) -> void:
	if not playing or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_Q:
		get_viewport().set_input_as_handled()
		_next()


## The villagers at the fire now (folk.gd keeps them off the paths).
func present() -> Array:
	if _root == null:
		return []
	return SPOTS.map(func(s): return s[0])


## The fire, if it is near and looked at: ["gathering", the root], or [].
func nearest(eye: Vector3, fwd: Vector3) -> Array:
	if _root == null or playing:
		return []
	var at := _root.global_position
	if Vector2(at.x - eye.x, at.z - eye.z).length() > JOIN_M:
		return []
	if fwd.dot((at + Vector3.UP * 0.8 - eye).normalized()) < cos(deg_to_rad(LOOK_DEG)):
		return []
	return ["gathering", _root]


func prompt() -> String:
	return "Q  Join them by the fire" if progress.gathered == 0 else "Q  Sit by the fire a while"


## Joining them: the epilogue the first time (it shows its own cards: {} back), else a card of fireside talk.
func join() -> Dictionary:
	if walker != null:
		walker.stop()
	if progress.gathered == 0:
		print("gathering: the epilogue")
		playing = true
		_step = -1
		_next()
		return {}
	var i := randi() % AGAIN.size()
	if i == _last_again:
		i = (i + 1) % AGAIN.size()
	_last_again = i
	return {"head": "THE GATHERING", "title": "Fair Green, after dark", "text": AGAIN[i], "seconds": 12.0, "low": true}


func _wanted() -> bool:
	if progress == null or not progress.stories_done() or not world._by_name.has(SECTION):
		return false
	var from := DAYLIGHT.set_h + HOURS.x  # from a little before sunset (an hour, at midsummer 19:00) till late
	return from <= world.hour and world.hour < HOURS.y


# -- the epilogue --------------------------------------------------------------------------------------------

func _next() -> void:
	_step += 1
	for p in _people:
		p["yaw"] = p["face"]
		_play(p, "Idle")
	var n := EPILOGUE.size()
	if _step > n:
		playing = false
		_hide_card()
		return
	var head: String
	var title: String
	var text: String
	if _step == n:  # the end
		progress.joined()
		progress.check()
		var t: String = progress.title()
		head = "THE END"
		title = "The stories are told"
		text = ("You have solved all four of the valley's stories. Your title: %s. You have earned %d of the %d titles; the journal (Tab, then Left) shows them all.\n\nThe fire is lit on Fair Green every evening now, if you want to come back. There is plenty more to see."
				% [t, progress.earned.size(), progress.MILESTONES.size()])
	else:
		var e: Array = EPILOGUE[_step]
		var who: String = e[0]
		head = e[1] if who == "" else NAMES[who][0]
		title = e[2] if who == "" else NAMES[who][1]
		text = e[3]
		for p in _people:
			if p["id"] == who:
				_play(p, "Idle_Talking")
				var cam := _camera_pos()
				var node: Node3D = p["node"]
				p["yaw"] = atan2(cam.x - node.global_position.x, cam.z - node.global_position.z)
	_step_left = 7.0 + text.length() / 16.0
	_show_card(head, title, text, "Q to close" if _step == n else "Q for the next")


# -- building it ---------------------------------------------------------------------------------------------

func _build() -> void:
	_sec = world._by_name[SECTION]
	_root = Node3D.new()
	add_child(_root)
	var ground: float = _sec.height_at(HEARTH.x, HEARTH.y)
	_root.global_position = _sec.to_global(Vector3(HEARTH.x, ground, HEARTH.y))
	var ev := _events()
	if ev != null:
		_fire = ev.campfire(_root, Vector3.UP * FIRE_Y, FIRE_SIZE)
		_fire_energy = _fire.light_energy
	var folk := _folk()
	for s in SPOTS:
		var path := "res://assets/%s.glb" % s[0]
		if not ResourceLoader.exists(path):
			continue
		var holder := Node3D.new()
		_root.add_child(holder)
		var model := (load(path) as PackedScene).instantiate() as Node3D
		for c in model.find_children("*", "CollisionObject3D", true, false):
			c.queue_free()  # no collision: it must not trip the walker or catch rays
		holder.add_child(model)
		var spot: Vector3 = _sec.to_global(Vector3(s[1], _sec.height_at(s[1], s[2]), s[2]))
		if folk != null:
			spot = folk._on_ground(spot, spot.y)
		holder.global_position = spot
		var to: Vector3 = _root.global_position - spot
		var yaw := atan2(to.x, to.z)
		holder.rotation.y = yaw
		var aps := model.find_children("*", "AnimationPlayer", true, false)
		var p := {"id": s[0], "node": holder, "ap": aps[0] if not aps.is_empty() else null, "anim": "", "yaw": yaw, "face": yaw}
		_people.append(p)
		_play(p, "Idle")
		if p["ap"] != null:
			p["ap"].seek(randf() * p["ap"].current_animation_length, true)
	print("gathering: at the fire on %s" % SECTION)


func _clear() -> void:
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_fire = null
	_people.clear()


func _play(p: Dictionary, anim: String) -> void:
	var ap: AnimationPlayer = p["ap"]
	if ap == null or p["anim"] == anim or not ap.has_animation(anim):
		return
	p["anim"] = anim
	ap.play(anim, BLEND_S)


func _events() -> Node:
	for n in world._life:
		if is_instance_valid(n) and n.has_method("campfire"):
			return n
	return null


func _folk() -> Node:
	for n in world._life:
		if is_instance_valid(n) and n.has_method("talk_targets"):
			return n
	return null


func _camera_pos() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	return cam.global_position if cam != null else Vector3.ZERO


func _in_view(at: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam != null and not cam.is_position_behind(at) and cam.is_position_in_frustum(at)


# -- the card ------------------------------------------------------------------------------------------------

func _build_card() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 12
	add_child(_layer)
	_card = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.06, 0.82)
	style.border_color = Color(1.0, 1.0, 1.0, 0.10)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(18)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 8
	_card.add_theme_stylebox_override("panel", style)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_card.add_child(box)
	_card_head = _label(12, Color(0.55, 0.70, 0.58))
	box.add_child(_card_head)
	_card_title = _label(22, Color(0.97, 0.94, 0.86))
	box.add_child(_card_title)
	_card_text = _label(15, Color(0.90, 0.90, 0.86))
	_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_text.custom_minimum_size.x = WIDTH
	box.add_child(_card_text)
	_card_foot = _label(12, Color(0.72, 0.74, 0.70, 0.7))
	_card_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(_card_foot)
	_card.modulate.a = 0.0
	_card.visible = false


func _show_card(head: String, title: String, text: String, foot: String) -> void:
	_card_head.text = head
	_card_title.text = title
	_card_text.text = text
	_card_foot.text = foot
	_card.visible = true
	_card.reset_size()
	var view := get_viewport().get_visible_rect().size
	_card.position = Vector2((view.x - _card.size.x) / 2.0, view.y - _card.size.y - 40.0)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_card, "modulate:a", 1.0, FADE_S)


func _hide_card() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_card, "modulate:a", 0.0, FADE_S)
	_tween.tween_callback(func() -> void: _card.visible = false)


func _label(size: int, colour: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
