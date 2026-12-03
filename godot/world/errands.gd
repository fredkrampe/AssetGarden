extends Node
## Errands (interactions.gd makes this; talk.gd offers them): now and then a villager asks a favour, one errand at
## a time. Three kinds:
##
## - deliver: take something to a place (a prop in a section: the shepherd's hut, the market stall, the anvil,
##   the mill, the shrine...), the nearest section that has one between NEAR_M and FAR_M off (else the nearest);
##   look at it there and Q leaves it;
## - stray: a ewe or a cow has wandered off to a section with grazing; it stands grazing in the open a little off
##   the path there (made when you come near), and Q sends it home: it walks off, and goes once out of sight;
## - message: tell another villager something; talk to them and they answer, and it is done.
##
## Done, you are given a small gift, kept with the errand. The journal (Tab, finds.gd) has a page for them: the
## errand on now and those done, with their gifts. Each villager's errands are asked in turn, the ones done
## least first. The errand on and those done are kept in user://errands.json.

const SAVE := "user://errands.json"
const NEAR_M := 60.0
const FAR_M := 260.0
const REACH_M := 4.5
const REACH := {"windmill": 10.0, "windmill_capped": 10.0, "watermill": 10.0, "shepherds_hut": 6.0,
	"stall_market": 5.0, "stall_market_awning": 5.0}  # bigger things, from their middle
const LOOK_DEG := 30.0
const STRAY_SPAWN_M := 140.0  # a stray is made when you come this near its section
const STRAY_FROM_PATH := Vector2(3.0, 12.0)  # it stands this far from the section's walk paths
const STRAY_CLEAR_M := 1.6  # nothing solid (a tree, a wall, a house) this near where a stray stands
const STRAY_REACH_M := 4.0
const LEAVE_S := 9.0  # a stray sent home walks off this long, and then goes once out of sight (at most LEAVE_MAX_S)
const LEAVE_MAX_S := 40.0
const LEAVE_SPEED := 0.7
const GRAZING := ["sheep_01", "sheep_02", "cow_01", "hay_bale_01", "gate_field_01", "scarecrow"]

## Villager -> their errands. Each: kind, title, `ask` (%s: the section), and what Q does and says there, the
## gift. deliver: `carry` (what you take), `to` (asset id -> how to name it), `leave` (the prompt), `done`. stray: `model`, `animal`,
## `leave`, `done`. message: `to` (the villager to tell), `tell` (the errand in the journal), `reply`.
const ERRANDS := {
	"villager_shepherd": [
		{"kind": "deliver", "title": "Milk for the lamb", "carry": "the milk", "to": {"shepherds_hut": "the shepherd's hut"},
			"ask": "I've a lamb being raised by hand at the shepherd's hut at %s, and I can't be in two places at once. Would you take this bottle of milk up there for me?",
			"leave": "Leave the milk for the lamb",
			"done": "You leave the bottle on the step of the hut. From inside comes a hungry, hopeful bleat.",
			"gift": "a horn button Tom carved"},
		{"kind": "stray", "title": "The wandering ewe", "model": "sheep_01", "animal": "the ewe",
			"ask": "One of my ewes has got out again. Last seen heading for %s. If you find her, send her home, would you?",
			"leave": "Send the ewe home",
			"done": "You wave your arms. The ewe gives you a long, offended look, then trots off home.",
			"gift": "a twist of fleece, for luck"},
		{"kind": "message", "title": "Cows in the top field", "to": "villager_farmer",
			"ask": "If you see young Will Garrow, tell him his cows have been in my top field again.",
			"tell": "Tell Will Garrow his cows have been in Tom's top field again.",
			"reply": "\"In Tom's field again? Those cows. Tell him I'll mend the wall this week. Probably.\"",
			"gift": "a sprig of heather from Tom's hat"},
	],
	"villager_farmwife": [
		{"kind": "deliver", "title": "Eggs for the market", "carry": "the eggs", "to": {"stall_market": "the market stall",
				"stall_market_awning": "the market stall"},
			"ask": "I promised a basket of eggs to the market stall at %s, and my legs aren't what they were. Would you take it for me? Mind you don't swing it.",
			"leave": "Leave the eggs at the stall",
			"done": "You set the basket down among the stall's wares. Not one egg broken. Martha would be proud.",
			"gift": "a honey cake wrapped in a cloth"},
		{"kind": "deliver", "title": "A letter to post", "carry": "the letter", "to": {"mailbox": "the post box"},
			"ask": "Here's a letter for my sister. Would you put it in the post box at %s for me? And no reading it.",
			"leave": "Post Martha's letter",
			"done": "The letter drops into the box with a soft thump. You did not read it. Well, only the first line.",
			"gift": "a pressed flower from Martha's garden"},
		{"kind": "message", "title": "The blue ribbon", "to": "villager_traveller",
			"ask": "If you see that traveller, Wren, ask her if she's brought the ribbon she promised me.",
			"tell": "Ask Wren Mallory about the ribbon she promised Martha.",
			"reply": "\"The ribbon! Tell Martha it's in my pack, the blue one. I'll bring it round, I promise.\"",
			"gift": "a length of blue ribbon Wren could spare"},
	],
	"villager_farmer": [
		{"kind": "deliver", "title": "The broken hinge", "carry": "the hinge", "to": {"anvil": "the anvil"},
			"ask": "My gate hinge has snapped clean through. Would you leave it by the anvil at %s? The smith knows it's coming.",
			"leave": "Leave the hinge by the anvil",
			"done": "You leave the broken hinge by the anvil, where the smith will see it. It's heavier than it looks.",
			"gift": "a lucky horseshoe nail"},
		{"kind": "deliver", "title": "Grain for the mill", "carry": "the grain", "to": {"windmill": "the mill", "windmill_capped": "the mill",
				"watermill": "the mill"},
			"ask": "Would you take this sack of grain to the mill at %s? It's a small one. Mostly.",
			"leave": "Leave the grain at the mill",
			"done": "You heave the sack down by the mill door. Your arms will remember this.",
			"gift": "a small loaf from the first of the flour"},
		{"kind": "stray", "title": "The runaway cow", "model": "cow_01", "animal": "the cow",
			"ask": "One of my cows has wandered off towards %s. She'll come home if someone just tells her to. Would you?",
			"leave": "Send the cow home",
			"done": "You give the cow a firm word and a pat on the rump. She sighs and plods off towards home.",
			"gift": "a little cheese, wrapped in leaves"},
	],
	"villager_traveller": [
		{"kind": "deliver", "title": "A candle for the road", "carry": "the candle", "to": {"wayside_shrine": "the shrine"},
			"ask": "Would you leave this candle at the wayside shrine at %s? For a safe road. I'd go myself, but I'm going the other way.",
			"leave": "Leave the candle at the shrine",
			"done": "You set the candle in the shrine. It's only a small thing, but the road feels a little friendlier.",
			"gift": "a copper coin from a faraway town"},
		{"kind": "deliver", "title": "A letter for the inn", "carry": "the letter", "to": {"sign_tavern": "the inn sign"},
			"ask": "I owe the innkeeper at %s a letter, and an apology. Would you leave this under the inn sign for me?",
			"leave": "Leave the letter at the inn",
			"done": "You tuck the letter under the inn sign. Whatever Wren did, it must have been memorable.",
			"gift": "a traveller's map, much folded"},
		{"kind": "message", "title": "Drovers on the pass", "to": "villager_shepherd",
			"ask": "If you see old Tom Hesketh, the shepherd, tell him the drovers are coming over the pass next week.",
			"tell": "Tell Tom Hesketh the drovers are coming over the pass next week.",
			"reply": "\"Next week? Then I'd best get the flock off the high ground. Thank Wren for me.\"",
			"gift": "a carved wooden whistle"},
	],
}
const NAMES := {"villager_shepherd": "Tom Hesketh", "villager_farmwife": "Martha Pike",
	"villager_farmer": "Will Garrow", "villager_traveller": "Wren Mallory"}

var world: Node3D

var active := {}  # the errand on: {"giver", "index", "section", "day", "stray": [x, y, z] once placed}
var done := []  # [{"giver", "index", "section", "day", "gift"}...]
var _stray: Node3D  # the stray animal standing in the world
var _leaving := []  # [[node, direction, seconds walked]...] strays walking off home
var _wait := 0.0


func _ready() -> void:
	_load()


func _process(delta: float) -> void:
	for l in _leaving.duplicate():
		var node: Node3D = l[0]
		l[2] += delta
		if not is_instance_valid(node) or l[2] > LEAVE_MAX_S or (l[2] > LEAVE_S and not _seen(node)):
			if is_instance_valid(node):
				node.queue_free()
			_leaving.erase(l)
			continue
		var p: Vector3 = node.global_position + l[1] * LEAVE_SPEED * delta
		var y := _floor_y(p)
		node.global_position = Vector3(p.x, y if y != INF else p.y, p.z)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	if _errand().get("kind", "") == "stray" and _stray == null:
		_place_stray()


## The errand on now: its definition, or {}.
func _errand() -> Dictionary:
	if active.is_empty():
		return {}
	var list: Array = ERRANDS.get(active["giver"], [])
	return list[active["index"]] if active["index"] < list.size() else {}


## A villager asks a favour: sets it on and returns what they say (with the section filled in), or "" if there is
## nothing they can ask here.
func offer(giver: String, at: Vector3) -> String:
	if not active.is_empty() or not ERRANDS.has(giver):
		return ""
	var list: Array = ERRANDS[giver]
	var order := range(list.size())
	order.sort_custom(func(a, b) -> bool: return _times_done(giver, a) < _times_done(giver, b))
	for i in order:
		var e: Dictionary = list[i]
		var section := ""
		match e["kind"]:
			"deliver":
				section = _nearest_with(e["to"].keys(), at)
			"stray":
				section = _nearest_with(GRAZING, at)
			"message":
				section = "-"
		if section == "":
			continue
		active = {"giver": giver, "index": i, "section": section, "day": world.day}
		_save()
		print("errands: %s for %s%s" % [e["title"], NAMES[giver], "" if section == "-" else " at " + section])
		return e["ask"] % _place(section) if e["ask"].contains("%s") else e["ask"]
	return ""


## The line that ends an offer's card: what the errand is, and where.
func offer_note() -> String:
	return "Errand: %s Tab shows it." % _what()


## Talking to the villager an errand's message is for: their answer, and it is done. "" if none is for them.
func message_for(id: String) -> String:
	var e := _errand()
	if e.get("kind", "") != "message" or e["to"] != id:
		return ""
	var gift := _finish()
	return "%s\n\nErrand done: %s. You are given %s." % [e["reply"], e["title"], gift]


## Talking to the giver while their errand is on: a reminder, or "".
func reminder(giver: String) -> String:
	if active.is_empty() or active["giver"] != giver:
		return ""
	return "\"Don't forget, now: %s.\"" % _what().trim_suffix(".")


## The errand's prop or stray looked at within reach: ["errand", node], or [].
func nearest(eye: Vector3, fwd: Vector3) -> Array:
	var e := _errand()
	if e.is_empty():
		return []
	var cos_look := cos(deg_to_rad(LOOK_DEG))
	if e["kind"] == "stray":
		if _stray == null or not is_instance_valid(_stray):
			return []
		var base := _stray.global_position
		if Vector2(base.x - eye.x, base.z - eye.z).length() > STRAY_REACH_M:
			return []
		return ["errand", _stray] if fwd.dot((base + Vector3.UP * 0.5 - eye).normalized()) > cos_look else []
	if e["kind"] != "deliver":
		return []
	var sec: Node3D = world._by_name.get(active["section"])
	if sec == null or Vector2(sec.position.x - eye.x, sec.position.z - eye.z).length() > 60.0:
		return []
	var holder := sec.get_node_or_null("Props")
	if holder == null:
		return []
	var best := []
	var best_dot := cos_look
	for prop in holder.get_children():
		if not prop is Node3D:
			continue
		var id: String = prop.scene_file_path.get_file().get_basename()
		if not e["to"].has(id):
			continue
		var base: Vector3 = prop.global_position
		if Vector2(base.x - eye.x, base.z - eye.z).length() > REACH.get(id, REACH_M):
			continue
		var dot := fwd.dot((base + Vector3.UP * 0.8 * prop.global_basis.get_scale().y - eye).normalized())
		if dot > best_dot:
			best_dot = dot
			best = ["errand", prop]
	return best


func prompt() -> String:
	return "Q  " + _errand().get("leave", "Do the errand")


## Doing it there (Q): the card, and it is done.
func act() -> Dictionary:
	var e := _errand()
	if e.is_empty():
		return {}
	if e["kind"] == "stray" and _stray != null:
		var away: Vector3 = _stray.global_position - world._walker.global_position
		away.y = 0.0
		away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
		_stray.rotation.y = atan2(away.x, away.z)
		_play(_stray, "Walk")
		_leaving.append([_stray, away, 0.0])
		_stray = null
	var gift := _finish()
	return {"head": "ERRAND DONE", "title": e["title"], "text": "%s\n\nFor %s. You are given %s." % [
		e["done"], NAMES[done[-1]["giver"]], gift]}


## The journal page (finds.gd): [title, [[head, text, gold?]...]].
func journal() -> Array:
	var rows := []
	var e := _errand()
	if not e.is_empty():
		rows.append(["Now: %s" % e["title"], "For %s: %s" % [NAMES[active["giver"]], _what()], true])
	elif done.is_empty():
		rows.append(["No errand yet", "Talk to the villagers. Now and then one will ask you a favour.", false])
	else:
		rows.append(["No errand now", "Talk to the villagers for another.", false])
	for i in range(done.size() - 1, -1, -1):
		var d: Dictionary = done[i]
		var list: Array = ERRANDS.get(d["giver"], [])
		if d["index"] >= list.size():
			continue
		rows.append([list[d["index"]]["title"], "For %s, on day %d. Given %s." % [NAMES.get(d["giver"], "someone"),
			int(d["day"]), d["gift"]], false])
	var n := done.size()
	return ["Errands   %d done" % n, rows]


func _what() -> String:
	var e := _errand()
	match e.get("kind", ""):
		"deliver":
			return "take %s to %s at %s." % [e.get("carry", "it"), e["to"].values()[0], _place(active["section"])]
		"stray":
			return "find %s near %s and send her home." % [e["animal"], _place(active["section"])]
		"message":
			return e["tell"].left(1).to_lower() + e["tell"].substr(1)
	return ""


func _finish() -> String:
	var e := _errand()
	var gift: String = e.get("gift", "their thanks")
	done.append({"giver": active["giver"], "index": active["index"], "section": active["section"], "day": world.day,
		"gift": gift})
	print("errands: done, %s" % e.get("title", ""))
	active = {}
	_save()
	return gift


func _times_done(giver: String, index: int) -> int:
	var n := 0
	for d in done:
		if d["giver"] == giver and d["index"] == index:
			n += 1
	return n


## The section with one of `ids` nearest `at` between NEAR_M and FAR_M off, else the nearest beyond the one you
## are in; "" if none.
func _nearest_with(ids: Array, at: Vector3) -> String:
	var here: Node3D = world.section_at(at.x, at.z)
	var best := ""
	var best_d := INF
	var fallback := ""
	var fallback_d := INF
	for name in world._by_name:
		var sec: Node3D = world._by_name[name]
		if sec == here or not _has_prop(sec, ids):
			continue
		var d := Vector2(sec.position.x - at.x, sec.position.z - at.z).length()
		if d >= NEAR_M and d <= FAR_M and d < best_d:
			best_d = d
			best = name
		if d < fallback_d:
			fallback_d = d
			fallback = name
	return best if best != "" else fallback


static func _has_prop(sec: Node3D, ids: Array) -> bool:
	var holder := sec.get_node_or_null("Props")
	if holder == null:
		return false
	for prop in holder.get_children():
		if prop is Node3D and ids.has(prop.scene_file_path.get_file().get_basename()):
			return true
	return false


static func _place(section: String) -> String:
	return section.capitalize()


## Makes the stray when you come near its section: on open ground a little off the walk paths, grazing.
func _place_stray() -> void:
	var e := _errand()
	var sec: Node3D = world._by_name.get(active["section"])
	var walker: Node3D = world.get("_walker")
	if sec == null or walker == null:
		return
	if Vector2(sec.position.x - walker.global_position.x, sec.position.z - walker.global_position.z).length() > STRAY_SPAWN_M:
		return
	var at := Vector3.INF
	if active.get("stray") is Array:
		var s: Array = active["stray"]
		at = Vector3(s[0], s[1], s[2])
	else:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(active["section"]) + int(active["day"])
		var pieces: Array = sec.walk_pieces()
		for attempt in 80:
			var p := sec.to_global(Vector3(rng.randf_range(-20.0, 20.0), 0.0, rng.randf_range(-20.0, 20.0)))
			var hit := _floor(p)
			if hit == Vector3.INF:
				continue
			var d := _path_distance(pieces, hit)
			if d >= STRAY_FROM_PATH.x and d <= STRAY_FROM_PATH.y and _clear(hit):
				at = hit
				break
		if at == Vector3.INF:
			return
		active["stray"] = [at.x, at.y, at.z]
		_save()
	var path := "res://assets/%s.glb" % e["model"]
	if not ResourceLoader.exists(path):
		return
	_stray = (load(path) as PackedScene).instantiate() as Node3D
	for c in _stray.find_children("*", "CollisionObject3D", true, false):
		c.queue_free()
	add_child(_stray)
	_stray.global_position = at
	_stray.rotation.y = hash(active["section"]) % 628 / 100.0
	_play(_stray, "Graze")
	print("errands: %s placed in %s" % [e["animal"], active["section"]])


## Nothing solid but the floor within STRAY_CLEAR_M of `at`, from the ground to head height.
func _clear(at: Vector3) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = STRAY_CLEAR_M
	shape.height = STRAY_CLEAR_M * 2.0 + 1.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis(), at + Vector3.UP * (STRAY_CLEAR_M + 0.7))  # its bottom 0.2 m above the ground
	for hit in world.get_world_3d().direct_space_state.intersect_shape(q, 8):
		if hit["collider"].name != "Floor":
			return false
	return true


## Is it in front of the camera, within 40 m?
func _seen(node: Node3D) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var to := node.global_position - cam.global_position
	return to.length() < 40.0 and (-cam.global_basis.z).dot(to.normalized()) > 0.5


static func _path_distance(pieces: Array, p: Vector3) -> float:
	var best := INF
	for piece in pieces:
		var c: Curve3D = piece.curve
		var q: Vector3 = piece.to_global(c.get_closest_point(piece.to_local(p)))
		best = minf(best, Vector2(q.x - p.x, q.z - p.z).length())
	return best


## Open floor at (p.x, p.z): not steep, not in a lake; INF if not.
func _floor(p: Vector3) -> Vector3:
	var space := world.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, 200.0, p.z), Vector3(p.x, -100.0, p.z))
	var hit := space.intersect_ray(ray)
	while not hit.is_empty() and hit["collider"].name != "Floor":
		ray.exclude = ray.exclude + [hit["rid"]]
		hit = space.intersect_ray(ray)
	if hit.is_empty() or hit["normal"].y < 0.9:
		return Vector3.INF
	var at: Vector3 = hit["position"]
	for lake in world.lakes:
		var r: Array = lake["rect"]
		if at.x > r[0] and at.x < r[2] and at.z > r[1] and at.z < r[3] and at.y < float(lake["level"]) + 0.3:
			return Vector3.INF
	return at


func _floor_y(p: Vector3) -> float:
	var at := _floor(p)
	return at.y if at != Vector3.INF else INF


static func _play(node: Node, anim: String) -> void:
	var aps := node.find_children("*", "AnimationPlayer", true, false)
	if aps.is_empty():
		return
	var ap: AnimationPlayer = aps[0]
	if ap.has_animation(anim):
		ap.play(anim, 0.3)


func _load() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not data is Dictionary:
		return
	if data.get("active") is Dictionary and not data["active"].is_empty():
		active = data["active"]
		active["index"] = int(active.get("index", 0))
	if data.get("done") is Array:
		for d in data["done"]:
			if d is Dictionary:
				d["index"] = int(d.get("index", 0))
				done.append(d)


func _save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"active": active, "done": done}, "\t"))
