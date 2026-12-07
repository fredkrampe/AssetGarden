extends "res://world/critters.gd"
## The second lot of wildlife (critters.gd has the first, and the helpers both use), kept round the camera
## the same way and following the hour and the weather:
##
## - Ducks on the lakes by day (DUCK_H), in a little group: they paddle about, turn idly, now and then upend
##   to dabble, leaving rings on the water; come within DUCK_SHY_M and they paddle off away from you.
## - Frogs at the water's edge from morning into the night (FROG_H), facing the water, hopping a little now
##   and then; come within FROG_JUMP_M and one leaps into the water with a plop and is gone.
## - Bees in sunshine round the beehives (HIVES), flying out to the flowers near by, hovering at each, and
##   back; with no hive near, a few round the flowers.
## - Deer at the edge of the woods, a few together, seen across the open at dawn and dusk (DEER_H), fewer by
##   day: grazing and walking a few steps; within DEER_ALERT_M they stop and watch you, within DEER_FLEE_M
##   they bound off away from you and are gone.
## - A fox at dusk, at night and at dawn (FOX_H), trotting along a hedge, wall or fence (EDGES) a little way
##   off it, stopping now and then to look at you; come within FOX_FLEE_M and it runs.
## - An owl at night (OWL_H), sitting on a post, a stump, a wall or a stone (OWL_PERCHES), turning to watch
##   you in jerks; come within OWL_FLUSH_M and it glides off low and silent, a silhouette (birds.gdshader).
## - Very rarely, by day, a dragon circling over the highest of the far hills (the mountain in the east), a
##   long dark silhouette that spirals in from far off, circles a minute or two and goes (DRAGON_EVERY_S).
##
## Frogs sleep in the mud through the winter and bees stay in their hives (seasons.gd life); the hours (DUCK_H...)
## are a midsummer's day's, laid over today's sunrise and sunset (daylight.gd solar, in critters.gd's recount).
## While snow lies the deer and the fox leave their prints (tracks.gd).
##
## Ducks, frogs, deer, the fox and the owl are models (duck_01, frog_01, deer_01, fox_01, owl_01 in assets/);
## until one is built a rough stand-in takes its place. The deer and the fox are rigged (`ag rig`, quadruped): they play
## Graze, Walk and Run (ANIM_RATE sets how fast, to match their pace), stand with the head up while they watch you,
## and their AnimationPlayer is paused while they are not out. Unrigged, the code bobs and rocks them instead.

const BIRD_SHADER := preload("res://world/birds.gdshader")
const BIRDS := preload("res://world/birds.gd")
const DUCK_SCENE := "res://assets/duck_01.glb"
const FROG_SCENE := "res://assets/frog_01.glb"
const DEER_SCENE := "res://assets/deer_01.glb"
const FOX_SCENE := "res://assets/fox_01.glb"
const OWL_SCENE := "res://assets/owl_01.glb"
const FACING := {"frog": PI / 2, "deer": -PI / 2, "owl": -PI / 2}  # how far a model's nose is turned off +z (as
		# MODEL_FACING): frog_01 faces +x, deer_01 and owl_01 -x (deer_01's antlers are at -x)
const SIZE := {"deer": 0.72}  # deer_01 stands 1.6 m to its antler tips: a roe deer is smaller

const DUCKS := 6
const DUCK_H := Vector2(5.0, 21.0)
const DUCK_COME_M := Vector2(14.0, 50.0)
const DUCK_LOST_M := 75.0
const DUCK_SPEED := 0.3  # m/s paddling about (three times that paddling off)
const DUCK_SHY_M := 7.0
const DUCK_DEPTH := 0.25  # they keep to water this deep
const DUCK_SINK := 0.07  # how far down in the water the model sits

const FROGS := 4
const FROG_H := Vector2(6.0, 23.5)
const FROG_COME_M := Vector2(6.0, 22.0)
const FROG_LOST_M := 32.0
const FROG_JUMP_M := 4.5
const FROG_HOP := [0.3, 0.4, 0.12]  # seconds, metres, how high
const FROG_DIVE := [0.45, 0.35]  # seconds, how high: the leap into the water
const FROG_SHORE_M := 0.45  # they sit no higher than this over the water...
const FROG_LEAP_M := [1.2, 2.2, 3.2]  # ...and this near it: the leap in

const BEES := 20
const BEE_H := Vector2(8.0, 18.5)
const HIVES := ["beehive", "skep"]
const BEE_NEAR_M := 22.0
const BEE_SPEED := 3.0
const BEE_COLOUR := Color(0.85, 0.62, 0.12)

# Playback speeds. The deer's walk keeps a planted hoof still at DEER_WALK; its run is one gallop stride per bound
# (DEER_BOUND[0]). The fox's short legs would need 5 and 14 strides a second to keep its feet still at FOX_TROT and
# FOX_RUN, so it takes a fox's own pace (about 3 a second trotting, 4 running) and its feet slip a little.
const ANIM_RATE := {"deer": {"Graze": 1.0, "Walk": 1.1, "Run": 1.2}, "fox": {"Walk": 4.0, "Run": 2.6}}

const DEER := 3
const DEER_H := [Vector2(4.5, 9.5), Vector2(16.0, 21.5)]
const DEER_MIDDAY := 0.25
const DEER_COME_M := Vector2(35.0, 65.0)
const DEER_LOST_M := 90.0
const DEER_ALERT_M := 32.0
const DEER_FLEE_M := 22.0
const DEER_WALK := 0.7
const DEER_BOUND := [0.55, 2.6, 0.55]

const FOX_H := [Vector2(4.0, 8.0), Vector2(17.5, 23.5)]
const FOX_COME_M := Vector2(22.0, 42.0)
const FOX_LOST_M := 60.0
const FOX_TROT := 1.7
const FOX_RUN := 6.0
const FOX_FLEE_M := 12.0
const FOX_EDGE_M := 1.3  # how far off the hedge it trots
const EDGES := ["hedge", "wall", "fence"]

const OWL_H := Vector2(20.5, 5.5)
const OWL_COME_M := Vector2(10.0, 30.0)
const OWL_LOST_M := 45.0
const OWL_FLUSH_M := 7.0
const OWL_GLIDE := 6.0
const OWL_PERCHES := ["stump", "post", "signpost", "waymark", "gate", "wall", "fence", "cairn", "dolmen", "standing_stone",
		"log_fallen"]

const DRAGON_EVERY_S := Vector2(240.0, 600.0)
const DRAGON_STAY_S := Vector2(70.0, 120.0)
const DRAGON_H := Vector2(7.0, 19.0)
const DRAGON_UP_M := Vector2(45.0, 75.0)  # over the peak
const DRAGON_R_M := Vector2(60.0, 110.0)
const DRAGON_SPEED := 22.0
const DRAGON_COLOUR := Color(0.16, 0.1, 0.1)

const WAKES := 12

var far := {}  # world.json "far_terrain": the dragon circles over its highest point

var _hives := {}  # cells of hive tops
var _edges := {}  # cells of [a point on a hedge, wall or fence, along it (flat, unit)]
var _owl_spots := {}  # cells of [where, the prop] to perch on (the top found by a ray when used: _perch_top)
var _ducks := []
var _duck_n := 0
var _frogs := []
var _frog_n := 0
var _bee: MultiMesh
var _bees := []
var _bee_n := 0
var _deer := []
var _deer_n := 0
var _fox := {}
var _fox_n := 0
var _owl := {}
var _owl_n := 0
var _owl_glide: MultiMesh
var _dragon: MultiMesh
var _dragon_s := {"t": -1.0, "wait": 60.0}
var _dragon_f := 0.0
var _peak := Vector3.INF
var _wakes := []  # [MeshInstance3D, its material, t, seconds it lasts]


func _ready() -> void:
	super()
	_find_more()
	_peak = _find_peak()
	for i in DUCKS:
		_ducks.append({"node": _creature(DUCK_SCENE, "duck"), "out": false, "wait": _rng.randf_range(0.0, 2.0),
				"seed": _rng.randf() * 100.0})
	for i in FROGS:
		_frogs.append({"node": _creature(FROG_SCENE, "frog"), "out": false, "wait": _rng.randf_range(0.0, 3.0)})
	_bee = _multimesh(_wing_mesh(0.035, 0.018), BEES, 0.0)
	for i in BEES:
		_bee.set_instance_color(i, BEE_COLOUR)
		_bees.append({"out": false, "seed": _rng.randf() * 100.0, "phase": _rng.randf()})
	for i in DEER:
		_deer.append({"node": _creature(DEER_SCENE, "deer"), "out": false, "wait": _rng.randf_range(0.0, 3.0)})
	_fox = {"node": _creature(FOX_SCENE, "fox"), "out": false, "wait": 1.0}
	_owl = {"node": _creature(OWL_SCENE, "owl"), "out": false, "wait": 1.0}
	_owl_glide = _silhouette(BIRDS._bird_mesh(1.0, 0.3, 0.06, 0.36, 0.14, 0.0), Color(0.32, 0.24, 0.17), 2.5, 0.8)
	_dragon = _silhouette(_dragon_mesh(), DRAGON_COLOUR, 0.5, 0.45, true)
	_dragon_s["wait"] = _rng.randf_range(DRAGON_EVERY_S.x * 0.3, DRAGON_EVERY_S.y)
	for k in WAKES:
		var mat := ShaderMaterial.new()
		mat.shader = RIPPLE
		mat.set_shader_parameter("t", 1.0)
		var q := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE
		q.mesh = pm
		q.material_override = mat
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.visible = false
		add_child(q)
		_wakes.append([q, mat, 1.0, 1.0])
	_recount_now()


func _process(delta: float) -> void:
	super(delta)
	var cam := _camera_pos()
	_update_wakes(delta)
	for i in DUCKS:
		_update_duck(_ducks[i], i < _duck_n, cam, delta)
	for i in FROGS:
		_update_frog(_frogs[i], i < _frog_n, cam, delta)
	_update_bees(cam, delta)
	for i in DEER:
		_update_deer(_deer[i], i < _deer_n, cam, delta)
	_update_fox(cam, delta)
	_update_owl(cam, delta)
	_update_dragon(delta)


func sightings() -> Array:
	var out := super()
	for d in _ducks:
		_node_sighting(out, "duck", d)
	for f in _frogs:
		_node_sighting(out, "frog", f)
	for r in _deer:
		_node_sighting(out, "deer", r)
	_node_sighting(out, "fox", _fox)
	_node_sighting(out, "owl", _owl)
	_mm_sightings(out, "owl", _owl_glide)
	_mm_sightings(out, "bee", _bee)
	_mm_sightings(out, "dragon", _dragon)
	return out


func _recount_now() -> void:
	super()
	var w: Dictionary = world.weather_now()
	var h := DAYLIGHT.solar(world.hour)
	var life: Dictionary = world.season_now.get("life", {})
	var day: float = w["birds"]
	var night: float = w["crickets"]
	var sun := 1.0 if world.weather == "fair" else (0.25 if world.weather == "overcast" else 0.0)
	_duck_n = roundi(DUCKS * _window(h, DUCK_H) * maxf(day, 0.6)) if not lakes.is_empty() else 0  # rain or not
	_frog_n = roundi(FROGS * _window(h, FROG_H) * life.get("frog", 1.0)) if not lakes.is_empty() else 0
	_bee_n = roundi(BEES * _window(h, BEE_H) * day * sun * life.get("bee", 1.0)) if not (_hives.is_empty() and _flowers.is_empty()) else 0
	var df := maxf(maxf(_window(h, DEER_H[0]), _window(h, DEER_H[1])),
			DEER_MIDDAY * _window(h, Vector2(DEER_H[0].x, DEER_H[1].y)))
	_deer_n = roundi(DEER * df * maxf(day, 0.5))
	_fox_n = 1 if maxf(_window(h, FOX_H[0]), _window(h, FOX_H[1])) * maxf(day, night) > 0.5 else 0
	_owl_n = 1 if _window(h, OWL_H) * maxf(night, 0.3) > 0.5 else 0
	var clear: bool = world.weather == "fair" or world.weather == "overcast"
	_dragon_f = _window(h, DRAGON_H) if clear and _peak != Vector3.INF and world.clock_runs else 0.0


# -- where things are ---------------------------------------------------------------------------------------

func _find_more() -> void:
	for section in world._sections.values():
		for group in ["Props", "Boundaries"]:
			if not section.has_node(group):
				continue
			for prop in section.get_node(group).get_children():
				if not prop is Node3D:
					continue
				var id: String = prop.scene_file_path.get_file().get_basename() if prop.scene_file_path != "" \
						else String(prop.name)
				var at: Vector3 = prop.global_position
				for word in HIVES:
					if id.contains(word):
						_add(_hives, at + Vector3(0, 0.6 * prop.scale.y, 0))
						break
				if group == "Boundaries":
					for word in EDGES:
						if id.contains(word):
							var along: Vector3 = prop.global_basis.x
							along.y = 0.0
							if along.length() > 0.01:
								_add(_edges, [at, along.normalized()])
							break
				for word in OWL_PERCHES:
					if id.contains(word):
						_add(_owl_spots, [at, prop])
						break


## The highest point of the far hills (the mountain), or Vector3.INF with none.
func _find_peak() -> Vector3:
	if far.is_empty():
		return Vector3.INF
	var hs: Array = far["heights"]
	var nx := int(far["count"][0])
	var best := -INF
	var at := -1
	for i in hs.size():
		if float(hs[i]) > best:
			best = hs[i]
			at = i
	var step: float = far["step"]
	return Vector3(float(far["origin"][0]) + (at % nx) * step, best, float(far["origin"][1]) + (at / nx) * step)


## The level of the lake whose open water at (x, z) is at least `depth` deep (down to its wading floor, or
## to the ground under it), or NAN if there is none.
func _water_at(x: float, z: float, depth: float) -> float:
	for lake in lakes:
		var r: Array = lake["rect"]
		if x < r[0] or x > r[2] or z < r[1] or z > r[3]:
			continue
		var level := float(lake["level"])
		var ray := PhysicsRayQueryParameters3D.create(Vector3(x, level + 20.0, z), Vector3(x, level - 30.0, z))
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():
			continue
		var n := String(hit["collider"].name)
		if n.begins_with("LakeFloor") or (n == "Floor" and hit["position"].y < level - depth):
			return level
	return NAN


## Like _floor_at, but steeper ground will do (a deer bounding up a wooded bank).
func _ground_at(x: float, z: float, near_y: float) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(x, near_y + 30.0, z), Vector3(x, near_y - 60.0, z))
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit["normal"].y < 0.7 or hit["collider"].name != "Floor":
		return Vector3.INF
	var p: Vector3 = hit["position"]
	if not _lake_near(p.x, p.z, 0.0).is_empty() and p.y < float(_lake_near(p.x, p.z, 0.0)["level"]) + 0.08:
		return Vector3.INF
	return p


## The lake whose rect (grown by `margin`) holds (x, z), or {}.
func _lake_near(x: float, z: float, margin: float) -> Dictionary:
	for lake in lakes:
		var r: Array = lake["rect"]
		if x > r[0] - margin and x < r[2] + margin and z > r[1] - margin and z < r[3] + margin:
			return lake
	return {}


## Where `prop` can be stood on (the top a ray down onto it finds), or Vector3.INF.
func _perch_top(prop: Node3D) -> Vector3:
	var at := prop.global_position
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 6.0, at - Vector3.UP * 0.5)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit["normal"].y < 0.6:
		return Vector3.INF
	var c: Node = hit["collider"]
	if c != prop and not prop.is_ancestor_of(c):
		return Vector3.INF
	return hit["position"]


func _wake(at: Vector3, size_m: float, seconds: float) -> void:
	var best: Array = _wakes[0]
	for w in _wakes:
		if w[2] > best[2]:
			best = w
	best[0].global_position = at + Vector3.UP * 0.02
	best[0].scale = Vector3(size_m, 1.0, size_m)
	best[0].visible = true
	best[2] = 0.0
	best[3] = seconds
	best[1].set_shader_parameter("t", 0.0)


func _update_wakes(delta: float) -> void:
	for w in _wakes:
		if w[2] < 1.0:
			w[2] = minf(w[2] + delta / w[3], 1.0)
			w[1].set_shader_parameter("t", w[2])
			w[0].visible = w[2] < 1.0


static func _ahead_of(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


# -- ducks --------------------------------------------------------------------------------------------------

func _update_duck(d: Dictionary, wanted: bool, cam: Vector3, delta: float) -> void:
	var node: Node3D = d["node"]
	if not d["out"]:
		node.visible = false
		d["wait"] -= delta
		if wanted and d["wait"] <= 0.0:
			d["wait"] = 2.0
			_spawn_duck(d, cam)
		return
	var dist := _flat(cam, d["at"])
	if dist > DUCK_LOST_M or (not wanted and dist > 30.0):
		d["out"] = false
		d["wait"] = _rng.randf_range(2.0, 6.0)
		return
	var level: float = d["level"]
	if dist < DUCK_SHY_M and d["state"] != "flee":
		var away := Vector3(d["at"].x - cam.x, 0, d["at"].z - cam.z).normalized()
		var goal := Vector3.INF
		for turn in [0.0, 1.3, -1.3]:  # away from you, else off to one side
			goal = _water_goal(d["at"], away.rotated(Vector3.UP, turn), Vector2(4.0, 10.0), level)
			if goal != Vector3.INF:
				break
		if goal != Vector3.INF:
			d["goal"] = goal
			d["state"] = "flee"
	match d["state"]:
		"rest", "dip":
			d["wait"] -= delta
			d["yaw"] += d["turn"] * delta
			if d["wait"] <= 0.0:
				if d["state"] == "rest" and _rng.randf() < 0.3:
					d["state"] = "dip"  # tail up, dabbling
					d["wait"] = _rng.randf_range(1.2, 2.5)
				else:
					var a := _rng.randf() * TAU
					var goal := _water_goal(d["at"], Vector3(cos(a), 0, sin(a)), Vector2(2.0, 7.0), level)
					d["state"] = "rest"
					d["wait"] = 2.0
					if goal != Vector3.INF:
						d["goal"] = goal
						d["state"] = "paddle"
		"paddle", "flee":
			var fleeing: bool = d["state"] == "flee"
			var at: Vector3 = d["at"]
			var off: Vector3 = d["goal"] - at
			off.y = 0.0
			if off.length() < 0.3:
				d["state"] = "rest"
				d["wait"] = _rng.randf_range(2.0, 8.0)
				d["turn"] = _rng.randf_range(-0.15, 0.15)
			else:
				d["yaw"] = lerp_angle(d["yaw"], atan2(-off.x, -off.z), 1.0 - exp(-2.0 * delta))
				var fwd := _ahead_of(d["yaw"])  # it paddles the way it faces, so it turns as it goes
				var next := at + fwd * (DUCK_SPEED * (3.0 if fleeing else 1.0)) * delta \
						* clampf(fwd.dot(off.normalized()), 0.2, 1.0)
				d["check"] -= delta
				if d["check"] <= 0.0:
					d["check"] = 0.3
					var ahead := next + fwd * 0.4
					if is_nan(_water_at(ahead.x, ahead.z, DUCK_DEPTH * 0.6)):
						d["state"] = "rest"  # the shore, or a jetty: stop
						d["wait"] = 1.0
						next = at
				d["at"] = next
				d["wake"] -= delta
				if d["wake"] <= 0.0:
					d["wake"] = 0.5 if fleeing else 0.9
					_wake(Vector3(at.x, level, at.z), 0.9, 2.2)
	d["tip"] = move_toward(d["tip"], 1.0 if d["state"] == "dip" else 0.0, delta * 3.0)
	var p: Vector3 = d["at"]
	var k: float = _t + d["seed"]
	node.global_position = Vector3(p.x, level - DUCK_SINK + sin(k * 1.7) * 0.008, p.z)
	node.rotation = Vector3(1.15 * d["tip"], d["yaw"], sin(k * 1.3) * 0.03)


func _spawn_duck(d: Dictionary, cam: Vector3) -> void:
	var leader := {}
	for o in _ducks:
		if o["out"] and not is_same(o, d):
			leader = o
			break
	for k in 14:
		var s: Vector2
		if not leader.is_empty() and k < 8:  # with the others
			var a := _rng.randf() * TAU
			var r := _rng.randf_range(1.0, 3.0)
			s = Vector2(leader["at"].x + cos(a) * r, leader["at"].z + sin(a) * r)
		else:
			s = _ring_spot(cam, DUCK_COME_M, 0.75)
		var level := _water_at(s.x, s.y, DUCK_DEPTH)
		if is_nan(level):
			continue
		d.merge({"out": true, "at": Vector3(s.x, level, s.y), "level": level, "goal": Vector3(s.x, level, s.y),
				"state": "rest", "wait": _rng.randf_range(0.5, 5.0), "yaw": _rng.randf() * TAU,
				"turn": _rng.randf_range(-0.15, 0.15), "tip": 0.0, "wake": 0.0, "check": 0.0}, true)
		d["node"].visible = true
		return


## A spot on open water `near` metres (between the two) from `from`, roughly along `dir`, with open water half
## way there too; Vector3.INF if there is none.
func _water_goal(from: Vector3, dir: Vector3, near: Vector2, level: float) -> Vector3:
	for k in 6:
		var to := from + dir.rotated(Vector3.UP, _rng.randf_range(-0.6, 0.6)) * _rng.randf_range(near.x, near.y)
		var mid := from.lerp(to, 0.5)
		if _water_at(to.x, to.z, DUCK_DEPTH) == level and _water_at(mid.x, mid.z, DUCK_DEPTH) == level:
			return Vector3(to.x, level, to.z)
	return Vector3.INF


# -- frogs --------------------------------------------------------------------------------------------------

func _update_frog(f: Dictionary, wanted: bool, cam: Vector3, delta: float) -> void:
	var node: Node3D = f["node"]
	if not f["out"]:
		node.visible = false
		f["wait"] -= delta
		if wanted and f["wait"] <= 0.0:
			f["wait"] = 1.5
			_spawn_frog(f, cam)
		return
	var dist := _flat(cam, f["at"])
	if dist > FROG_LOST_M or (not wanted and dist > 20.0):
		f["out"] = false
		f["wait"] = _rng.randf_range(2.0, 6.0)
		return
	match f["state"]:
		"sit":
			f["wait"] -= delta
			if dist < FROG_JUMP_M:
				f["state"] = "dive"
				f["yaw"] = _yaw_to(f["at"], f["water"])
				f["from"] = f["at"]
				f["to"] = f["water"]
				f["t"] = 0.0
			elif f["wait"] <= 0.0:
				f["state"] = "hop"
				f["yaw"] += _rng.randf_range(-1.0, 1.0)
				_next_hop(f, FROG_HOP)
		"hop":
			f["t"] += delta / FROG_HOP[0]
			if f["t"] >= 1.0:
				f["at"] = f["to"]
				f["state"] = "sit"
				f["wait"] = _rng.randf_range(3.0, 10.0)
		"dive":
			f["t"] += delta / FROG_DIVE[0]
			if f["t"] >= 1.0:
				_wake(f["water"], 0.7, 1.4)  # plop
				f["out"] = false
				f["wait"] = _rng.randf_range(12.0, 30.0)
				node.visible = false
				return
	var p: Vector3 = f["at"]
	var pitch := 0.0
	if f["state"] != "sit":
		var t: float = clampf(f["t"], 0.0, 1.0)
		var high: float = FROG_HOP[2] if f["state"] == "hop" else FROG_DIVE[1]
		p = f["from"].lerp(f["to"], t) + Vector3.UP * sin(PI * t) * high
		pitch = -0.4 * cos(PI * t)
	node.global_position = p
	node.rotation = Vector3(pitch, f["yaw"], 0.0)


func _spawn_frog(f: Dictionary, cam: Vector3) -> void:
	var near := []  # the lakes whose shores are near you
	for lake in lakes:
		var r: Array = lake["rect"]
		var c := Vector2(clampf(cam.x, r[0], r[2]), clampf(cam.z, r[1], r[3]))
		if c.distance_to(Vector2(cam.x, cam.z)) < FROG_COME_M.y:
			near.append(lake)
	if near.is_empty():
		return
	for k in 24:
		var lake: Dictionary = near[_rng.randi() % near.size()]
		var r: Array = lake["rect"]
		var s := Vector2(_rng.randf_range(r[0] - 3.0, r[2] + 3.0), _rng.randf_range(r[1] - 3.0, r[3] + 3.0))
		var d := s.distance_to(Vector2(cam.x, cam.z))
		if d < FROG_COME_M.x or d > FROG_COME_M.y:
			continue
		var level := float(lake["level"])
		var p := _floor_at(s.x, s.y, cam.y)
		if p == Vector3.INF or p.y < level or p.y > level + FROG_SHORE_M:
			continue
		var water := Vector3.INF
		var a0 := _rng.randf() * TAU
		for j in 24:  # the nearest water round about, within a leap or two
			var a := a0 + (j % 8) * TAU / 8.0
			var reach: float = FROG_LEAP_M[j / 8]
			var q := Vector2(p.x + cos(a) * reach, p.z + sin(a) * reach)
			if not is_nan(_water_at(q.x, q.y, 0.03)):
				water = Vector3(q.x, level - 0.02, q.y)
				break
		if water == Vector3.INF:
			continue
		f.merge({"out": true, "at": p, "from": p, "to": p, "t": 0.0, "state": "sit", "wait": _rng.randf_range(2.0, 8.0),
				"yaw": _yaw_to(p, water) + _rng.randf_range(-0.8, 0.8), "water": water}, true)
		f["node"].visible = true
		return


# -- bees ---------------------------------------------------------------------------------------------------

func _update_bees(cam: Vector3, delta: float) -> void:
	_bee.visible_instance_count = BEES  # hidden ones are scaled to nothing
	for i in BEES:
		var b: Dictionary = _bees[i]
		if b["out"] and (i >= _bee_n or _flat(cam, b["hive"]) > BEE_NEAR_M + 12.0):
			b["out"] = false
		if not b["out"] and i < _bee_n:
			_spawn_bee(b, cam, i)
		if not b["out"]:
			_bee.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -1000, 0)))
			continue
		var pos: Vector3 = b["pos"]
		var flying: bool = b["state"] == "fly"
		if flying:
			var off: Vector3 = b["goal"] - pos
			var step := BEE_SPEED * delta
			if off.length() <= step:
				pos = b["goal"]
				b["state"] = "hover"
				b["wait"] = _rng.randf_range(0.6, 2.5)
			else:
				pos += off.normalized() * step
				b["yaw"] = atan2(-off.x, -off.z)
		else:
			b["wait"] -= delta
			if b["wait"] <= 0.0:  # from a flower back to the hive, or from the hive out to a flower
				b["home"] = not b["home"]
				var flowers: Array = b["flowers"]
				var goal: Vector3 = b["hive"]
				if not b["home"]:
					goal = flowers[_rng.randi() % flowers.size()] if not flowers.is_empty() \
							else goal + Vector3(_rng.randf_range(-3, 3), 0.0, _rng.randf_range(-3, 3))
				b["goal"] = goal + Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(0.0, 0.3), _rng.randf_range(-0.3, 0.3))
				b["state"] = "fly"
		b["pos"] = pos
		var k: float = _t * 6.0 + b["seed"]
		var jitter := Vector3(sin(k * 1.3), sin(k * 2.1) * 0.6, cos(k * 1.7)) * (0.05 if flying else 0.12)
		b["phase"] += delta * 30.0
		_bee.set_instance_transform(i, Transform3D(Basis(Vector3.UP, b["yaw"]), pos + jitter))
		_bee.set_instance_custom_data(i, Color(b["phase"], 0.7, 0.3, 0.0))


func _spawn_bee(b: Dictionary, cam: Vector3, i: int) -> void:
	var hives := _near(_hives, cam, BEE_NEAR_M).filter(func(h): return _flat(cam, h) < BEE_NEAR_M)
	var hive: Vector3
	if not hives.is_empty():
		hive = hives[i % hives.size()]
	else:
		if i >= BEES / 4:  # no hive near: only a few, round the flowers
			return
		var fl := _near(_flowers, cam, BEE_NEAR_M).filter(func(f): return _flat(cam, f) < BEE_NEAR_M)
		if fl.is_empty():
			return
		hive = fl[_rng.randi() % fl.size()]
	var flowers := _near(_flowers, hive, 12.0).filter(func(f):
		var d: float = f.distance_to(hive)
		return d < 12.0 and d > 0.8)
	b.merge({"out": true, "hive": hive, "flowers": flowers, "state": "hover", "home": true, "yaw": 0.0,
			"pos": hive + Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(0.0, 0.3), _rng.randf_range(-0.4, 0.4)),
			"goal": hive, "wait": _rng.randf_range(0.0, 2.0)}, true)


# -- deer ---------------------------------------------------------------------------------------------------

func _update_deer(r: Dictionary, wanted: bool, cam: Vector3, delta: float) -> void:
	var node: Node3D = r["node"]
	if not r["out"]:
		node.visible = false
		_rest(node)
		r["wait"] -= delta
		if wanted and r["wait"] <= 0.0:
			r["wait"] = 3.0
			_spawn_deer(r, cam)
		return
	var d := _flat(cam, r["at"])
	if d > DEER_LOST_M or (not wanted and d > 50.0):
		r["out"] = false
		r["wait"] = _rng.randf_range(5.0, 15.0)
		return
	if r["state"] != "bound" and d < DEER_FLEE_M:
		for o in _deer:  # the others go too
			if o["out"] and o["state"] != "bound" and _flat(o["at"], r["at"]) < 15.0:
				_deer_flee(o, cam)
	match r["state"]:
		"graze", "alert":
			r["wait"] -= delta
			if d < DEER_ALERT_M:
				r["state"] = "alert"
				r["yaw"] = lerp_angle(r["yaw"], _yaw_to(r["at"], cam), 1.0 - exp(-1.5 * delta))
			elif r["state"] == "alert" and d > DEER_ALERT_M + 5.0:
				r["state"] = "graze"
			elif r["wait"] <= 0.0:
				var at: Vector3 = r["at"]
				var a: float = r["yaw"] + _rng.randf_range(-1.5, 1.5)
				var step := _rng.randf_range(2.0, 7.0)
				var goal := _floor_at(at.x - sin(a) * step, at.z - cos(a) * step, at.y)
				r["wait"] = 1.0
				if goal != Vector3.INF and absf(goal.y - at.y) < 1.5:
					r["goal"] = goal
					r["state"] = "walk"
		"walk":
			if d < DEER_ALERT_M:
				r["state"] = "alert"
			elif _run_to(r, r["goal"], DEER_WALK, delta):
				r["state"] = "graze"
				r["wait"] = _rng.randf_range(4.0, 12.0)
		"bound":
			r["t"] += delta / DEER_BOUND[0]
			if r["t"] >= 1.0:
				r["at"] = r["to"]
				r["hops"] -= 1
				if r["hops"] <= 0:
					r["out"] = false  # into the trees, gone
					r["wait"] = _rng.randf_range(40.0, 90.0)
					return
				_deer_hop(r)
	var p: Vector3 = r["at"]
	var pitch := 0.0
	var rigged := _pose(node, "deer", {"bound": "Run", "walk": "Walk", "graze": "Graze"}.get(r["state"], ""))
	match r["state"]:
		"bound":
			var t: float = clampf(r["t"], 0.0, 1.0)
			p = r["from"].lerp(r["to"], t) + Vector3.UP * sin(PI * t) * DEER_BOUND[2]
			pitch = -0.22 * cos(PI * t) * (0.4 if rigged else 1.0)
		"walk":
			if not rigged:
				p += Vector3.UP * absf(sin(r["bob"])) * 0.02
		"graze":
			if not rigged:
				pitch = 0.06
	node.global_position = p
	node.rotation = Vector3(pitch, r["yaw"], 0.0)
	_track(r, "deer", r["at"], r["yaw"])


func _deer_flee(r: Dictionary, cam: Vector3) -> void:
	r["away"] = _yaw_to(cam, r["at"]) + _rng.randf_range(-0.4, 0.4)
	r["yaw"] = r["away"]
	r["state"] = "bound"
	r["hops"] = 14
	_deer_hop(r)


## The next bound, away from you if it can, else as near that as it can; boxed in, it slips away into the trees.
func _deer_hop(r: Dictionary) -> void:
	var at: Vector3 = r["at"]
	r["from"] = at
	r["t"] = 0.0
	for turn in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		var yaw: float = r["away"] + turn + _rng.randf_range(-0.1, 0.1)
		var to := _ground_at(at.x - sin(yaw) * DEER_BOUND[1], at.z - cos(yaw) * DEER_BOUND[1], at.y)
		if to != Vector3.INF and absf(to.y - at.y) < 1.2:
			r["yaw"] = yaw
			r["away"] = yaw  # it keeps on that way, rather than turning back and forth
			r["to"] = to
			return
	r["to"] = at
	r["hops"] = mini(r["hops"], 1)


func _spawn_deer(r: Dictionary, cam: Vector3) -> void:
	var leader := {}
	for o in _deer:
		if o["out"] and not is_same(o, r):
			leader = o
			break
	var fwd := _camera_fwd()
	var picks := _near(_trees, cam, DEER_COME_M.y).filter(func(t):
		var d := _flat(cam, t[0])
		var off := Vector2(t[0].x - cam.x, t[0].z - cam.z)
		return t[2] and d > DEER_COME_M.x and d < DEER_COME_M.y and off.dot(Vector2(fwd.x, fwd.z)) > 0.2 * d)
	for k in 12:
		var p := Vector3.INF
		if not leader.is_empty() and k < 6:  # with the others
			var a := _rng.randf() * TAU
			var dist := _rng.randf_range(2.0, 5.0)
			p = _floor_at(leader["at"].x + cos(a) * dist, leader["at"].z + sin(a) * dist, leader["at"].y)
		elif not picks.is_empty():  # at the edge of the trees
			var tree: Array = picks[_rng.randi() % picks.size()]
			var a := _rng.randf() * TAU
			var dist := float(tree[1]) + _rng.randf_range(3.0, 8.0)
			p = _floor_at(tree[0].x + cos(a) * dist, tree[0].z + sin(a) * dist, cam.y)
		if p == Vector3.INF:
			continue
		r.merge({"out": true, "at": p, "from": p, "to": p, "goal": p, "t": 0.0, "state": "graze", "hops": 0, "bob": 0.0,
				"wait": _rng.randf_range(2.0, 8.0), "yaw": _rng.randf() * TAU, "away": 0.0}, true)
		r["node"].visible = true
		return


# -- the fox ------------------------------------------------------------------------------------------------

func _update_fox(cam: Vector3, delta: float) -> void:
	var f := _fox
	var node: Node3D = f["node"]
	if not f["out"]:
		node.visible = false
		_rest(node)
		f["wait"] -= delta
		if _fox_n > 0 and f["wait"] <= 0.0:
			f["wait"] = 3.0
			_spawn_fox(cam)
		return
	var d := _flat(cam, f["at"])
	if d > FOX_LOST_M or (_fox_n == 0 and d > 30.0):
		f["out"] = false
		f["wait"] = _rng.randf_range(20.0, 60.0)
		return
	if f["state"] != "run" and d < FOX_FLEE_M:
		f["state"] = "run"
		f["dir"] = Vector3(f["at"].x - cam.x, 0, f["at"].z - cam.z).normalized()
		f["wait"] = 5.0
	match f["state"]:
		"trot":
			f["wait"] -= delta
			f["steer"] -= delta
			if f["steer"] <= 0.0:
				f["steer"] = 0.8
				_steer_fox(f)
			if f["wait"] <= 0.0:
				if _rng.randf() < 0.45 and d < 40.0:
					f["state"] = "look"
					f["wait"] = _rng.randf_range(1.2, 3.0)
				else:
					f["wait"] = _rng.randf_range(4.0, 10.0)
			_fox_step(f, FOX_TROT, delta)
		"look":  # stops and looks at you
			f["wait"] -= delta
			f["yaw"] = lerp_angle(f["yaw"], _yaw_to(f["at"], cam), 1.0 - exp(-3.0 * delta))
			if f["wait"] <= 0.0:
				f["state"] = "trot"
				f["wait"] = _rng.randf_range(4.0, 10.0)
		"run":
			f["wait"] -= delta
			_fox_step(f, FOX_RUN, delta)
			if f["wait"] <= 0.0:
				f["out"] = false
				f["wait"] = _rng.randf_range(40.0, 90.0)
				node.visible = false
				return
	var moving: bool = f["state"] != "look"
	var fast: bool = f["state"] == "run"
	if _pose(node, "fox", {"run": "Run", "trot": "Walk"}.get(f["state"], "")):
		node.global_position = f["at"]
		node.rotation = Vector3(0.0, f["yaw"], 0.0)
	else:
		node.global_position = f["at"] + Vector3.UP * (absf(sin(f["bob"])) * (0.06 if fast else 0.025) if moving else 0.0)
		node.rotation = Vector3(0.08 * sin(f["bob"] * 2.0) if fast else 0.0, f["yaw"], 0.0)
	_track(f, "fox", f["at"], f["yaw"])


## Moves the fox on the way it is heading at `speed`, turning towards `dir`; turns aside where it is blocked.
func _fox_step(f: Dictionary, speed: float, delta: float) -> void:
	var dir: Vector3 = f["dir"]
	f["yaw"] = lerp_angle(f["yaw"], atan2(-dir.x, -dir.z), 1.0 - exp(-4.0 * delta))
	var fwd := _ahead_of(f["yaw"])
	var at: Vector3 = f["at"]
	f["probe"] -= delta
	if f["probe"] <= 0.0:
		f["probe"] = 0.25
		var ahead := at + fwd * 1.2
		var g := _floor_at(ahead.x, ahead.z, at.y)
		if g == Vector3.INF or absf(g.y - at.y) > 0.8:
			f["dir"] = dir.rotated(Vector3.UP, (PI / 2.0 if _rng.randf() < 0.5 else -PI / 2.0) * _rng.randf_range(0.6, 1.2))
			return
		f["gy"] = g.y
	var step := speed * delta
	var next := at + fwd * step
	next.y = at.y + (float(f["gy"]) - at.y) * minf(step / 1.2, 1.0)
	f["at"] = next
	f["bob"] += delta * speed * 5.0


## Keeps the fox going along the hedge (wall, fence) nearest it, a little way off it.
func _steer_fox(f: Dictionary) -> void:
	var at: Vector3 = f["at"]
	var best: Array = []
	var best_d := 5.0
	for e in _near(_edges, at, 5.0):
		var dd := _flat(e[0], at)
		if dd < best_d:
			best_d = dd
			best = e
	if best.is_empty():
		return
	var along: Vector3 = best[1]
	if along.dot(f["dir"]) < 0.0:
		along = -along
	var side := Vector3(at.x - best[0].x, 0, at.z - best[0].z)
	side -= along * side.dot(along)
	var off := side.length()
	var perp := side / off if off > 0.01 else along.cross(Vector3.UP)
	f["dir"] = (along + perp * clampf((FOX_EDGE_M - off) * 0.4, -0.5, 0.5)).normalized()


func _spawn_fox(cam: Vector3) -> void:
	var f := _fox
	var picks := _near(_edges, cam, FOX_COME_M.y).filter(func(e):
		var d := _flat(cam, e[0])
		return d > FOX_COME_M.x and d < FOX_COME_M.y)
	var start := Vector3.INF
	var dir := Vector3.ZERO
	for k in mini(8, picks.size()):
		var e: Array = picks[_rng.randi() % picks.size()]
		var along: Vector3 = e[1]
		var perp := along.cross(Vector3.UP).normalized()
		if perp.dot(cam - e[0]) < 0.0:
			perp = -perp  # on your side of it
		start = _floor_at(e[0].x + perp.x * FOX_EDGE_M, e[0].z + perp.z * FOX_EDGE_M, cam.y)
		if start != Vector3.INF:
			dir = along if _rng.randf() < 0.5 else -along
			break
	if start == Vector3.INF:  # no hedge near: across the open, across your view
		for k in 8:
			var s := _ring_spot(cam, FOX_COME_M, 0.8)
			start = _floor_at(s.x, s.y, cam.y)
			if start != Vector3.INF:
				dir = _camera_fwd().cross(Vector3.UP) * (1.0 if _rng.randf() < 0.5 else -1.0)
				break
	if start == Vector3.INF:
		return
	f.merge({"out": true, "at": start, "dir": dir, "yaw": atan2(-dir.x, -dir.z), "state": "trot",
			"wait": _rng.randf_range(4.0, 10.0), "steer": 0.0, "probe": 0.0, "gy": start.y, "bob": 0.0}, true)
	f["node"].visible = true


# -- the owl ------------------------------------------------------------------------------------------------

func _update_owl(cam: Vector3, delta: float) -> void:
	var o := _owl
	var node: Node3D = o["node"]
	if not o["out"]:
		node.visible = false
		_owl_glide.visible_instance_count = 0
		o["wait"] -= delta
		if _owl_n > 0 and o["wait"] <= 0.0:
			o["wait"] = 4.0
			_spawn_owl(cam)
		return
	if o["state"] == "sit":
		var d := _flat(cam, o["at"])
		if d > OWL_LOST_M or (_owl_n == 0 and d > 25.0):
			o["out"] = false
			o["wait"] = _rng.randf_range(5.0, 15.0)
			return
		if d < OWL_FLUSH_M:  # off it glides, low and silent
			var away := Vector3(o["at"].x - cam.x, 0, o["at"].z - cam.z).normalized()
			o["vel"] = away.rotated(Vector3.UP, _rng.randf_range(-0.6, 0.6)) * OWL_GLIDE
			o["from"] = o["at"] + Vector3.UP * 0.2
			o["t"] = 0.0
			o["state"] = "glide"
			node.visible = false
		else:
			if d < 25.0:  # it turns to watch you, in jerks, as an owl turns its head
				o["look"] -= delta
				if o["look"] <= 0.0:
					o["look"] = _rng.randf_range(0.8, 2.5)
					o["aim"] = _yaw_to(o["at"], cam) + _rng.randf_range(-0.3, 0.3)
				o["yaw"] = lerp_angle(o["yaw"], o["aim"], 1.0 - exp(-6.0 * delta))
			node.global_position = o["at"]
			node.rotation = Vector3(0.0, o["yaw"], 0.0)
			return
	o["t"] += delta
	var t: float = o["t"]
	if t > 7.0:
		o["out"] = false
		o["wait"] = _rng.randf_range(60.0, 120.0)
		_owl_glide.visible_instance_count = 0
		return
	var vel: Vector3 = o["vel"]
	var drop := -1.2 * sin(minf(t / 1.6, 1.0) * PI / 2.0) + maxf(0.0, t - 1.6) * 0.8  # down off the perch, then up
	var pos: Vector3 = o["from"] + vel * t + Vector3.UP * drop
	_owl_glide.visible_instance_count = 1
	_owl_glide.set_instance_transform(0, Transform3D(Basis.looking_at(vel.normalized(), Vector3.UP), pos))
	var beating := t < 0.7 or fposmod(t, 3.0) < 0.5
	_owl_glide.set_instance_custom_data(0, Color(0.0, 0.9 if beating else 0.06, 0.05, 0.0))


func _spawn_owl(cam: Vector3) -> void:
	var picks := _near(_owl_spots, cam, OWL_COME_M.y).filter(func(e):
		var d := _flat(cam, e[0])
		return d > OWL_COME_M.x and d < OWL_COME_M.y)
	for k in mini(8, picks.size()):
		var e: Array = picks[_rng.randi() % picks.size()]
		var top := _perch_top(e[1])
		if top == Vector3.INF:
			continue
		var yaw := _rng.randf() * TAU
		_owl.merge({"out": true, "at": top, "state": "sit", "yaw": yaw, "aim": yaw, "look": 0.0, "t": 0.0}, true)
		_owl["node"].visible = true
		return


# -- the dragon ---------------------------------------------------------------------------------------------

func _update_dragon(delta: float) -> void:
	var s := _dragon_s
	if s["t"] < 0.0:
		_dragon.visible_instance_count = 0
		if _dragon_f <= 0.0:
			return
		s["wait"] -= delta * _dragon_f
		if s["wait"] > 0.0:
			return
		s.merge({"t": 0.0, "stay": _rng.randf_range(DRAGON_STAY_S.x, DRAGON_STAY_S.y), "a": _rng.randf() * TAU,
				"r": _rng.randf_range(DRAGON_R_M.x, DRAGON_R_M.y), "up": _rng.randf_range(DRAGON_UP_M.x, DRAGON_UP_M.y),
				"dir": 1.0 if _rng.randf() < 0.5 else -1.0, "prev": Vector3.INF}, true)
	s["t"] += delta
	var t: float = s["t"]
	var stay: float = s["stay"]
	if t > stay:
		s["t"] = -1.0
		s["wait"] = _rng.randf_range(DRAGON_EVERY_S.x, DRAGON_EVERY_S.y)
		_dragon.visible_instance_count = 0
		return
	# it spirals in from far off, circles, and spirals away again
	var spread := 700.0 * (1.0 - smoothstep(0.0, 25.0, t)) + 700.0 * smoothstep(stay - 25.0, stay, t)
	var r: float = s["r"] + spread
	s["a"] += s["dir"] * DRAGON_SPEED / r * delta
	var a: float = s["a"]
	var pos := _peak + Vector3(cos(a) * r, s["up"] + 8.0 * sin(t * 0.21) + spread * 0.15, sin(a) * r)
	var prev: Vector3 = s["prev"]
	s["prev"] = pos
	if prev == Vector3.INF or pos.distance_to(prev) < 0.0001:
		return
	var basis := Basis.looking_at((pos - prev).normalized(), Vector3.UP) * Basis(Vector3.BACK, 0.3 * s["dir"])
	_dragon.visible_instance_count = 1
	_dragon.set_instance_transform(0, Transform3D(basis, pos))
	_dragon.set_instance_custom_data(0, Color(0.0, 1.0 if fposmod(t, 12.0) < 5.0 else 0.05, 0.1, 0.0))


# -- making them --------------------------------------------------------------------------------------------

func _creature(scene_path: String, kind: String) -> Node3D:
	var root := super(scene_path, kind)
	if root.get_child_count() == 0:
		return root
	var model := root.get_child(0) as Node3D
	model.rotation.y -= FACING.get(kind, 0.0)
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty() and ANIM_RATE.has(kind):
		root.set_meta("ap", aps[0])
	model.scale *= SIZE.get(kind, 1.0)
	for m in model.find_children("*", "MeshInstance3D", true, false):  # none of them glows (duck_01's head came out so)
		var mesh: Mesh = m.mesh
		for k in mesh.get_surface_count():
			var mat := m.get_active_material(k) as BaseMaterial3D
			if mat != null and mat.emission_enabled:
				mat = mat.duplicate()
				mat.emission_enabled = false
				m.set_surface_override_material(k, mat)
	return root


## Plays `anim` on a rigged creature (`node` from _creature) at its ANIM_RATE; "" stands it still, head up (Graze's
## first frame, before the head dips). Returns false for one with no rig, for the code to move it instead.
func _pose(node: Node3D, kind: String, anim: String) -> bool:
	var ap: AnimationPlayer = node.get_meta("ap", null)
	if ap == null:
		return false
	var want := anim if anim != "" else "Graze"
	if not ap.has_animation(want):
		return false
	if ap.assigned_animation != want or (anim == "" and ap.is_playing()) or (anim != "" and not ap.is_playing()):
		ap.play(want)
		if anim == "":
			ap.seek(0.0, true)
			ap.pause()
	ap.speed_scale = ANIM_RATE[kind].get(want, 1.0)
	return true


## Pauses a rigged creature's animation while it is not out.
func _rest(node: Node3D) -> void:
	var ap: AnimationPlayer = node.get_meta("ap", null)
	if ap != null and ap.is_playing():
		ap.pause()


## One bird-like silhouette (birds.gdshader: custom data x the wingbeat's phase, y how hard it beats, z how
## far the wings are held up).
func _silhouette(mesh: ArrayMesh, colour: Color, flap_hz: float, flap: float, clear := false) -> MultiMesh:
	var mat := ShaderMaterial.new()
	mat.shader = BIRD_SHADER
	if clear:  # seen through the haze (a dragon far off over the mountain would be lost in it)
		mat.shader = Shader.new()
		mat.shader.code = BIRD_SHADER.code.replace("shadows_disabled;", "shadows_disabled, fog_disabled;")
	mat.set_shader_parameter("colour", colour)
	mat.set_shader_parameter("flap_hz", flap_hz)
	mat.set_shader_parameter("flap", flap)
	mesh.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = 1
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))
	add_child(mi)
	return mm


## The dragon's silhouette (forward -z, up y, metres): bat wings with three long fingers each side and the
## membrane scalloped between them, a long neck and horned head, and a long tail ending in a spade. UV.x runs
## 0 at the body to 1 at a wingtip (birds.gdshader bends the wings by it).
static func _dragon_mesh() -> ArrayMesh:
	var bw := 0.7
	var half := 12.5
	var verts := []  # Arrays, not packed ones: the lambda below must add to these, not to copies
	var uvs := []
	var tri := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		for v in [a, b, c]:
			verts.append(v)
			uvs.append(Vector2(clampf((absf(v.x) - bw) / (half - bw), 0.0, 1.0), 0.0))
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		tri.call(a, b, c)
		tri.call(a, c, d)
	# body, neck and head, tail and spade (z: nose at -10, spade tip at +17)
	quad.call(Vector3(0, 0, -3.2), Vector3(bw, 0, 0), Vector3(0, 0, 3.4), Vector3(-bw, 0, 0))
	quad.call(Vector3(-0.35, 0, -3.0), Vector3(0.35, 0, -3.0), Vector3(0.2, 0, -8.2), Vector3(-0.2, 0, -8.2))
	tri.call(Vector3(-0.55, 0, -8.0), Vector3(0.55, 0, -8.0), Vector3(0, 0, -10.0))
	for side in [-1.0, 1.0]:
		tri.call(Vector3(side * 0.3, 0, -8.3), Vector3(side * 0.9, 0, -7.0), Vector3(side * 0.45, 0, -7.9))  # a horn
	quad.call(Vector3(-0.45, 0, 3.0), Vector3(0.45, 0, 3.0), Vector3(0.08, 0, 15.0), Vector3(-0.08, 0, 15.0))
	quad.call(Vector3(0, 0, 14.6), Vector3(0.8, 0, 15.6), Vector3(0, 0, 17.2), Vector3(-0.8, 0, 15.6))
	# wings: root, wrist, three fingertips, scallops between them, back to the root
	for side in [-1.0, 1.0]:
		var p := func(x: float, z: float) -> Vector3:
			return Vector3(side * x, 0, z)
		var hub: Vector3 = p.call(4.5, 1.0)
		var rim := [p.call(bw, -2.2), p.call(5.0, -4.0), p.call(half, 0.2), p.call(9.4, 1.9), p.call(10.0, 4.2),
				p.call(7.2, 3.9), p.call(6.6, 6.0), p.call(4.0, 4.4), p.call(bw, 3.0)]
		for k in rim.size() - 1:
			tri.call(hub, rim[k], rim[k + 1])
		tri.call(hub, rim[rim.size() - 1], rim[0])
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
