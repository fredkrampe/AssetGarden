extends Node3D
## People and livestock (the rigged assets, `ag rig`, docs/rigging.md), kept round the camera as you walk:
##
## - Livestock: the animals placed in the sections whose model can graze (an AnimationPlayer with "Graze": sheep_01
##   and any rigged quadruped) come alive within HERD_M of you. Each grazes a while, then turns and walks a few
##   steps to another spot within WANDER_M of where it was placed (on open ground: nothing in the way, not
##   into water, not up a steep bank), and grazes again. Further off they stand still.
## - Villagers: people (PEOPLE, rigged humanoids) out on the walk paths by day (PEOPLE_H), fewer in poor weather,
##   none in rain or at night; PEOPLE_H are a midsummer's hours, laid over today's sunrise and sunset (daylight.gd
##   solar), so in midwinter they are out from about 9:05 till about 17:35. One of each model, so no two alike.
##   They come into being out of sight, COME_M from you, and walk the paths (keeping to the right of the way),
##   choosing their way at junctions as the walker does (world.gd _ways_from) and turning round where a path ends. Now and then one stops and stands a moment; two who
##   meet stop and talk; passing a free bench one may sit a while; and one about to walk into you stops, turns to you
##   and waits till you have moved on. Out of sight beyond LOST_M they go.
##   Those at the gathering on Fair Green of an evening (gathering.gd present()) are not out on the paths.
##
## How fast a model walks is read off its own walk (how far a foot travels in a step), so feet do not slide.
## Which way a model faces: people face +z (as every asset); an animal faces from its hips to its head bone.
## With the clock stopped (screenshots, benches) they are seeded.

const SURFACE_PATCH := preload("res://world/surface_patch.gd")
const DAYLIGHT := preload("res://world/daylight.gd")
const PEOPLE := ["villager_shepherd", "villager_farmwife", "villager_farmer", "villager_traveller"]
const VILLAGERS := 5
const PEOPLE_H := Vector2(6.5, 20.5)  # out from early morning till dusk, on a midsummer's day (shorter days: solar)
const RAMP_H := 0.6
const RECOUNT_S := 0.5
const COME_M := Vector2(30.0, 60.0)  # they appear this far from you, out of sight
const SEEN_COS := 0.55  # in view: within about 57 degrees of where you look
const LOST_M := 80.0
const KEEP_RIGHT_M := 0.45  # they walk this far to the right of the path's middle
const LOOK_AHEAD_M := 1.5  # they turn towards the path this far ahead (round corners smoothly)
const TURN_RATE := 4.0  # how fast they swing round (1/s)
const BLEND_S := 0.3  # one animation fades into the next over this long
const PAUSE_EVERY_S := Vector2(25.0, 80.0)
const PAUSE_S := Vector2(3.0, 8.0)
const TALK_M := 2.4  # two walking towards each other this near stop and talk
const TALK_S := Vector2(6.0, 14.0)
const TALK_AGAIN_S := 60.0
const GREET_M := 2.6  # one about to walk into you stops this near...
const GREET_AHEAD_COS := 0.5  # ...when you are ahead of it
const GREET_GO_M := 4.0  # ...and walks on when you are this far off...
const GREET_GIVE_UP_S := 10.0  # ...or, if you stay in its way this long, turns round and goes back
const LISTEN_S := 14.0  # talked to (Q, interactions.gd), one stops and talks to you this long...
const LISTEN_GO_M := 5.0  # ...or till you walk this far off
const BENCHES := ["bench_park", "bench_park_ornate"]
const BENCH_M := 4.5  # passing a free bench this near...
const SIT_CHANCE := 0.4  # ...one may sit on it
const SIT_S := Vector2(15.0, 45.0)
const SEAT_FRONT_M := 0.12  # where a sitter's feet are: this far in front of the bench's middle
const PERSON_WALK := Vector2(0.8, 1.6)  # m/s: the walk read off a model is kept within this
const STEP_UP_M := 0.6  # they walk up onto things this high (a bridge's end, a stepping stone)

const HERD_M := 70.0
const WANDER_M := 3.5
const GRAZE_S := Vector2(5.0, 16.0)
const STEP_M := Vector2(0.8, 2.5)
const BEAST_WALK := Vector2(0.3, 0.9)  # m/s
const BEAST_TURN := 1.2  # rad/s
const CLEAR_H := 0.45  # the way to a new spot must be clear at this height
const CLEAR_M := 0.7  # ...and this far beyond it

var world: Node3D  # world.gd: hour, weather_now(), clock_runs, _sections, _ways_from()
var lakes := []  # world.json "lakes"

var _rng := RandomNumberGenerator.new()
var _recount := 0.0
var _people_n := 0
var _people := []  # one dictionary per villager (_make_person)
var _away := {}  # model id -> true: at the gathering (gathering.gd), so not out on the paths
var _pieces: Array[Path3D] = []  # every walk piece
var _near: Array[Path3D] = []  # the pieces with somewhere COME_M from you (_recount_now)
var _benches := []  # [prop, seat point, facing yaw, taken by]
var _herd := []  # one dictionary per animal (_find_herd)
var _speeds := {}  # scene path -> walk speed read off it (m/s at scale 1)
var _patches := {}  # section instance id -> [[global inverse transform, half size, lift]...] (_surface_lift)


func _ready() -> void:
	if world.clock_runs:
		_rng.randomize()
	else:
		_rng.seed = 23
	for sec in world._sections.values():
		_pieces.append_array(sec.walk_pieces())
	_find_props()
	var models := []
	for id in PEOPLE:
		if ResourceLoader.exists("res://assets/%s.glb" % id):
			models.append("res://assets/%s.glb" % id)
	if not models.is_empty() and not _pieces.is_empty():
		for i in mini(VILLAGERS, models.size()):  # one of each: two the same walking together looks wrong
			_people.append(_make_person(models[i]))
	_recount_now()


func _process(delta: float) -> void:
	_recount -= delta
	if _recount <= 0.0:
		_recount = RECOUNT_S
		_recount_now()
	var cam := _camera_pos()
	for i in _people.size():
		_update_person(_people[i], i < _people_n and not _away.has(_people[i]["id"]), cam, delta)
	for b in _herd:
		_update_beast(b, cam, delta)


## What a photo can find here (photos.gd): [what, aim point, the node whose own collision does not count]:
## "villager" each one out, "talking" and "sitting" those doing so, "sheep" each animal near enough to move.
func photo_subjects() -> Array:
	var out := []
	for p in _people:
		if not p["out"]:
			continue
		var at: Vector3 = p["node"].global_position + Vector3.UP * (0.8 if p["state"] == "sit" else 1.1)
		out.append(["villager", at, null])
		if p["state"] in ["talk", "listen"]:
			out.append(["talking", at, null])
		elif p["state"] == "sit":
			out.append(["sitting", at, p["bench"][0] if p.get("bench") != null else null])
	for b in _herd:
		if b["state"] != "still" and is_instance_valid(b["prop"]):
			out.append(["sheep", b["prop"].global_position + Vector3.UP * 0.5, b["prop"]])
	return out


## Who can be talked to (interactions.gd): [[their node, model id]...] for each villager out, but not one on its
## way to or from a bench.
func talk_targets() -> Array:
	var out := []
	for p in _people:
		if p["out"] and p["state"] not in ["to_bench", "back"]:
			out.append([p["node"], p["id"]])
	return out


## Talked to: it stops and turns to you a while (one sitting stays sat); one it was talking with walks on.
func listen(node: Node3D) -> void:
	for p in _people:
		if p["node"] != node or not p["out"]:
			continue
		if p["state"] == "sit":
			p["t"] = maxf(p["t"], LISTEN_S)
			return
		if p["state"] == "talk" and p.get("with") != null and p["with"]["state"] == "talk":
			p["with"]["talk_wait"] = TALK_AGAIN_S
			_set_walking(p["with"])
		p["state"] = "listen"
		p["t"] = LISTEN_S
		_play(p, "Idle_Talking")
		return


func _recount_now() -> void:
	var w: Dictionary = world.weather_now()
	var cam := _camera_pos()
	_near.clear()
	for piece in _pieces:
		var e: Array = world._piece_ends(piece)
		if _flat(e[0], cam) < COME_M.y + e[2] or _flat(e[1], cam) < COME_M.y + e[2]:
			_near.append(piece)
	var out := _window(DAYLIGHT.solar(world.hour), PEOPLE_H)
	_people_n = roundi(_people.size() * out * clampf(float(w["birds"]) * 1.4, 0.0, 1.0))
	_away.clear()
	for n in world.get_children():
		if n.has_method("present"):  # gathering.gd: those round the fire on Fair Green
			for id in n.present():
				_away[id] = true


# -- villagers ----------------------------------------------------------------------------------------------

func _make_person(scene_path: String) -> Dictionary:
	var root := Node3D.new()
	root.visible = false
	add_child(root)
	var model := (load(scene_path) as PackedScene).instantiate() as Node3D
	for c in model.find_children("*", "CollisionObject3D", true, false):
		c.queue_free()  # no collision: it must not trip the walker or catch rays
	root.add_child(model)
	var ap := model.find_children("*", "AnimationPlayer", true, false)
	var p := {"node": root, "model": model, "ap": ap[0] if not ap.is_empty() else null, "out": false,
			  "state": "", "anim": "", "id": scene_path.get_file().get_basename()}
	p["speed"] = clampf(_walk_speed(scene_path, model, Vector3(0, 0, 1), ["ball_l", "ball_r", "foot_l", "foot_r"], 0.62),
			PERSON_WALK.x, PERSON_WALK.y)
	return p


func _update_person(p: Dictionary, wanted: bool, cam: Vector3, delta: float) -> void:
	var node: Node3D = p["node"]
	if not p["out"]:
		if wanted:
			_spawn_person(p, cam)
		return
	var d := _flat(node.global_position, cam)
	if d > LOST_M + 25.0 or (d > LOST_M and not _in_view(node.global_position, cam)) \
			or (not wanted and d > COME_M.x and not _in_view(node.global_position, cam)):
		_put_away(p)
		return
	p["t"] -= delta
	p["talk_wait"] -= delta
	match p["state"]:
		"walk":
			if d < GREET_M and _ahead_of(p, cam):
				p["state"] = "greet"
				p["t"] = GREET_GIVE_UP_S
				_play(p, "Idle")
			elif p["t"] <= 0.0:
				p["state"] = "pause"
				p["t"] = _rng.randf_range(PAUSE_S.x, PAUSE_S.y)
				_play(p, "Idle")
			elif not _try_talk(p) and not _try_bench(p):
				_walk_on(p, delta)
		"pause":
			if p["t"] <= 0.0:
				_set_walking(p)
		"greet":
			_turn_to(p, cam, delta)
			if p["t"] <= 0.0:
				p["dir"] = -p["dir"]
				_set_walking(p)
			elif d > GREET_GO_M:
				_set_walking(p)
		"listen":
			_turn_to(p, cam, delta)
			if p["t"] <= 0.0 or d > LISTEN_GO_M:
				p["talk_wait"] = TALK_AGAIN_S
				_set_walking(p)
		"talk":
			_turn_to(p, p["with"]["node"].global_position, delta)
			if p["t"] <= 0.0:
				p["talk_wait"] = TALK_AGAIN_S
				_set_walking(p)
		"to_bench":
			var b: Array = p["bench"]
			if _go_straight(p, b[1], delta):
				p["state"] = "sit"
				p["t"] = _rng.randf_range(SIT_S.x, SIT_S.y)
				node.rotation.y = b[2]
				var y := _floor_y(b[1])  # on the ground in front of the bench, not up on its seat
				if y != INF:
					node.global_position.y = y + _surface_lift(b[1])
				_play(p, "Sitting_Idle")
		"sit":
			if p["t"] <= 0.0:
				_free_bench(p)
				p["state"] = "back"
		"back":
			if _go_straight(p, p["left_at"], delta):
				_set_walking(p)


func _spawn_person(p: Dictionary, cam: Vector3) -> void:
	if _near.is_empty():
		return
	for attempt in 8:
		var piece: Path3D = _near[_rng.randi() % _near.size()]
		var e: Array = world._piece_ends(piece)
		var off := _rng.randf() * float(e[2])
		var at := piece.to_global(piece.curve.sample_baked(off))
		var d := _flat(at, cam)
		if d < COME_M.x or d > COME_M.y or (world.clock_runs and _in_view(at, cam)):
			continue
		if _taken_near(at, p):
			continue
		p.merge({"out": true, "path": piece, "offset": off, "dir": 1.0 if _rng.randf() < 0.5 else -1.0,
				 "talk_wait": _rng.randf_range(0.0, 20.0), "passed": {}}, true)
		var node: Node3D = p["node"]
		var spot := _path_spot(p, 0.0)
		var y := _floor_y(spot)
		node.global_position = _on_ground(spot, y if y != INF else spot.y)
		node.rotation.y = _yaw_along(p)
		node.visible = true
		_set_walking(p)
		if p["ap"] != null:
			p["ap"].seek(_rng.randf() * p["ap"].current_animation_length, true)
		return


func _put_away(p: Dictionary) -> void:
	p["out"] = false
	p["node"].visible = false
	_free_bench(p)
	if p["ap"] != null:
		p["ap"].stop()
	p["anim"] = ""


func _set_walking(p: Dictionary) -> void:
	p["state"] = "walk"
	p["t"] = _rng.randf_range(PAUSE_EVERY_S.x, PAUSE_EVERY_S.y)
	_play(p, "Walk")


## Along its walk piece; at the end on to the next (a way chosen at random, back only if there is no other).
func _walk_on(p: Dictionary, delta: float) -> void:
	var node: Node3D = p["node"]
	var length: float = p["path"].curve.get_baked_length()
	p["offset"] += p["dir"] * p["speed"] * delta
	if p["offset"] < 0.0 or p["offset"] > length:
		var end_point: Vector3 = p["path"].to_global(p["path"].curve.sample_baked(clampf(p["offset"], 0.0, length)))
		var ways: Array = world._ways_from(end_point, p["path"])
		if ways.is_empty():
			p["dir"] = -p["dir"]
			p["offset"] = clampf(p["offset"], 0.0, length)
		else:
			var w: Dictionary = ways[_rng.randi() % ways.size()]
			p["path"] = w["path"]
			p["offset"] = w["offset"]
			p["dir"] = w["dir"]
			p["passed"] = {}
	var to := _on_ground(_path_spot(p, 0.0), node.global_position.y)
	node.global_position = node.global_position.lerp(to, minf(1.0, 8.0 * delta))
	node.rotation.y = lerp_angle(node.rotation.y, _yaw_along(p), minf(1.0, TURN_RATE * delta))


## Where it walks `ahead` metres on along its way: the path's middle, KEEP_RIGHT_M to the right.
func _path_spot(p: Dictionary, ahead: float) -> Vector3:
	var path: Path3D = p["path"]
	var length := path.curve.get_baked_length()
	var o := clampf(p["offset"] + p["dir"] * ahead, 0.0, length)
	var a := path.to_global(path.curve.sample_baked(o))
	var b := path.to_global(path.curve.sample_baked(clampf(o + p["dir"] * 0.5, 0.0, length)))
	var fwd := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if fwd.length() < 0.01:
		return a
	fwd = fwd.normalized()
	return a + Vector3(-fwd.z, 0.0, fwd.x) * KEEP_RIGHT_M  # right of the way it walks (+z faces south, x east)


func _yaw_along(p: Dictionary) -> float:
	var here := _path_spot(p, 0.0)
	var there := _path_spot(p, LOOK_AHEAD_M)
	if _flat(here, there) < 0.05:
		return p["node"].rotation.y
	return atan2(there.x - here.x, there.z - here.z)  # the model faces +z


## Two walking villagers coming towards each other stop and talk a while.
func _try_talk(p: Dictionary) -> bool:
	if p["talk_wait"] > 0.0:
		return false
	var here: Vector3 = p["node"].global_position
	for q in _people:
		if q == p or not q["out"] or q["state"] != "walk" or q["talk_wait"] > 0.0:
			continue
		var there: Vector3 = q["node"].global_position
		if _flat(here, there) > TALK_M:
			continue
		if _facing(p).dot(_facing(q)) > -0.3:
			continue  # not coming towards each other
		var t := _rng.randf_range(TALK_S.x, TALK_S.y)
		for pair in [[p, q], [q, p]]:
			pair[0]["state"] = "talk"
			pair[0]["with"] = pair[1]
			pair[0]["t"] = t
			_play(pair[0], "Idle_Talking")
		return true
	return false


## Passing a free bench, perhaps sit on it a while (each bench is thought about once on each piece of path).
func _try_bench(p: Dictionary) -> bool:
	var here: Vector3 = p["node"].global_position
	for b in _benches:
		if b[3] != null or p["passed"].has(b[0]) or _flat(here, b[1]) > BENCH_M:
			continue
		p["passed"][b[0]] = true
		if _rng.randf() > SIT_CHANCE or _flat(b[1], _camera_pos()) < 3.0:
			continue
		b[3] = p
		b[0].set_meta("folk_seated", true)  # interactions.gd does not offer you a seat on it
		p["bench"] = b
		p["left_at"] = here
		p["state"] = "to_bench"
		return true
	return false


func _free_bench(p: Dictionary) -> void:
	var b = p.get("bench")
	if b != null and b[3] == p:
		b[3] = null
		if is_instance_valid(b[0]):
			b[0].remove_meta("folk_seated")
	p["bench"] = null


## Walks straight towards `goal`; true once there.
func _go_straight(p: Dictionary, goal: Vector3, delta: float) -> bool:
	var node: Node3D = p["node"]
	var to := Vector3(goal.x - node.global_position.x, 0.0, goal.z - node.global_position.z)
	if to.length() < 0.08:
		return true
	_play(p, "Walk")
	node.rotation.y = lerp_angle(node.rotation.y, atan2(to.x, to.z), minf(1.0, TURN_RATE * delta))
	var step := minf(to.length(), p["speed"] * delta)
	node.global_position = _on_ground(node.global_position + to.normalized() * step, node.global_position.y)
	return false


func _turn_to(p: Dictionary, at: Vector3, delta: float) -> void:
	var node: Node3D = p["node"]
	node.rotation.y = lerp_angle(node.rotation.y, atan2(at.x - node.global_position.x, at.z - node.global_position.z),
			minf(1.0, TURN_RATE * 0.6 * delta))


func _ahead_of(p: Dictionary, cam: Vector3) -> bool:
	var node: Node3D = p["node"]
	var to := Vector3(cam.x - node.global_position.x, 0.0, cam.z - node.global_position.z).normalized()
	return to.dot(_facing(p)) > GREET_AHEAD_COS


static func _facing(p: Dictionary) -> Vector3:
	var yaw: float = p["node"].rotation.y
	return Vector3(sin(yaw), 0.0, cos(yaw))  # the model faces +z


func _taken_near(at: Vector3, me: Dictionary) -> bool:
	for q in _people:
		if q != me and q["out"] and _flat(q["node"].global_position, at) < 8.0:
			return true
	return false


func _play(p: Dictionary, anim: String) -> void:
	var ap: AnimationPlayer = p.get("ap")
	if ap == null or p["anim"] == anim or not ap.has_animation(anim):
		return
	p["anim"] = anim
	ap.play(anim, BLEND_S)


# -- livestock ----------------------------------------------------------------------------------------------

func _find_props() -> void:
	var grazes := {}  # scene path -> it can graze
	for sec in world._sections.values():
		if not sec.has_node("Props"):
			continue
		for prop in sec.get_node("Props").get_children():
			if not prop is Node3D or prop.scene_file_path == "":
				continue
			var path: String = prop.scene_file_path
			var id := path.get_file().get_basename()
			if id in BENCHES:
				var front: Vector3 = prop.global_basis.z
				front.y = 0.0
				front = front.normalized()
				_benches.append([prop, prop.global_position + front * SEAT_FRONT_M, atan2(front.x, front.z), null])
				continue
			if not grazes.has(path):
				var aps: Array = prop.find_children("*", "AnimationPlayer", true, false)
				grazes[path] = not aps.is_empty() and aps[0].has_animation("Graze")
			if grazes[path]:
				_herd.append(_make_beast(prop))


func _make_beast(prop: Node3D) -> Dictionary:
	var ap: AnimationPlayer = prop.find_children("*", "AnimationPlayer", true, false)[0]
	var skel := prop.find_children("*", "Skeleton3D", true, false)
	var fwd := Vector3(0, 0, 1)
	var feet := []
	if not skel.is_empty():
		var s: Skeleton3D = skel[0]
		var hips := s.find_bone("hips")
		var head := s.find_bone("head")
		if hips >= 0 and head >= 0:
			var to_prop := prop.global_transform.affine_inverse() * s.global_transform
			var v := to_prop * s.get_bone_global_rest(head).origin - to_prop * s.get_bone_global_rest(hips).origin
			v.y = 0.0
			if v.length() > 0.01:
				fwd = v.normalized()
		for leg in ["leg_fl_lower", "leg_fr_lower", "leg_hl_lower", "leg_hr_lower"]:
			var b := s.find_bone(leg)
			while b >= 0 and s.get_bone_children(b).size() > 0:
				b = s.get_bone_children(b)[0]  # down to the hoof
			if b >= 0:
				feet.append(s.get_bone_name(b))
	var speed := clampf(_walk_speed(prop.scene_file_path, prop, fwd, feet, 0.5), BEAST_WALK.x, BEAST_WALK.y)
	var home := prop.global_position
	var floor_y := _floor_y(home)
	var bodies := []
	for c in prop.find_children("*", "CollisionObject3D", true, false):
		bodies.append(c.get_rid())
	return {"prop": prop, "ap": ap, "anim": "", "home": home, "lift": home.y - floor_y if floor_y != INF else 0.0,
			"facing": atan2(fwd.x, fwd.z), "speed": speed, "state": "still", "t": _rng.randf_range(0.0, GRAZE_S.y),
			"bodies": bodies}


func _update_beast(b: Dictionary, cam: Vector3, delta: float) -> void:
	var prop: Node3D = b["prop"]
	if not is_instance_valid(prop):
		return
	var near := _flat(prop.global_position, cam) < HERD_M
	if not near:
		if b["state"] != "still":
			b["state"] = "still"
			b["ap"].stop()
			b["anim"] = ""
		return
	b["t"] -= delta
	match b["state"]:
		"still":
			b["state"] = "graze"
			_play(b, "Graze")
			b["ap"].seek(_rng.randf() * b["ap"].current_animation_length, true)
		"graze":
			if b["t"] <= 0.0:
				var goal := _new_spot(b)
				if goal == Vector3.INF:
					b["t"] = _rng.randf_range(GRAZE_S.x, GRAZE_S.y) * 0.5
				else:
					b["goal"] = goal
					b["from_y"] = prop.global_position.y
					b["from"] = prop.global_position
					b["state"] = "walk"
					_play(b, "Walk")
		"walk":
			var goal: Vector3 = b["goal"]
			var to := Vector3(goal.x - prop.global_position.x, 0.0, goal.z - prop.global_position.z)
			if to.length() < 0.05:
				b["state"] = "graze"
				b["t"] = _rng.randf_range(GRAZE_S.x, GRAZE_S.y)
				_play(b, "Graze")
				return
			var want: float = atan2(to.x, to.z) - b["facing"]
			var turn := wrapf(want - prop.rotation.y, -PI, PI)
			prop.rotation.y += clampf(turn, -BEAST_TURN * delta, BEAST_TURN * delta)
			if absf(turn) < 0.45:  # facing near enough: step on (it walks on the spot while it turns)
				var step := minf(to.length(), b["speed"] * prop.scale.x * delta)
				var p: Vector3 = prop.global_position + to.normalized() * step
				var whole := _flat(b["from"], goal)
				var k := 1.0 - _flat(p, goal) / whole if whole > 0.01 else 1.0
				p.y = lerpf(b["from_y"], goal.y, clampf(k, 0.0, 1.0))
				prop.global_position = p


## Somewhere to walk to: STEP_M away, within WANDER_M of home, on open ground, the way there clear.
func _new_spot(b: Dictionary) -> Vector3:
	var prop: Node3D = b["prop"]
	var here := prop.global_position
	var space := get_world_3d().direct_space_state
	for attempt in 8:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(STEP_M.x, STEP_M.y)
		var spot := here + Vector3(cos(a), 0.0, sin(a)) * d
		if _flat(spot, b["home"]) > WANDER_M:
			continue
		var floor := _floor_at(spot.x, spot.z, here.y)
		if floor == Vector3.INF or absf(floor.y - (here.y - b["lift"])) > 0.6:
			continue
		var dir := (spot - here)
		dir.y = 0.0
		dir = dir.normalized()
		var ray := PhysicsRayQueryParameters3D.create(here + Vector3.UP * CLEAR_H,
				spot + dir * CLEAR_M + Vector3(0, floor.y - (here.y - b["lift"]) + CLEAR_H, 0))
		ray.exclude = b["bodies"]
		var hit := space.intersect_ray(ray)
		if not hit.is_empty() and hit["collider"].name != "Floor":
			continue
		return Vector3(spot.x, floor.y + b["lift"], spot.z)
	return Vector3.INF


# -- shared -------------------------------------------------------------------------------------------------

## How fast a model walks without its feet sliding: how far a foot moves forward and back in its "Walk"
## (along `fwd`, in the model's frame), over the share of the step it is on the ground (`stance`). Read once
## per scene, at scale 1.
func _walk_speed(scene_path: String, model: Node3D, fwd: Vector3, feet: Array, stance: float) -> float:
	if _speeds.has(scene_path):
		return _speeds[scene_path]
	var speed := 1.0
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	var skels := model.find_children("*", "Skeleton3D", true, false)
	if not aps.is_empty() and not skels.is_empty() and aps[0].has_animation("Walk"):
		var ap: AnimationPlayer = aps[0]
		var s: Skeleton3D = skels[0]
		var to_model := model.global_transform.affine_inverse() * s.global_transform
		var length := ap.get_animation("Walk").length
		var reach := 0.0
		ap.play("Walk")
		for foot in feet:
			var bone := s.find_bone(foot)
			if bone < 0:
				continue
			var lo := INF
			var hi := -INF
			for k in 24:
				ap.seek(length * k / 24.0, true)
				var along := fwd.dot(to_model * s.get_bone_global_pose(bone).origin)
				lo = minf(lo, along)
				hi = maxf(hi, along)
			reach = maxf(reach, hi - lo)
		ap.stop()
		if reach > 0.0 and length > 0.0:
			speed = reach / (stance * length) / maxf(model.global_transform.basis.get_scale().x, 0.01)
	_speeds[scene_path] = speed
	return speed


## `p` on whatever it walks on there: the first walkable surface (the ground, a bridge's deck, a stepping
## stone) below a little over knee height above `from_y` (where it is now), else the floor.
func _on_ground(p: Vector3, from_y: float) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, from_y + STEP_UP_M, p.z), Vector3(p.x, from_y - 3.0, p.z))
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and hit["normal"].y > 0.6:
		var on_floor: bool = hit["collider"].name == "Floor"
		return Vector3(p.x, hit["position"].y + (_surface_lift(p) if on_floor else 0.0), p.z)
	var y := _floor_y(p)
	return Vector3(p.x, y + _surface_lift(p) if y != INF else p.y, p.z)


## How far the ground drawn at `p` stands above the floor collider: a path or road surface (surface_patch.gd)
## is drawn a few centimetres above the ground it lies on, so feet put on the collider would sink into it.
func _surface_lift(p: Vector3) -> float:
	var sec: Node3D = world.section_at(p.x, p.z)
	if sec == null:
		return 0.0
	var key := sec.get_instance_id()
	if not _patches.has(key):
		var list := []
		for n in sec.find_children("*", "Node3D", true, false):
			if n.get_script() == SURFACE_PATCH and n.layer > 0:
				list.append([n.global_transform.affine_inverse(), n.size / 2.0,
						SURFACE_PATCH.DRAPE_LIFT_M + 0.01 * n.layer])  # as surface_patch.gd _draped()
		_patches[key] = list
	var lift := 0.0
	for patch in _patches[key]:
		var local: Vector3 = patch[0] * p
		if absf(local.x) <= patch[1].x and absf(local.z) <= patch[1].y:
			lift = maxf(lift, patch[2])
	return lift


func _floor_y(p: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 6.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	while not hit.is_empty() and hit["collider"].name != "Floor":
		ray.exclude = ray.exclude + [hit["rid"]]
		hit = get_world_3d().direct_space_state.intersect_ray(ray)
	return hit["position"].y if not hit.is_empty() else INF


## Open ground at (x, z): the floor, not too steep, not under water (INF if not).
func _floor_at(x: float, z: float, near_y: float) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(x, near_y + 30.0, z), Vector3(x, near_y - 60.0, z))
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit["normal"].y < 0.88 or hit["collider"].name != "Floor":
		return Vector3.INF
	var p: Vector3 = hit["position"]
	for lake in lakes:
		var r: Array = lake["rect"]
		if p.x > r[0] and p.x < r[2] and p.z > r[1] and p.z < r[3] and p.y < float(lake["level"]) + 0.08:
			return Vector3.INF
	return p


func _in_view(at: Vector3, cam: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var to := at + Vector3.UP - cam
	return to.normalized().dot(-camera.global_basis.z) > SEEN_COS


func _camera_pos() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return camera.global_position if camera != null else Vector3.ZERO


static func _window(h: float, from_to: Vector2) -> float:
	var since := fposmod(h - from_to.x, 24.0)
	var length := fposmod(from_to.y - from_to.x, 24.0)
	if since >= length:
		return 0.0
	return minf(smoothstep(0.0, RAMP_H, since), smoothstep(0.0, RAMP_H, length - since))


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
