extends Node3D
## Small wildlife that moves (the birds and bats are birds.gd's; beasts.gd extends this with more), kept round the
## camera as you walk:
##
## - Rabbits on open grass in the countryside, most at dawn and dusk (RABBIT_H), fewer at midday. They graze,
##   hop a few hops and graze again; come within ALERT_M and one sits up, within FLEE_M it bolts in long fast
##   hops for the nearest cover (a bush, a hedge, a fallen log) and is gone.
## - Squirrels by day round the trees, mostly in the woods: they forage in dashes and pauses near a tree,
##   now and then run to another; come within SQ_FLEE_M and one races to its tree and spirals up the trunk
##   out of sight.
## - Butterflies by day in sunshine (BUTTERFLY_H), fluttering round flowers, planters and bushes, settling on
##   them with their wings folded up, then moving on.
## - Fireflies after dusk (FIREFLY_H), blinking low over the grass.
## - Will-o'-wisps and fairies at night round the mystic places (MYSTIC: glowing mushrooms and flowers,
##   crystals, the moon well, dolmens...). Wisps drift and bob there; walk up and they come and circle you a
##   while, then float off ahead. Fairies flit and hover among the glowing things, now and then darting up to
##   look at you. The nearest wisp casts a little light.
## - Fish jumping in the lakes now and then (FISH_EVERY_S), with a ring of ripples where they go in.
##
## Rabbits and squirrels are models (rabbit_01, squirrel_01 in assets/); until they are built a rough stand-in
## made of spheres takes their place. Butterflies are wing cards (critter_wings.gdshader), the lights are
## glow quads (critter_glow.gdshader). How many are out follows the hour and the weather (weather.gd "birds" by
## day, "crickets" by night): none in rain. With the clock stopped (screenshots, benches) they are seeded.

const WINGS := preload("res://world/critter_wings.gdshader")
const GLOW := preload("res://world/critter_glow.gdshader")
const RIPPLE := preload("res://world/critter_ripple.gdshader")
const RABBIT_SCENE := "res://assets/rabbit_01.glb"
const SQUIRREL_SCENE := "res://assets/squirrel_01.glb"
const MODEL_TURN := PI  # the models face +z (gen.py face()); the critters here go towards -z
const MODEL_FACING := {"rabbit": PI / 2}  # how far a model's nose is turned off +z (rabbit_01 faces +x)
const RAMP_H := 0.4
const RECOUNT_S := 0.5

const RABBITS := 6
const RABBIT_H := [Vector2(4.8, 10.5), Vector2(15.5, 21.7)]  # most out then...
const RABBIT_MIDDAY := 0.35  # ...and this share of them in between
const RABBIT_COME_M := Vector2(16.0, 32.0)  # they appear this far from you (most ahead)
const RABBIT_LOST_M := 45.0
const ALERT_M := 13.0
const FLEE_M := 7.5
const HOP := [0.32, 0.75, 0.12]  # a grazing hop: seconds, metres, how high
const BOLT := [0.27, 1.5, 0.3]  # a fleeing one
const COVER := ["bush", "shrub", "hedge", "log_fallen", "fern", "tree_"]  # where a rabbit runs to
const COVER_M := 22.0

const SQUIRRELS := 4
const SQUIRREL_H := Vector2(6.0, 19.5)
const SQ_COME_M := Vector2(12.0, 30.0)
const SQ_LOST_M := 40.0
const SQ_FLEE_M := 9.0
const SQ_DASH := 2.6  # m/s foraging, in dashes...
const SQ_RUN := 5.0  # ...and racing for its tree
const SQ_CLIMB := 1.8  # m/s up the trunk
const SQ_GONE_M := 6.0  # gone into the crown this far up
const TRUNK_R := {"tree_oak_ancient": 0.95, "tree_oak": 0.38, "tree_birch": 0.17, "tree_fir": 0.28, "tree_dead": 0.26}
const TRUNK_LOW_M := 0.6  # a trunk is measured from its collision hull's points this low
const WOODS_SHARE := 0.8  # this share of squirrels come in the woods (theme), the rest by any tree

const BUTTERFLIES := 12
const BUTTERFLY_H := Vector2(8.5, 18.5)
const FLOWERS := ["flower", "planter", "foxglove", "beehive", "bush", "shrub"]
const BF_NEAR_M := Vector2(6.0, 26.0)
const BF_LOST_M := 34.0
const BF_COLOURS := [Color(0.98, 0.97, 0.9), Color(0.97, 0.85, 0.25), Color(0.95, 0.5, 0.12), Color(0.55, 0.16, 0.12),
		Color(0.45, 0.6, 0.95), Color(0.97, 0.94, 0.55)]

const FIREFLIES := 48
const FIREFLY_H := Vector2(20.4, 23.8)
const FF_NEAR_M := 28.0
const FF_COLOUR := Color(0.75, 1.0, 0.35)

const WISPS := 5
const FAIRIES := 6
const GLOW_H := Vector2(20.6, 5.2)  # wisps, at night
const FAIRY_H := Vector2(19.6, 6.0)  # fairies, from dusk to dawn
const MYSTIC := ["mushrooms_glow", "lantern_mote", "lantern_spirit", "crystal", "flower_glow", "well_moon", "dolmen",
		"obelisk", "pedestal_orb", "cauldron"]
const MYSTIC_M := 40.0  # wisps and fairies are out round mystic things this near you
const WISP_DRAW_M := 10.0  # walk this close to a wisp and it comes to you
const WISP_COLOUR := Color(0.6, 0.85, 1.0)
const FAIRY_COLOURS := [Color(1.0, 0.6, 0.85), Color(1.0, 0.85, 0.45), Color(0.7, 1.0, 0.8), Color(0.75, 0.7, 1.0)]

const FISH_EVERY_S := Vector2(5.0, 16.0)
const FISH_H := Vector2(5.0, 21.5)
const FISH_NEAR_M := Vector2(7.0, 38.0)
const FISH_S := 0.75  # in the air this long
const RING_S := 1.4

var world: Node3D  # world.gd: hour, weather, weather_now(), clock_runs, section_at(), _sections
var lakes := []  # world.json "lakes"

var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _recount := 0.0
var _trunk_cache := {}  # tree scene path -> [trunk base in its frame, radius] (_trunk)
var _cover := {}  # cells (CELL_M) of cover spots (Vector3)
var _trees := {}  # cells of [trunk base, trunk radius, in the woods]
var _flowers := {}  # cells of flower tops (Vector3)
var _mystic := {}  # cells of mystic things (Vector3, their tops)
var _rabbits := []
var _squirrels := []
var _rabbit_n := 0  # how many may be out now
var _squirrel_n := 0
var _bf: MultiMesh
var _bfs := []
var _bf_n := 0
var _ff: MultiMesh
var _ffs := []
var _ff_n := 0
var _wisp_mm: MultiMesh
var _wisps := []
var _wisp_n := 0
var _wisp_light: OmniLight3D
var _fairy_mm: MultiMesh
var _fairy_glow: MultiMesh
var _fairies := []
var _fairy_n := 0
var _fish: Node3D
var _fish_t := -1.0  # where the jumping fish is in its jump (0-1), or -1
var _fish_from := Vector3.ZERO
var _fish_dir := Vector3.FORWARD
var _fish_wait := 3.0
var _rings := []  # [MeshInstance3D, its material, t]
var _fish_f := 0.0

const CELL_M := 16.0


func _ready() -> void:
	if world.clock_runs:
		_rng.randomize()
	else:
		_rng.seed = 11
	_find_things()
	for i in RABBITS:
		_rabbits.append({"node": _creature(RABBIT_SCENE, "rabbit"), "out": false, "wait": _rng.randf_range(0.0, 2.0)})
	for i in SQUIRRELS:
		_squirrels.append({"node": _creature(SQUIRREL_SCENE, "squirrel"), "out": false, "wait": _rng.randf_range(0.0, 3.0)})
	_bf = _multimesh(_wing_mesh(0.11, 0.065), BUTTERFLIES, 0.0)
	for i in BUTTERFLIES:
		_bf.set_instance_color(i, BF_COLOURS[_rng.randi() % BF_COLOURS.size()])
		_bfs.append({"out": false, "phase": _rng.randf(), "seed": _rng.randf() * 100.0, "scale": _rng.randf_range(0.8, 1.25)})
	_ff = _glow_multimesh(FIREFLIES, 0.14, 1.6, 0.5)
	for i in FIREFLIES:
		_ffs.append({"out": false, "phase": _rng.randf(), "rate": _rng.randf_range(0.18, 0.4), "seed": _rng.randf() * 100.0})
	_wisp_mm = _glow_multimesh(WISPS, 0.8, 1.3, 1.1)
	for i in WISPS:
		_wisps.append({"out": false, "seed": _rng.randf() * 100.0, "a": 0.0})
	_wisp_light = OmniLight3D.new()
	_wisp_light.light_color = WISP_COLOUR
	_wisp_light.omni_range = 5.0
	_wisp_light.light_energy = 0.0
	_wisp_light.shadow_enabled = false
	add_child(_wisp_light)
	_fairy_mm = _multimesh(_wing_mesh(0.07, 0.045), FAIRIES, 2.5)
	_fairy_glow = _glow_multimesh(FAIRIES, 0.3, 1.5, 0.8)
	for i in FAIRIES:
		var c: Color = FAIRY_COLOURS[i % FAIRY_COLOURS.size()]
		_fairy_mm.set_instance_color(i, c)
		_fairies.append({"out": false, "seed": _rng.randf() * 100.0, "colour": c, "phase": _rng.randf()})
	_fish = _fish_mesh()
	_fish.visible = false
	add_child(_fish)
	for k in 2:
		var mat := ShaderMaterial.new()
		mat.shader = RIPPLE
		var q := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(1.6, 1.6)
		q.mesh = pm
		q.material_override = mat
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.visible = false
		add_child(q)
		_rings.append([q, mat, 1.0])
	_recount_now()


func _process(delta: float) -> void:
	_t += delta
	_recount -= delta
	if _recount <= 0.0:
		_recount = RECOUNT_S
		_recount_now()
	var cam := _camera_pos()
	for i in RABBITS:
		_update_rabbit(_rabbits[i], i < _rabbit_n, cam, delta)
	for i in SQUIRRELS:
		_update_squirrel(_squirrels[i], i < _squirrel_n, cam, delta)
	_update_butterflies(cam, delta)
	_update_fireflies(cam, delta)
	_update_wisps(cam, delta)
	_update_fairies(cam, delta)
	_update_fish(cam, delta)


func _recount_now() -> void:
	var w: Dictionary = world.weather_now()
	var h: float = world.hour
	var day: float = w["birds"]
	var night: float = w["crickets"]
	var rf := maxf(maxf(_window(h, RABBIT_H[0]), _window(h, RABBIT_H[1])),
			RABBIT_MIDDAY * _window(h, Vector2(RABBIT_H[0].x, RABBIT_H[1].y)))
	_rabbit_n = roundi(RABBITS * rf * day)
	_squirrel_n = roundi(SQUIRRELS * _window(h, SQUIRREL_H) * day)
	var sun := 1.0 if world.weather == "fair" else (0.25 if world.weather == "overcast" else 0.0)
	_bf_n = roundi(BUTTERFLIES * _window(h, BUTTERFLY_H) * day * sun) if not _flowers.is_empty() else 0
	_ff_n = roundi(FIREFLIES * _window(h, FIREFLY_H) * night)
	_wisp_n = roundi(WISPS * _window(h, GLOW_H) * maxf(night, 0.5 * day)) if not _mystic.is_empty() else 0
	_fairy_n = roundi(FAIRIES * _window(h, FAIRY_H) * maxf(night, 0.5 * day)) if not _mystic.is_empty() else 0
	_fish_f = _window(h, FISH_H) * maxf(day, 0.3) if not lakes.is_empty() else 0.0


static func _window(h: float, from_to: Vector2) -> float:
	var since := fposmod(h - from_to.x, 24.0)
	var length := fposmod(from_to.y - from_to.x, 24.0)
	if since >= length:
		return 0.0
	return minf(smoothstep(0.0, RAMP_H, since), smoothstep(0.0, RAMP_H, length - since))


func _camera_pos() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return camera.global_position if camera != null else Vector3.ZERO


func _camera_fwd() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var f := -camera.global_basis.z if camera != null else Vector3(0, 0, -1)
	f.y = 0.0
	return f.normalized() if f.length() > 0.001 else Vector3(0, 0, -1)


# -- where things are ---------------------------------------------------------------------------------------

func _find_things() -> void:
	for section in world._sections.values():
		var woods := String(section.theme).contains("woods")
		for group in ["Props", "Boundaries"]:
			if not section.has_node(group):
				continue
			for prop in section.get_node(group).get_children():
				if not prop is Node3D:
					continue
				var id: String = prop.scene_file_path.get_file().get_basename() if prop.scene_file_path != "" \
						else String(prop.name)
				var at: Vector3 = prop.global_position
				for word in COVER:
					if id.contains(word):
						_add(_cover, at)
						break
				if id.begins_with("tree_"):
					var trunk := _trunk(prop)
					if trunk.is_empty():
						var r := 0.3
						for k in TRUNK_R:
							if id.begins_with(k):
								r = TRUNK_R[k]
								break
						trunk = [at, r * prop.scale.x]
					_add(_trees, [trunk[0], trunk[1], woods])
				for word in FLOWERS:
					if id.contains(word):
						var top := 0.5 if word in ["flower", "foxglove"] else (0.9 if word == "planter" else 1.1)
						_add(_flowers, at + Vector3(0, top * prop.scale.y, 0))
						break
				for word in MYSTIC:
					if id.contains(word):
						_add(_mystic, at + Vector3(0, 0.3, 0))
						break


## Where a tree's trunk stands and how thick it is ([base, radius], world frame), from the low part of its
## collision hull (the hull wraps the whole tree, so its middle is not the trunk's); [] if it has none.
func _trunk(prop: Node3D) -> Array:
	var key := prop.scene_file_path
	if not _trunk_cache.has(key):
		_trunk_cache[key] = []
		for c in prop.find_children("*", "CollisionShape3D", true, false):
			if not c.shape is ConvexPolygonShape3D:
				continue
			var lo := Vector3.INF
			var hi := -Vector3.INF
			for q in (c.shape as ConvexPolygonShape3D).points:
				if q.y < TRUNK_LOW_M:
					lo = lo.min(q)
					hi = hi.max(q)
			if lo != Vector3.INF:
				var local: Transform3D = prop.global_transform.affine_inverse() * c.global_transform
				_trunk_cache[key] = [local * Vector3((lo.x + hi.x) / 2.0, 0.0, (lo.z + hi.z) / 2.0),
						minf(hi.x - lo.x, hi.z - lo.z) / 2.0]
			break
	var t: Array = _trunk_cache[key]
	if t.is_empty():
		return []
	return [prop.global_transform * t[0], clampf(float(t[1]) * prop.scale.x, 0.12, 1.2)]


static func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL_M), floori(p.z / CELL_M))


func _add(cells: Dictionary, thing) -> void:
	var p: Vector3 = thing[0] if thing is Array else thing
	var c := _cell(p)
	if not cells.has(c):
		cells[c] = []
	cells[c].append(thing)


## Everything in `cells` within `radius` of `at` (roughly: the cells it touches).
static func _near(cells: Dictionary, at: Vector3, radius: float) -> Array:
	var out := []
	var c0 := _cell(at - Vector3(radius, 0, radius))
	var c1 := _cell(at + Vector3(radius, 0, radius))
	for x in range(c0.x, c1.x + 1):
		for z in range(c0.y, c1.y + 1):
			out.append_array(cells.get(Vector2i(x, z), []))
	return out


## The open ground at (x, z): a point on a section's floor that is not under a prop, a roof or water, and not
## steep; Vector3.INF if there is none.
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


## A random spot `near` metres (between the two) from `cam`, most of them ahead (`ahead` share).
func _ring_spot(cam: Vector3, near: Vector2, ahead: float) -> Vector2:
	var fwd := _camera_fwd()
	var a := atan2(fwd.z, fwd.x) + (_rng.randf_range(-0.9, 0.9) if _rng.randf() < ahead else _rng.randf() * TAU)
	var d := _rng.randf_range(near.x, near.y)
	return Vector2(cam.x + cos(a) * d, cam.z + sin(a) * d)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _yaw_to(from: Vector3, to: Vector3) -> float:
	return atan2(-(to.x - from.x), -(to.z - from.z))


# -- rabbits ------------------------------------------------------------------------------------------------

func _update_rabbit(r: Dictionary, wanted: bool, cam: Vector3, delta: float) -> void:
	var node: Node3D = r["node"]
	if not r["out"]:
		node.visible = false
		r["wait"] -= delta
		if wanted and r["wait"] <= 0.0:
			r["wait"] = 1.5
			_spawn_rabbit(r, cam)
		return
	var d := _flat(cam, r["at"])
	if d > RABBIT_LOST_M or (not wanted and d > 25.0):
		r["out"] = false
		r["wait"] = _rng.randf_range(1.0, 4.0)
		return
	if r["state"] != "bolt" and d < FLEE_M:
		_bolt(r, cam)
	match r["state"]:
		"graze", "alert":
			r["wait"] -= delta
			if d < ALERT_M:
				r["state"] = "alert"
				r["yaw"] = lerp_angle(r["yaw"], _yaw_to(r["at"], cam) + PI * 0.5, 1.0 - exp(-2.0 * delta))
			elif r["state"] == "alert" and d > ALERT_M + 3.0:
				r["state"] = "graze"
			elif r["wait"] <= 0.0:
				r["state"] = "hop"
				r["hops"] = _rng.randi_range(1, 4)
				r["yaw"] += _rng.randf_range(-1.2, 1.2)
				_next_hop(r, HOP)
		"hop", "bolt":
			var hop: Array = HOP if r["state"] == "hop" else BOLT
			r["t"] += delta / hop[0]
			if r["t"] >= 1.0:
				r["at"] = r["to"]
				r["hops"] -= 1
				if r["state"] == "bolt" and (r["hops"] <= 0 or _flat(r["at"], r["goal"]) < 0.8):
					r["out"] = false  # into the cover, gone
					r["wait"] = _rng.randf_range(8.0, 18.0)
					return
				if r["hops"] <= 0:
					r["state"] = "graze"
					r["wait"] = _rng.randf_range(2.0, 7.0)
				else:
					if r["state"] == "bolt":
						r["yaw"] = _yaw_to(r["at"], r["goal"])
					else:
						r["yaw"] += _rng.randf_range(-0.4, 0.4)
					_next_hop(r, hop)
	_pose_rabbit(r)


func _spawn_rabbit(r: Dictionary, cam: Vector3) -> void:
	for k in 12:
		var s := _ring_spot(cam, RABBIT_COME_M, 0.7)
		var sec: Node3D = world.section_at(s.x, s.y)
		if sec == null or not String(sec.theme).contains("countryside"):
			continue
		var p := _floor_at(s.x, s.y, cam.y)
		if p == Vector3.INF:
			continue
		r.merge({"out": true, "at": p, "to": p, "from": p, "t": 0.0, "state": "graze", "hops": 0,
				"wait": _rng.randf_range(1.0, 6.0), "yaw": _rng.randf() * TAU, "nibble": _rng.randf() * TAU,
				"goal": p}, true)
		r["node"].visible = true
		return


## Sets off on the next hop `hop` ([seconds, metres, height]) the way it faces; turns aside if that is blocked.
func _next_hop(r: Dictionary, hop: Array) -> void:
	var at: Vector3 = r["at"]
	for k in 5:
		var yaw: float = r["yaw"] + (0.0 if k == 0 else _rng.randf_range(-1.6, 1.6))
		var to := _floor_at(at.x - sin(yaw) * hop[1], at.z - cos(yaw) * hop[1], at.y)
		if to != Vector3.INF and absf(to.y - at.y) < 0.6:
			r["yaw"] = yaw
			r["from"] = at
			r["to"] = to
			r["t"] = 0.0
			return
	r["from"] = at  # boxed in: hop on the spot
	r["to"] = at
	r["t"] = 0.0


func _bolt(r: Dictionary, cam: Vector3) -> void:
	var at: Vector3 = r["at"]
	var away := Vector3(at.x - cam.x, 0, at.z - cam.z).normalized()
	var best := at + away * 16.0
	var best_d := INF
	for c in _near(_cover, at, COVER_M):
		var off := Vector3(c.x - at.x, 0, c.z - at.z)
		var d := off.length()
		if d < COVER_M and d > 1.0 and off.normalized().dot(away) > 0.2 and d < best_d:
			best_d = d
			best = c
	r["goal"] = best
	r["state"] = "bolt"
	r["hops"] = ceili(_flat(at, best) / BOLT[1]) + 2
	r["yaw"] = _yaw_to(at, best)
	_next_hop(r, BOLT)


func _pose_rabbit(r: Dictionary) -> void:
	var node: Node3D = r["node"]
	var p: Vector3
	var squash := 1.0
	var pitch := 0.0
	if r["state"] == "hop" or r["state"] == "bolt":
		var hop: Array = HOP if r["state"] == "hop" else BOLT
		var t: float = clampf(r["t"], 0.0, 1.0)
		p = r["from"].lerp(r["to"], t) + Vector3.UP * sin(PI * t) * hop[2]
		squash = 1.0 + 0.18 * sin(PI * t) - 0.12 * maxf(0.0, 1.0 - t * 6.0)
		pitch = -0.35 * cos(PI * t)  # nose up taking off, down landing
	else:
		p = r["at"]
		if r["state"] == "alert":
			pitch = -0.45  # sat up on its haunches
			p += Vector3.UP * 0.05
			squash = 1.12
		else:  # grazing: the nose goes down now and then
			r["nibble"] += get_process_delta_time()
			pitch = 0.25 * maxf(0.0, sin(r["nibble"] * 1.3))
	node.global_position = p
	node.rotation = Vector3(pitch, r["yaw"], 0.0)
	node.scale = Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash))


# -- squirrels ----------------------------------------------------------------------------------------------

func _update_squirrel(s: Dictionary, wanted: bool, cam: Vector3, delta: float) -> void:
	var node: Node3D = s["node"]
	if not s["out"]:
		node.visible = false
		s["wait"] -= delta
		if wanted and s["wait"] <= 0.0:
			s["wait"] = 1.5
			_spawn_squirrel(s, cam)
		return
	var d := _flat(cam, s["at"])
	if d > SQ_LOST_M or (not wanted and d > 25.0):
		s["out"] = false
		s["wait"] = _rng.randf_range(1.0, 4.0)
		return
	var tree: Array = s["tree"]
	var trunk: Vector3 = tree[0]
	if s["state"] != "race" and s["state"] != "climb" and d < SQ_FLEE_M:
		s["state"] = "race"
	match s["state"]:
		"pause":
			s["wait"] -= delta
			if s["wait"] <= 0.0:
				var a := _rng.randf() * TAU
				var goal := Vector3.INF
				if _rng.randf() < 0.18:  # off to another tree near by
					var others := _near(_trees, trunk, 9.0).filter(func(t): return t[0] != trunk)
					if not others.is_empty():
						s["tree"] = others[_rng.randi() % others.size()]
						trunk = s["tree"][0]
				var dist := _rng.randf_range(1.0, 4.0) + float(s["tree"][1])
				goal = _floor_at(trunk.x + cos(a) * dist, trunk.z + sin(a) * dist, s["at"].y)
				if goal != Vector3.INF:
					s["goal"] = goal
					s["state"] = "dash"
				else:
					s["wait"] = 0.5
		"dash":
			if _run_to(s, s["goal"], SQ_DASH, delta):
				s["state"] = "pause"
				s["wait"] = _rng.randf_range(0.6, 2.8)
		"race":
			var foot: Vector3 = trunk + Vector3(s["at"].x - trunk.x, 0, s["at"].z - trunk.z).normalized() * float(tree[1])
			foot.y = s["at"].y
			if _run_to(s, foot, SQ_RUN, delta):
				s["state"] = "climb"
				s["angle"] = atan2(s["at"].z - trunk.z, s["at"].x - trunk.x)
				s["up"] = 0.0
		"climb":
			s["angle"] += delta * 2.2
			s["up"] += delta * SQ_CLIMB
			if s["up"] > SQ_GONE_M:
				s["out"] = false
				s["wait"] = _rng.randf_range(10.0, 22.0)
				return
	_pose_squirrel(s, delta)


func _spawn_squirrel(s: Dictionary, cam: Vector3) -> void:
	var woods := _rng.randf() < WOODS_SHARE
	var picks := _near(_trees, cam, SQ_COME_M.y).filter(func(t):
		var d := _flat(cam, t[0])
		return d > SQ_COME_M.x and d < SQ_COME_M.y and (t[2] or not woods))
	for k in mini(8, picks.size()):
		var tree: Array = picks[_rng.randi() % picks.size()]
		var a := _rng.randf() * TAU
		var dist := float(tree[1]) + _rng.randf_range(1.5, 4.5)
		var p := _floor_at(tree[0].x + cos(a) * dist, tree[0].z + sin(a) * dist, cam.y)
		if p == Vector3.INF:
			continue
		s.merge({"out": true, "at": p, "tree": tree, "state": "pause", "wait": _rng.randf_range(0.5, 2.0),
				"yaw": _rng.randf() * TAU, "goal": p, "angle": 0.0, "up": 0.0, "bob": 0.0}, true)
		s["node"].visible = true
		return


## Runs `s` towards `goal` on the ground at `speed`; true once it is there.
func _run_to(s: Dictionary, goal: Vector3, speed: float, delta: float) -> bool:
	var at: Vector3 = s["at"]
	var off := Vector3(goal.x - at.x, 0, goal.z - at.z)
	var step := speed * delta
	s["bob"] += delta * speed * 4.0
	if off.length() <= step:
		s["at"] = goal
		return true
	s["yaw"] = _yaw_to(at, goal)
	var next := at + off.normalized() * step
	next.y = lerpf(at.y, goal.y, step / off.length())
	s["at"] = next
	return false


func _pose_squirrel(s: Dictionary, delta: float) -> void:
	var node: Node3D = s["node"]
	if s["state"] == "climb":
		var trunk: Vector3 = s["tree"][0]
		var r: float = float(s["tree"][1]) + 0.06
		var a: float = s["angle"]
		var out := Vector3(cos(a), 0, sin(a))
		node.global_position = Vector3(trunk.x, s["at"].y + s["up"], trunk.z) + out * r
		# nose up the trunk, back to the outside, leaning round the way it spirals
		var up := Vector3.UP.lerp(Vector3(-sin(a), 0, cos(a)), 0.35).normalized()
		var z := -up
		var x := out.cross(z).normalized()
		node.global_basis = Basis(x, z.cross(x), z)
		node.scale = Vector3.ONE
		return
	var p: Vector3 = s["at"]
	var moving: bool = s["state"] == "dash" or s["state"] == "race"
	if moving:
		p += Vector3.UP * absf(sin(s["bob"])) * 0.05
	node.global_position = p
	node.rotation = Vector3(-0.2 if not moving else 0.0, s["yaw"], 0.0)  # sat up a little while it pauses
	node.scale = Vector3.ONE


# -- butterflies --------------------------------------------------------------------------------------------

func _update_butterflies(cam: Vector3, delta: float) -> void:
	_bf.visible_instance_count = BUTTERFLIES  # hidden ones are scaled to nothing
	for i in BUTTERFLIES:
		var b: Dictionary = _bfs[i]
		if not b["out"] or _flat(cam, b["home"]) > BF_LOST_M or i >= _bf_n:
			b["out"] = false
			if i < _bf_n:
				_spawn_butterfly(b, cam)
			if not b["out"]:
				_bf.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -1000, 0)))
				continue
		b["wait"] -= delta
		if b["wait"] <= 0.0:
			if b["rest"]:
				b["rest"] = false
				b["wait"] = _rng.randf_range(4.0, 11.0)
			elif _rng.randf() < 0.45:  # settle on its flower
				b["rest"] = true
				b["wait"] = _rng.randf_range(2.0, 6.0)
			else:  # off to another flower near by
				var near := _near(_flowers, b["home"], 8.0)
				if not near.is_empty():
					b["home"] = near[_rng.randi() % near.size()]
				b["wait"] = _rng.randf_range(4.0, 10.0)
		var home: Vector3 = b["home"]
		var k: float = _t * 1.0 + b["seed"]
		var target := home + Vector3.UP * 0.05
		if not b["rest"]:
			target = home + Vector3(sin(k * 1.3) * 1.2 + sin(k * 3.1) * 0.4, 0.5 + 0.35 * sin(k * 2.3) + 0.15 * sin(k * 7.0),
					cos(k * 1.1) * 1.2 + sin(k * 2.7) * 0.4)
		var pos: Vector3 = b["pos"]
		var was := pos
		pos = pos.lerp(target, 1.0 - exp(-(5.0 if b["rest"] else 2.5) * delta))
		b["pos"] = pos
		var vel := (pos - was) / maxf(delta, 0.001)
		if Vector2(vel.x, vel.z).length() > 0.05:
			b["yaw"] = lerp_angle(b["yaw"], atan2(-vel.x, -vel.z), 1.0 - exp(-6.0 * delta))
		b["phase"] += delta * (9.0 if not b["rest"] else 0.6)
		var basis := Basis(Vector3.UP, b["yaw"]).scaled(Vector3.ONE * b["scale"])
		_bf.set_instance_transform(i, Transform3D(basis, pos))
		_bf.set_instance_custom_data(i, Color(b["phase"], 0.75 if not b["rest"] else 0.35,
				0.05 if not b["rest"] else 1.1, 0.0))


func _spawn_butterfly(b: Dictionary, cam: Vector3) -> void:
	var picks := _near(_flowers, cam, BF_NEAR_M.y).filter(func(f):
		var d := _flat(cam, f)
		return d > BF_NEAR_M.x and d < BF_NEAR_M.y)
	if picks.is_empty():
		return
	var home: Vector3 = picks[_rng.randi() % picks.size()]
	b.merge({"out": true, "home": home, "pos": home + Vector3(_rng.randf_range(-1, 1), 0.6, _rng.randf_range(-1, 1)),
			"rest": false, "wait": _rng.randf_range(3.0, 9.0), "yaw": _rng.randf() * TAU}, true)


# -- fireflies ----------------------------------------------------------------------------------------------

func _update_fireflies(cam: Vector3, delta: float) -> void:
	_ff.visible_instance_count = _ff_n
	for i in _ff_n:
		var f: Dictionary = _ffs[i]
		if not f["out"] or _flat(cam, f["home"]) > FF_NEAR_M + 4.0:
			f["out"] = false
			for k in 3:
				var s := _ring_spot(cam, Vector2(3.0, FF_NEAR_M), 0.6)
				var p := _floor_at(s.x, s.y, cam.y)
				if p != Vector3.INF:
					f.merge({"out": true, "home": p + Vector3.UP * _rng.randf_range(0.3, 1.5)}, true)
					break
			if not f["out"]:
				_ff.set_instance_color(i, Color(0, 0, 0, 0))
				continue
		var k: float = _t * 0.35 + f["seed"]
		var pos: Vector3 = f["home"] + Vector3(sin(k * 1.1) * 1.4, sin(k * 1.7) * 0.35, cos(k * 0.9) * 1.4)
		var blink := fposmod(_t * f["rate"] + f["phase"], 1.0)
		var a := smoothstep(0.0, 0.05, blink) * (1.0 - smoothstep(0.08, 0.22, blink))
		_ff.set_instance_transform(i, Transform3D(Basis(), pos))
		_ff.set_instance_color(i, Color(FF_COLOUR.r, FF_COLOUR.g, FF_COLOUR.b, a))


# -- wisps and fairies --------------------------------------------------------------------------------------

func _update_wisps(cam: Vector3, delta: float) -> void:
	_wisp_mm.visible_instance_count = WISPS
	var nearest := INF
	var light_at := Vector3.ZERO
	var fwd := _camera_fwd()
	for i in WISPS:
		var w: Dictionary = _wisps[i]
		var wanted := i < _wisp_n
		if w["out"] and (_flat(cam, w["home"]) > MYSTIC_M + 10.0 or not wanted) and w["state"] != "leave":
			w["state"] = "leave"
			w["goal"] = w["pos"] + fwd * 4.0 + Vector3.UP
		if not w["out"]:
			if wanted:
				var picks := _near(_mystic, cam, MYSTIC_M)
				if not picks.is_empty():
					var home: Vector3 = picks[_rng.randi() % picks.size()]
					w.merge({"out": true, "home": home, "pos": home + Vector3.UP * 1.2, "state": "drift", "a": 0.0,
							"wait": _rng.randf_range(8.0, 20.0)}, true)
			if not w["out"]:
				_wisp_mm.set_instance_color(i, Color(0, 0, 0, 0))
				continue
		var k: float = _t * 0.4 + w["seed"]
		var pos: Vector3 = w["pos"]
		var target: Vector3
		var fade := 1.0
		match w["state"]:
			"drift":
				target = w["home"] + Vector3(sin(k) * 2.0, 1.1 + 0.4 * sin(k * 1.9), cos(k * 0.8) * 2.0)
				if _flat(cam, pos) < WISP_DRAW_M:
					w["state"] = "circle"
					w["wait"] = _rng.randf_range(8.0, 16.0)
			"circle":  # round you, at arm's length and a bit
				var a := k * 1.6 + i * TAU / WISPS
				target = cam + Vector3(cos(a) * 2.8, -0.3 + 0.3 * sin(k * 2.0), sin(a) * 2.8)
				w["wait"] -= delta
				if w["wait"] <= 0.0:
					w["state"] = "leave"
					w["goal"] = cam + fwd * 16.0 + Vector3(_rng.randf_range(-4, 4), 0.5, _rng.randf_range(-4, 4))
			"leave":  # floats off ahead, fading
				target = w["goal"]
				fade = clampf(_flat(pos, target) / 8.0, 0.0, 1.0)
				if fade < 0.05:
					w["out"] = false
		pos = pos.lerp(target, 1.0 - exp(-1.2 * delta))
		w["pos"] = pos
		w["a"] = move_toward(w["a"], 1.0, delta * 0.5)
		var a: float = w["a"] * fade * (0.75 + 0.25 * sin(_t * 2.3 + w["seed"]))
		_wisp_mm.set_instance_transform(i, Transform3D(Basis(), pos))
		_wisp_mm.set_instance_color(i, Color(WISP_COLOUR.r, WISP_COLOUR.g, WISP_COLOUR.b, a))
		var d := cam.distance_to(pos)
		if a > 0.3 and d < nearest:
			nearest = d
			light_at = pos
	_wisp_light.light_energy = move_toward(_wisp_light.light_energy, 0.8 if nearest < 25.0 else 0.0, delta)
	if nearest < 25.0:
		_wisp_light.global_position = light_at


func _update_fairies(cam: Vector3, delta: float) -> void:
	_fairy_mm.visible_instance_count = FAIRIES
	_fairy_glow.visible_instance_count = FAIRIES
	for i in FAIRIES:
		var f: Dictionary = _fairies[i]
		if f["out"] and (_flat(cam, f["home"]) > MYSTIC_M + 10.0 or i >= _fairy_n):
			f["out"] = false
		if not f["out"] and i < _fairy_n:
			var picks := _near(_mystic, cam, MYSTIC_M)
			if not picks.is_empty():
				var home: Vector3 = picks[_rng.randi() % picks.size()]
				f.merge({"out": true, "home": home, "pos": home + Vector3.UP, "goal": home + Vector3.UP, "wait": 0.0,
						"yaw": 0.0}, true)
		if not f["out"]:
			_fairy_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -1000, 0)))
			_fairy_glow.set_instance_color(i, Color(0, 0, 0, 0))
			continue
		f["wait"] -= delta
		if f["wait"] <= 0.0:  # dart somewhere else: among the glowing things, or up to look at you
			var home: Vector3 = f["home"]
			if _rng.randf() < 0.25 and _flat(cam, home) < 14.0:
				f["goal"] = cam + _camera_fwd() * 1.6 + Vector3(_rng.randf_range(-0.6, 0.6), -0.1, _rng.randf_range(-0.6, 0.6))
			else:
				f["goal"] = home + Vector3(_rng.randf_range(-3, 3), _rng.randf_range(0.4, 1.8), _rng.randf_range(-3, 3))
			f["wait"] = _rng.randf_range(0.6, 2.4)
		var pos: Vector3 = f["pos"]
		var was := pos
		var k: float = _t * 3.0 + f["seed"]
		var hover := Vector3(sin(k) * 0.08, sin(k * 1.7) * 0.06, cos(k * 1.3) * 0.08)
		pos = pos.lerp(f["goal"], 1.0 - exp(-3.5 * delta)) + hover * delta * 10.0
		f["pos"] = pos
		var vel := pos - was
		if Vector2(vel.x, vel.z).length() > 0.002:
			f["yaw"] = lerp_angle(f["yaw"], atan2(-vel.x, -vel.z), 1.0 - exp(-8.0 * delta))
		f["phase"] += delta * 16.0
		_fairy_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, f["yaw"]), pos))
		_fairy_mm.set_instance_custom_data(i, Color(f["phase"], 0.9, 0.2, 0.0))
		var c: Color = f["colour"]
		_fairy_glow.set_instance_transform(i, Transform3D(Basis(), pos))
		_fairy_glow.set_instance_color(i, Color(c.r, c.g, c.b, 0.8 + 0.2 * sin(k * 2.0)))


# -- fish ---------------------------------------------------------------------------------------------------

func _update_fish(cam: Vector3, delta: float) -> void:
	for ring in _rings:
		if ring[2] < 1.0:
			ring[2] = minf(ring[2] + delta / RING_S, 1.0)
			ring[1].set_shader_parameter("t", ring[2])
			ring[0].visible = ring[2] < 1.0
	if _fish_t >= 0.0:
		_fish_t += delta / FISH_S
		if _fish_t >= 1.0:
			_fish_t = -1.0
			_fish.visible = false
			_splash(1, _fish_from + _fish_dir * 1.0)
			return
		var t := _fish_t
		var p := _fish_from + _fish_dir * t + Vector3.UP * (sin(PI * t) * 0.5 - 0.12)
		_fish.global_position = p
		var yaw := atan2(-_fish_dir.x, -_fish_dir.z)
		_fish.rotation = Vector3(0.9 * cos(PI * t), yaw, 0.0)  # nose up leaving, down going back in
		return
	if _fish_f <= 0.0:
		return
	_fish_wait -= delta
	if _fish_wait > 0.0:
		return
	_fish_wait = _rng.randf_range(FISH_EVERY_S.x, FISH_EVERY_S.y) / _fish_f
	for k in 10:
		var s := _ring_spot(cam, FISH_NEAR_M, 0.75)
		for lake in lakes:
			var r: Array = lake["rect"]
			var level := float(lake["level"])
			if s.x < r[0] or s.x > r[2] or s.y < r[1] or s.y > r[3]:
				continue
			var ray := PhysicsRayQueryParameters3D.create(Vector3(s.x, level + 20.0, s.y), Vector3(s.x, level - 30.0, s.y))
			var hit := get_world_3d().direct_space_state.intersect_ray(ray)
			# open water: down to the lake's wading floor (world.gd _build_lakes), or deep over the ground
			if hit.is_empty() or not (String(hit["collider"].name).begins_with("LakeFloor") 					or (hit["collider"].name == "Floor" and hit["position"].y < level - 0.6)):
				continue
			var a := _rng.randf() * TAU
			_fish_dir = Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.8, 1.2)
			_fish_from = Vector3(s.x, level, s.y)
			_fish_t = 0.0
			_fish.visible = true
			_splash(0, _fish_from)
			return


func _splash(k: int, at: Vector3) -> void:
	var ring: Array = _rings[k]
	ring[0].global_position = at + Vector3.UP * 0.02
	ring[2] = 0.0
	ring[1].set_shader_parameter("t", 0.0)
	ring[0].visible = true


# -- making them --------------------------------------------------------------------------------------------

## A rabbit or squirrel: the model if it has been built, otherwise a rough stand-in.
func _creature(scene_path: String, kind: String) -> Node3D:
	var root := Node3D.new()
	root.visible = false
	add_child(root)
	if ResourceLoader.exists(scene_path):
		var model := (load(scene_path) as PackedScene).instantiate() as Node3D
		model.rotation.y = MODEL_TURN - MODEL_FACING.get(kind, 0.0)
		for c in model.find_children("*", "CollisionObject3D", true, false):
			c.queue_free()  # no collision: it must not trip the walker or catch rays
		root.add_child(model)
		_no_shadows(model)
		return root
	var fur := StandardMaterial3D.new()
	fur.albedo_color = Color(0.48, 0.38, 0.28) if kind == "rabbit" else Color(0.62, 0.3, 0.14)
	fur.roughness = 1.0
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color(0.92, 0.9, 0.86)
	if kind == "rabbit":  # forward is -z
		_blob(root, fur, Vector3(0, 0.12, 0.03), Vector3(0.14, 0.13, 0.2))
		_blob(root, fur, Vector3(0, 0.2, -0.11), Vector3(0.09, 0.09, 0.1))
		for s in [-1.0, 1.0]:
			_blob(root, fur, Vector3(s * 0.025, 0.31, -0.09), Vector3(0.025, 0.09, 0.015))
		_blob(root, pale, Vector3(0, 0.13, 0.14), Vector3(0.045, 0.045, 0.045))
	else:
		_blob(root, fur, Vector3(0, 0.08, 0.0), Vector3(0.07, 0.07, 0.12))
		_blob(root, fur, Vector3(0, 0.12, -0.09), Vector3(0.05, 0.05, 0.06))
		_blob(root, fur, Vector3(0, 0.2, 0.1), Vector3(0.06, 0.13, 0.06))
	return root


func _blob(parent: Node3D, mat: Material, at: Vector3, half: Vector3) -> void:
	var m := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 10
	sphere.rings = 6
	m.mesh = sphere
	m.material_override = mat
	m.position = at
	m.scale = half
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)


static func _no_shadows(node: Node) -> void:
	for m in node.find_children("*", "GeometryInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _fish_mesh() -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.74, 0.76)
	mat.metallic = 0.7
	mat.roughness = 0.35
	_blob(root, mat, Vector3.ZERO, Vector3(0.035, 0.06, 0.16))
	var tail := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.12, 0.1, 0.01)
	tail.mesh = prism
	tail.material_override = mat
	tail.position = Vector3(0, 0, 0.19)
	tail.rotation = Vector3(-PI / 2, 0, PI / 2)
	root.add_child(tail)
	return root


func _multimesh(mesh: ArrayMesh, cap: int, glow: float) -> MultiMesh:
	var mat := ShaderMaterial.new()
	mat.shader = WINGS
	mat.set_shader_parameter("glow", glow)
	mesh.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))
	add_child(mi)
	return mm


func _glow_multimesh(cap: int, size_m: float, strength: float, halo: float) -> MultiMesh:
	var mat := ShaderMaterial.new()
	mat.shader = GLOW
	mat.set_shader_parameter("strength", strength)
	mat.set_shader_parameter("halo_k", halo)
	var quad := QuadMesh.new()
	quad.size = Vector2(size_m, size_m)
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))
	add_child(mi)
	return mm


## Wings for a butterfly or fairy (forward -z, up y): a forewing and a hindwing each side, `span_m` across in
## all, `chord_m` deep, and a thin body. UV.x: 0 at the body to 1 at a wingtip; UV.y: 1 on the body.
static func _wing_mesh(span_m: float, chord_m: float) -> ArrayMesh:
	var half := span_m / 2.0
	var verts := []  # Arrays, not packed ones: the lambda must add to these, not to copies
	var uvs := []
	var add := func(v: Vector3, body: bool) -> void:
		verts.append(v)
		uvs.append(Vector2(absf(v.x) / half, 1.0 if body else 0.0))
	for s in [-1.0, 1.0]:
		var root_f := Vector3(s * 0.003, 0, -chord_m * 0.45)
		var root_m := Vector3(s * 0.003, 0, 0.0)
		var root_b := Vector3(s * 0.003, 0, chord_m * 0.55)
		var tip_f := Vector3(s * half, 0, -chord_m * 0.6)
		var mid_f := Vector3(s * half * 0.8, 0, chord_m * 0.05)
		var tip_b := Vector3(s * half * 0.65, 0, chord_m * 0.75)
		for v in [root_f, tip_f, mid_f, root_f, mid_f, root_m]:  # forewing
			add.call(v, false)
		for v in [root_m, mid_f, tip_b, root_m, tip_b, root_b]:  # hindwing
			add.call(v, false)
	var bw := 0.004
	for v in [Vector3(-bw, 0.002, -chord_m * 0.5), Vector3(bw, 0.002, -chord_m * 0.5), Vector3(bw, 0.002, chord_m * 0.6),
			Vector3(-bw, 0.002, -chord_m * 0.5), Vector3(bw, 0.002, chord_m * 0.6), Vector3(-bw, 0.002, chord_m * 0.6)]:
		add.call(v, true)
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array(verts)
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array(uvs)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
