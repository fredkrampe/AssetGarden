extends Node3D
## Small wildlife that moves (the birds and bats are birds.gd's; beasts.gd extends this with more), kept round the
## camera as you walk:
##
## - Rabbits on open grass in the countryside, most at dawn and dusk (RABBIT_H), fewer at midday. They graze,
##   hop a few hops and graze again; come within ALERT_M and one sits up, within FLEE_M it bolts in long fast
##   hops for the nearest cover (a bush, a hedge, a fallen log) and is gone. The rabbits placed in a section (a
##   warren's, Coney Garth) are taken over too (_adopt_rabbit): out by day within WARREN_DRAW_M, each grazes and
##   hops about its place, bolts the same, and comes back out there a little later.
## - Squirrels by day round the trees, mostly in the woods: they forage in dashes and pauses near a tree,
##   now and then run to another; come within SQ_FLEE_M and one races to its tree and spirals up the trunk,
##   on the bark (each tree's trunk is traced from its mesh, _climb_of), into the leaves and out of sight; on
##   a tree with nowhere to hide it keeps still at the top of its climb, round the far side from you.
## - Butterflies by day in sunshine (BUTTERFLY_H), fluttering round flowers, planters and bushes, settling on
##   them with their wings folded up, then moving on.
## - Fireflies after dusk (FIREFLY_H), blinking low over the grass.
## - Will-o'-wisps and fairies at night round the mystic places (MYSTIC: glowing mushrooms and flowers,
##   crystals, the moon well, dolmens...). Wisps drift and bob there; walk up and they come and circle you a
##   while, then float off ahead. Fairies flit and hover among the glowing things, now and then darting up to
##   look at you. The nearest wisp casts a little light.
## - Fish jumping in the lakes now and then (FISH_EVERY_S), with a ring of ripples where they go in.
## - Hedgehogs from dusk until before dawn (HEDGEHOG_H), snuffling along the edges of hedges, bushes and logs
##   (the rabbits' cover), shuffling a little way and nosing about; come within HH_CURL_M and one curls up
##   into a ball, and stays so until you have gone a little way off.
##
## The time of year (seasons.gd life) has its say: butterflies from spring to early autumn, fireflies only in
## high summer, hedgehogs asleep through the winter. The hours (RABBIT_H...) are a midsummer's day's, laid over
## today's sunrise and sunset (daylight.gd solar). While snow lies the rabbits and squirrels leave their prints
## (tracks.gd, world.tracks).
##
## Rabbits and squirrels are models (rabbit_01, squirrel_01 in assets/), rigged (`ag rig`, quadruped: they Hop,
## one Hop a hop or bound, and Graze; _pose); until they are built a rough stand-in
## made of spheres takes their place (the hedgehog, hedgehog_01, has only its stand-in so far). Butterflies are wing cards (critter_wings.gdshader), the lights are
## glow quads (critter_glow.gdshader). How many are out follows the hour and the weather (weather.gd "birds" by
## day, "crickets" by night): none in rain. With the clock stopped (screenshots, benches) they are seeded.

const WINGS := preload("res://world/critter_wings.gdshader")
const GLOW := preload("res://world/critter_glow.gdshader")
const RIPPLE := preload("res://world/critter_ripple.gdshader")
const RABBIT_SCENE := "res://assets/rabbit_01.glb"
const SQUIRREL_SCENE := "res://assets/squirrel_01.glb"
const HEDGEHOG_SCENE := "res://assets/hedgehog_01.glb"
const DAYLIGHT := preload("res://world/daylight.gd")
const MODEL_TURN := PI  # the models face +z (gen.py face()); the critters here go towards -z
const MODEL_FACING := {"rabbit": PI / 2}  # how far a model's nose is turned off +z (rabbit_01 faces +x)
# Playback speeds. The deer's walk keeps a planted hoof still at DEER_WALK; its run is one gallop stride per bound
# (DEER_BOUND[0]). The fox's short legs would need 5 and 14 strides a second to keep its feet still at FOX_TROT and
# FOX_RUN, so it takes a fox's own pace (about 3 a second trotting, 4 running) and its feet slip a little. The
# rabbits and squirrels hop by the code's beat instead (_pose's cycle: one Hop a hop, SQ_BOUND_S a bound).
const ANIM_RATE := {"deer": {"Graze": 1.0, "Walk": 1.1, "Run": 1.2}, "fox": {"Walk": 4.0, "Run": 2.6},
		"rabbit": {"Graze": 1.0}, "squirrel": {"Graze": 1.0}}
const SQ_BOUND_S := Vector2(0.22, 0.16)  # a squirrel's bound, dashing and racing (and climbing)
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
const HOP_RISE := 0.75  # a hop may climb or drop this much per metre of it (about 37 degrees); steeper, it turns along the slope
const RABBIT_STEEP := 0.62  # no rabbit comes out where the ground rises more than this per metre (about 32 degrees)
const COVER := ["bush", "shrub", "hedge", "log_fallen", "fern", "tree_"]  # where a rabbit runs to
const COVER_M := 22.0
# The rabbits placed in the sections (a warren's) come alive: each grazes and hops about where it was placed,
# sits up and bolts for cover like the others, then comes back out a while later once you are not right there.
const WARREN_DRAW_M := 45.0  # they are out when you are this near...
const WARREN_MIDDAY := 0.7  # ...this share of them by day, all at dawn and dusk (RABBIT_H)
const WARREN_RANGE_M := 4.0  # each grazes about within this of its place
const WARREN_BACK_S := Vector2(10.0, 25.0)  # gone to ground this long after a bolt

const SQUIRRELS := 4
const SQUIRREL_H := Vector2(6.0, 19.5)
const SQ_COME_M := Vector2(12.0, 30.0)
const SQ_LOST_M := 40.0
const SQ_FLEE_M := 9.0
const SQ_DASH := 2.6  # m/s foraging, in dashes...
const SQ_RUN := 5.0  # ...and racing for its tree
const SQ_CLIMB := 1.8  # m/s up the trunk
const SQ_ON_BARK_M := 0.01  # its feet this far off the bark
const TRUNK_STEP_M := 0.25  # a trunk is traced up its bark mesh in steps this far apart...
const TRUNK_BAND_M := 0.2  # ...from the points this near each step's height
const TRUNK_ROUND := 1.6  # a band drawn out more than this (longest spread / shortest) is two stems, not one
const TRUNK_INTO_CROWN_M := 0.9  # a squirrel climbs this far up into the leaves and is gone...
const TRUNK_MIN_CLIMB_M := 2.0  # ...but at least this high (a fir's skirt of needles nearly meets the ground)
const TRUNK_TIP_M := 0.6  # with no leaves to hide in, it stops this far below the top of the bark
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

const HEDGEHOGS := 2
const HEDGEHOG_H := Vector2(20.2, 4.8)
const HH_COME_M := Vector2(12.0, 28.0)  # they appear this far from you, by cover
const HH_LOST_M := 40.0
const HH_CURL_M := 3.0  # come this close and it curls up...
const HH_UNCURL_M := 6.0  # ...until you are this far off
const HH_WALK := 0.22  # m/s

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
var _warren := []  # the placed rabbits, live (_adopt_rabbit): the same as _rabbits' plus "home" and "shy"
var _warren_f := 0.0  # those whose "shy" is under this may be out now
var _squirrel_n := 0
var _hedgehogs := []
var _hedgehog_n := 0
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
	for i in HEDGEHOGS:
		_hedgehogs.append({"node": _creature(HEDGEHOG_SCENE, "hedgehog"), "out": false, "wait": _rng.randf_range(0.0, 4.0)})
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
	for r in _warren:
		_update_rabbit(r, r["shy"] < _warren_f, cam, delta)
	for i in SQUIRRELS:
		_update_squirrel(_squirrels[i], i < _squirrel_n, cam, delta)
	for i in HEDGEHOGS:
		_update_hedgehog(_hedgehogs[i], i < _hedgehog_n, cam, delta)
	_update_butterflies(cam, delta)
	_update_fireflies(cam, delta)
	_update_wisps(cam, delta)
	_update_fairies(cam, delta)
	_update_fish(cam, delta)


## What is out to be seen now, for the field guide (field_guide.gd): [kind, where] for each creature on show.
## beasts.gd adds its own.
func sightings() -> Array:
	var out := []
	for r in _rabbits + _warren:
		_node_sighting(out, "rabbit", r)
	for s in _squirrels:
		_node_sighting(out, "squirrel", s)
	for g in _hedgehogs:
		_node_sighting(out, "hedgehog", g)
	if _fish.visible:
		out.append(["fish", _fish.global_position])
	_mm_sightings(out, "butterfly", _bf)
	_mm_sightings(out, "firefly", _ff)
	_mm_sightings(out, "wisp", _wisp_mm)
	_mm_sightings(out, "fairy", _fairy_mm)
	return out


static func _node_sighting(out: Array, kind: String, c: Dictionary) -> void:
	var node: Node3D = c["node"]
	if c["out"] and node.visible:
		out.append([kind, node.global_position + Vector3.UP * 0.15])


## The shown instances of a MultiMesh (those hidden are scaled to (almost) nothing or put far below), in world
## space (the MultiMeshInstance3D sits at the origin of this node, which sits at the world origin).
static func _mm_sightings(out: Array, kind: String, mm: MultiMesh) -> void:
	for i in mm.visible_instance_count:
		var t := mm.get_instance_transform(i)
		if t.basis.x.length_squared() > 1e-4 and t.origin.y > -500.0:
			out.append([kind, t.origin])


func _recount_now() -> void:
	var w: Dictionary = world.weather_now()
	var h := DAYLIGHT.solar(world.hour)  # the hour of a midsummer's day that looks like now
	var life: Dictionary = world.season_now.get("life", {})
	var day: float = w["birds"]
	var night: float = w["crickets"]
	var rf := maxf(maxf(_window(h, RABBIT_H[0]), _window(h, RABBIT_H[1])),
			RABBIT_MIDDAY * _window(h, Vector2(RABBIT_H[0].x, RABBIT_H[1].y)))
	_rabbit_n = roundi(RABBITS * rf * day)
	_warren_f = maxf(maxf(_window(h, RABBIT_H[0]), _window(h, RABBIT_H[1])),
			WARREN_MIDDAY * _window(h, Vector2(RABBIT_H[0].x, RABBIT_H[1].y))) * day
	_squirrel_n = roundi(SQUIRRELS * _window(h, SQUIRREL_H) * day)
	var sun := 1.0 if world.weather == "fair" else (0.25 if world.weather == "overcast" else 0.0)
	_bf_n = roundi(BUTTERFLIES * _window(h, BUTTERFLY_H) * day * sun * life.get("butterfly", 1.0)) \
			if not _flowers.is_empty() else 0
	_ff_n = roundi(FIREFLIES * _window(h, FIREFLY_H) * night * life.get("firefly", 1.0))
	_hedgehog_n = roundi(HEDGEHOGS * _window(h, HEDGEHOG_H) * maxf(night, 0.4) * life.get("hedgehog", 1.0)) \
			if not _cover.is_empty() else 0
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
				if id == RABBIT_SCENE.get_file().get_basename() and group == "Props":
					_adopt_rabbit(prop)
					continue
				for word in COVER:
					if id.contains(word):
						_add(_cover, at)
						break
				if id.begins_with("tree_"):
					var trunk := _trunk(prop, woods)
					if not trunk.is_empty():
						_add(_trees, trunk)
				for word in FLOWERS:
					if id.contains(word):
						var top := 0.5 if word in ["flower", "foxglove"] else (0.9 if word == "planter" else 1.1)
						_add(_flowers, at + Vector3(0, top * prop.scale.y, 0))
						break
				for word in MYSTIC:
					if id.contains(word):
						_add(_mystic, at + Vector3(0, 0.3, 0))
						break


## A tree as the squirrels see it: [trunk base, trunk radius (world frame), in the woods, the tree's transform,
## its climb (_climb_of)]; [] if its trunk could not be traced.
func _trunk(prop: Node3D, woods: bool) -> Array:
	var key := prop.scene_file_path
	if not _trunk_cache.has(key):
		_trunk_cache[key] = _climb_of(prop)
	var c: Dictionary = _trunk_cache[key]
	if c.is_empty():
		return []
	var p: PackedFloat32Array = c["path"]
	var xf := prop.global_transform
	return [xf * Vector3(p[1], 0.0, p[2]), p[3] * prop.scale.x, woods, xf, c]


## The way up a tree's trunk, traced from its bark mesh in the tree's own frame: {"path": [height, centre x,
## centre z, radius] every TRUNK_STEP_M up the trunk (through a fork it follows the thicker stem), "top": how
## high a squirrel climbs, "crown": whether it is then hidden in the leaves (else it clings there, still)}.
## {} if the tree has no mesh to trace.
func _climb_of(prop: Node3D) -> Dictionary:
	var bark := PackedVector3Array()
	var other := PackedVector3Array()
	var leaves := PackedVector3Array()
	var to_prop := prop.global_transform.affine_inverse()
	for mi in prop.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		var xf: Transform3D = to_prop * (mi as MeshInstance3D).global_transform
		for i in mesh.get_surface_count():
			var mat := (mi as MeshInstance3D).get_active_material(i)
			var what := ((mat.resource_name if mat != null else "") + " " + mi.name).to_lower()
			var vs: PackedVector3Array = xf * (mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			if what.contains("foliage") or what.contains("leaves") or what.contains("needles"):
				leaves.append_array(vs)
			elif what.contains("trunk") or what.contains("bark"):
				bark.append_array(vs)
			else:
				other.append_array(vs)
	if bark.is_empty():
		bark = other  # one material for the whole tree (the dead one)
	if bark.is_empty():
		return {}
	var path := _trace_trunk(bark)
	if path.is_empty():
		return {}
	var traced := path[path.size() - 4]
	var low := INF  # the leaves round the trunk start here
	for v in leaves:
		if v.y < low and Vector2(v.x - path[1], v.z - path[2]).length() < 2.5:
			low = v.y
	if low < INF and low + TRUNK_INTO_CROWN_M < traced:
		return {"path": path, "top": minf(maxf(low + TRUNK_INTO_CROWN_M, TRUNK_MIN_CLIMB_M), traced), "crown": true}
	var tip := -INF
	for v in bark:
		tip = maxf(tip, v.y)
	# up to where it can climb no further (just under the leaves: into them), short of a bare trunk's tip
	return {"path": path, "top": minf(traced, tip - TRUNK_TIP_M), "crown": low < traced + 0.5}


## Follows a trunk up from its foot (see _climb_of): in each band of points the stem's middle and radius, until
## the points run out or the stem it is on splits into ones too thin or too far apart to follow.
func _trace_trunk(pts: PackedVector3Array) -> PackedFloat32Array:
	var bins := {}  # tenth of a metre of height -> points
	var foot_x := []
	var foot_z := []
	for v in pts:
		var k := floori(v.y * 10.0)
		if not bins.has(k):
			bins[k] = []  # an Array, not a packed one: those are copied, and the append would be lost
		bins[k].append(v)
		if v.y > 0.4 and v.y < 0.8:
			foot_x.append(v.x)
			foot_z.append(v.z)
	if foot_x.is_empty():
		return PackedFloat32Array()
	foot_x.sort()
	foot_z.sort()
	var c := Vector2(foot_x[foot_x.size() / 2], foot_z[foot_z.size() / 2])
	var r := 0.6
	var thinnest := INF
	var out := PackedFloat32Array()
	var h := 0.6
	while true:
		var band: Array[Vector2] = []
		for k in range(floori((h - TRUNK_BAND_M) * 10.0), floori((h + TRUNK_BAND_M) * 10.0) + 1):
			for v: Vector3 in bins.get(k, []):
				if absf(v.y - h) < TRUNK_BAND_M and Vector2(v.x, v.z).distance_to(c) < r * 1.5 + 0.15:
					band.append(Vector2(v.x, v.z))
		if band.size() < 8:
			break
		var fit := _fit_stem(band)
		var swollen := fit.z > thinnest * 1.6 + 0.08
		if not out.is_empty() and (swollen or fit.w > TRUNK_ROUND):
			# perhaps a fork, or a branch leaving: if the band splits into two stems clear of each other, keep
			# to the one it is on; if not, it is one stem (bumpy bark), and it stops where that swells
			var halves := _split_stems(band)
			var apart := false
			var fa := fit
			var fb := fit
			if halves[0].size() >= 8 and halves[1].size() >= 8:
				fa = _fit_stem(halves[0])
				fb = _fit_stem(halves[1])
				apart = Vector2(fa.x, fa.y).distance_to(Vector2(fb.x, fb.y)) > 0.85 * (fa.z + fb.z)
			if apart:
				var on_a := Vector2(fa.x, fa.y).distance_to(c) <= Vector2(fb.x, fb.y).distance_to(c)
				fit = fa if on_a else fb
				if fit.z > thinnest * 1.6 + 0.08:
					break
			elif swollen:
				break
		c = Vector2(fit.x, fit.y)
		r = fit.z
		thinnest = minf(thinnest, r)
		if out.is_empty():
			out.append_array([0.0, c.x, c.y, r])  # down to the ground as it is here
		out.append_array([h, c.x, c.y, r])
		h += TRUNK_STEP_M
	return _smoothed(out)


## A traced trunk with each step's middle and radius averaged with its neighbours' (bark knobs and branch
## stubs make them jump a few centimetres from one step to the next).
func _smoothed(path: PackedFloat32Array) -> PackedFloat32Array:
	var n := path.size() / 4
	var out := path.duplicate()
	for i in range(2, n - 1):  # the ground and the first traced step stay as they are
		for j in [1, 2, 3]:
			out[i * 4 + j] = (path[(i - 1) * 4 + j] + 2.0 * path[i * 4 + j] + path[(i + 1) * 4 + j]) / 4.0
	return out


## (middle x, middle z, radius, how drawn out it is) of one band of a stem's points: the last is the ratio of its
## longest spread to its shortest, about 1 round a single stem and more for two side by side.
func _fit_stem(band: Array[Vector2]) -> Vector4:
	var lo := Vector2(INF, INF)
	var hi := -lo
	var m := Vector2.ZERO
	for p in band:
		lo = lo.min(p)
		hi = hi.max(p)
		m += p
	m /= band.size()
	var mid := (lo + hi) / 2.0
	var ds: Array[float] = []
	var sxx := 0.0
	var szz := 0.0
	var sxz := 0.0
	for p in band:
		ds.append(p.distance_to(mid))
		var q := p - m
		sxx += q.x * q.x
		szz += q.y * q.y
		sxz += q.x * q.y
	ds.sort()
	var half := (sxx + szz) / 2.0
	var spread := sqrt(pow((sxx - szz) / 2.0, 2) + sxz * sxz)
	return Vector4(mid.x, mid.y, ds[ds.size() / 2], sqrt((half + spread) / maxf(half - spread, 1e-9)))


## The two clusters a band splits into (two-means from its two furthest-apart points).
func _split_stems(band: Array[Vector2]) -> Array:
	var a := band[0]
	for p in band:
		if p.distance_to(band[0]) > a.distance_to(band[0]):
			a = p
	var b := a
	for p in band:
		if p.distance_to(a) > b.distance_to(a):
			b = p
	var one: Array[Vector2] = []
	var two: Array[Vector2] = []
	for i in 6:
		one = []
		two = []
		for p in band:
			if p.distance_to(a) <= p.distance_to(b):
				one.append(p)
			else:
				two.append(p)
		if one.is_empty() or two.is_empty():
			break
		a = Vector2.ZERO
		for p in one:
			a += p
		a /= one.size()
		b = Vector2.ZERO
		for p in two:
			b += p
		b /= two.size()
	return [one, two]


## Where a climbing squirrel's trunk is `h` up (the tree's own frame): Vector3(centre x, centre z, radius).
func _trunk_at(path: PackedFloat32Array, h: float) -> Vector3:
	var n := path.size() / 4
	for i in range(1, n):
		if path[i * 4] >= h:
			var a := (i - 1) * 4
			var b := i * 4
			var f := clampf((h - path[a]) / maxf(path[b] - path[a], 0.001), 0.0, 1.0)
			return Vector3(lerpf(path[a + 1], path[b + 1], f), lerpf(path[a + 2], path[b + 2], f),
					lerpf(path[a + 3], path[b + 3], f))
	var e := (n - 1) * 4
	return Vector3(path[e + 1], path[e + 2], path[e + 3])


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
		_rest(node)
		r["wait"] -= delta
		if wanted and r["wait"] <= 0.0:
			r["wait"] = 1.5
			if r.has("home"):
				_home_rabbit(r, cam)
			else:
				_spawn_rabbit(r, cam)
		return
	var d := _flat(cam, r["at"])
	if d > (WARREN_DRAW_M + 5.0 if r.has("home") else RABBIT_LOST_M) or (not wanted and d > 25.0):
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
				if r.has("home") and _flat(r["at"], r["home"]) > WARREN_RANGE_M:
					r["yaw"] = _yaw_to(r["at"], r["home"]) + _rng.randf_range(-0.5, 0.5)  # back towards its place
				_next_hop(r, HOP)
		"hop", "bolt":
			var hop: Array = HOP if r["state"] == "hop" else BOLT
			r["t"] += delta / hop[0]
			if r["t"] >= 1.0:
				r["at"] = r["to"]
				r["hops"] -= 1
				if r["state"] == "bolt" and (r["hops"] <= 0 or _flat(r["at"], r["goal"]) < 0.8):
					r["out"] = false  # into the cover, gone
					var back: Vector2 = WARREN_BACK_S if r.has("home") else Vector2(8.0, 18.0)
					r["wait"] = _rng.randf_range(back.x, back.y)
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
		if p == Vector3.INF or _steep_at(p, RABBIT_STEEP):
			continue
		r.merge({"out": true, "at": p, "to": p, "from": p, "t": 0.0, "state": "graze", "hops": 0,
				"wait": _rng.randf_range(1.0, 6.0), "yaw": _rng.randf() * TAU, "nibble": _rng.randf() * TAU,
				"goal": p}, true)
		r["node"].visible = true
		return


## A rabbit placed in a section, taken over to live (_warren): the prop is hidden (and loses its collision) and a
## creature grazes about its place instead.
func _adopt_rabbit(prop: Node3D) -> void:
	prop.visible = false
	for c in prop.find_children("*", "CollisionObject3D", true, false):
		c.queue_free()
	_warren.append({"node": _creature(RABBIT_SCENE, "rabbit"), "out": false, "wait": _rng.randf_range(0.0, 1.0),
			"home": prop.global_position, "shy": _rng.randf(), "fresh": true})


## A warren rabbit comes out near its place, if you are near enough to see it but (after the first time) not so
## near that it would only bolt again.
func _home_rabbit(r: Dictionary, cam: Vector3) -> void:
	var home: Vector3 = r["home"]
	var d := _flat(cam, home)
	if d > WARREN_DRAW_M or (d < ALERT_M and not r["fresh"]):
		return
	var a := _rng.randf() * TAU
	var p := _floor_at(home.x + cos(a) * _rng.randf_range(0.0, 1.5), home.z + sin(a) * _rng.randf_range(0.0, 1.5), home.y)
	if p == Vector3.INF:
		p = home
	r.merge({"out": true, "at": p, "to": p, "from": p, "t": 0.0, "state": "graze", "hops": 0, "fresh": false,
			"wait": _rng.randf_range(1.0, 6.0), "yaw": _rng.randf() * TAU, "nibble": _rng.randf() * TAU,
			"goal": p}, true)
	r["node"].visible = true


## Sets off on the next hop `hop` ([seconds, metres, height]) the way it faces; if that is blocked or too steep
## (HOP_RISE), the nearest way to it that is not, swinging out to either side in turn: on a steep hillside that
## is along the slope. Returns false, standing still, if it is boxed in all round.
func _next_hop(r: Dictionary, hop: Array) -> bool:
	var at: Vector3 = r["at"]
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	for k in 13:
		var off := 0.0 if k == 0 else side * (1.0 if k % 2 else -1.0) * ceilf(k / 2.0) * (PI / 6.0)
		var yaw: float = r["yaw"] + off
		var to := _floor_at(at.x - sin(yaw) * hop[1], at.z - cos(yaw) * hop[1], at.y)
		if to != Vector3.INF and absf(to.y - at.y) <= hop[1] * HOP_RISE:
			r["yaw"] = yaw
			r["from"] = at
			r["to"] = to
			r["t"] = 0.0
			return true
	r["from"] = at
	r["to"] = at
	r["t"] = 1.0  # no hop: it lands at once and stops (see the callers)
	r["hops"] = 0
	return false


## Does the ground round `p` rise more than `rise` per metre?
func _steep_at(p: Vector3, rise: float) -> bool:
	for d in [Vector2(1, 0), Vector2(0, 1)]:
		var a := _floor_at(p.x + d.x, p.z + d.y, p.y)
		var b := _floor_at(p.x - d.x, p.z - d.y, p.y)
		if a == Vector3.INF or b == Vector3.INF or absf(a.y - b.y) / 2.0 > rise:
			return true
	return false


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
	var hopping: bool = r["state"] == "hop" or r["state"] == "bolt"
	var hop: Array = HOP if r["state"] == "hop" else BOLT
	# rigged: a Hop each hop, Graze grazing, the head up sat up; the code only lifts and tips it
	var rigged := _pose(node, "rabbit", "Hop" if hopping else ("Graze" if r["state"] == "graze" else ""),
			hop[0] if hopping else 0.0)
	if hopping:
		var t: float = clampf(r["t"], 0.0, 1.0)
		p = r["from"].lerp(r["to"], t) + Vector3.UP * sin(PI * t) * hop[2]
		pitch = -0.35 * cos(PI * t) * (0.4 if rigged else 1.0)  # nose up taking off, down landing
		if not rigged:
			squash = 1.0 + 0.18 * sin(PI * t) - 0.12 * maxf(0.0, 1.0 - t * 6.0)
	else:
		p = r["at"]
		if r["state"] == "alert":
			pitch = -0.45  # sat up on its haunches
			p += Vector3.UP * 0.05
			if not rigged:
				squash = 1.12
		elif not rigged:  # grazing: the nose goes down now and then
			r["nibble"] += get_process_delta_time()
			pitch = 0.25 * maxf(0.0, sin(r["nibble"] * 1.3))
	node.global_position = p
	node.rotation = Vector3(pitch, r["yaw"], 0.0)
	node.scale = Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash))
	_track(r, "rabbit", r["at"], r["yaw"])


# -- squirrels ----------------------------------------------------------------------------------------------

func _update_squirrel(s: Dictionary, wanted: bool, cam: Vector3, delta: float) -> void:
	var node: Node3D = s["node"]
	if not s["out"]:
		node.visible = false
		_rest(node)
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
			var foot: Vector3 = trunk + Vector3(s["at"].x - trunk.x, 0, s["at"].z - trunk.z).normalized() \
					* (float(tree[1]) + SQ_ON_BARK_M)
			foot.y = s["at"].y
			if _run_to(s, foot, SQ_RUN, delta):
				s["state"] = "climb"
				s["angle"] = atan2(s["at"].z - trunk.z, s["at"].x - trunk.x)
				s["up"] = 0.0
		"climb":
			var climb: Dictionary = tree[4]
			var scale_y: float = (tree[3] as Transform3D).basis.get_scale().y
			var top: float = float(climb["top"]) * scale_y
			s["up"] = minf(float(s["up"]) + delta * SQ_CLIMB, top)
			if s["up"] < top:
				s["angle"] += delta * 2.2
			elif climb["crown"]:  # up into the leaves: gone
				s["out"] = false
				s["wait"] = _rng.randf_range(10.0, 22.0)
				return
			else:  # nowhere to hide: it keeps still, on the far side from you, until you have gone
				var away := atan2(float(s["at"].z) - cam.z, float(s["at"].x) - cam.x)
				s["angle"] = lerp_angle(float(s["angle"]), away, minf(1.0, delta * 1.5))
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
	var bound_s: float = {"dash": SQ_BOUND_S.x, "race": SQ_BOUND_S.y, "climb": SQ_BOUND_S.x}.get(s["state"], 0.0)
	var climbing: bool = s["state"] == "climb" and float(s["up"]) < float(s["tree"][4]["top"]) * \
			(s["tree"][3] as Transform3D).basis.get_scale().y
	var rigged := _pose(node, "squirrel", "Hop" if bound_s > 0.0 and (s["state"] != "climb" or climbing) else "",
			bound_s)
	if s["state"] == "climb":
		# round the bark as it is this far up (trunks taper, lean and fork), in the tree's frame
		var xf: Transform3D = s["tree"][3]
		var sc := xf.basis.get_scale()
		var h: float = float(s["up"]) / sc.y
		var at := _trunk_at(s["tree"][4]["path"], h)
		var a: float = s["angle"]
		var out := Vector3(cos(a), 0, sin(a))
		var mid := xf * Vector3(at.x, h, at.y)
		node.global_position = Vector3(mid.x, s["at"].y + s["up"], mid.z) + out * (at.z * sc.x + SQ_ON_BARK_M)
		# nose up the trunk, back to the outside, leaning round the way it spirals
		var up := Vector3.UP.lerp(Vector3(-sin(a), 0, cos(a)), 0.35).normalized()
		var z := -up
		var x := out.cross(z).normalized()
		node.global_basis = Basis(x, z.cross(x), z)
		node.scale = Vector3.ONE
		return
	var p: Vector3 = s["at"]
	var moving: bool = s["state"] == "dash" or s["state"] == "race"
	if moving and not rigged:
		p += Vector3.UP * absf(sin(s["bob"])) * 0.05
	node.global_position = p
	node.rotation = Vector3(-0.2 if not moving else 0.0, s["yaw"], 0.0)  # sat up a little while it pauses
	node.scale = Vector3.ONE
	_track(s, "squirrel", s["at"], s["yaw"])


## `c` (a creature's dictionary) of `kind` at `at` on the ground, facing `yaw`: its prints in the snow, if any
## (tracks.gd walk).
func _track(c: Dictionary, kind: String, at: Vector3, yaw: float) -> void:
	var t: Node3D = world.tracks
	if t != null and is_instance_valid(t):
		t.walk(c, kind, at, yaw)


# -- hedgehogs ----------------------------------------------------------------------------------------------

func _update_hedgehog(g: Dictionary, wanted: bool, cam: Vector3, delta: float) -> void:
	var node: Node3D = g["node"]
	if not g["out"]:
		node.visible = false
		g["wait"] -= delta
		if wanted and g["wait"] <= 0.0:
			g["wait"] = 2.0
			_spawn_hedgehog(g, cam)
		return
	var d := _flat(cam, g["at"])
	if d > HH_LOST_M or (not wanted and d > 20.0):
		g["out"] = false
		g["wait"] = _rng.randf_range(5.0, 20.0)
		return
	if g["state"] != "curl" and d < HH_CURL_M:
		g["state"] = "curl"
	match g["state"]:
		"snuffle":  # nosing about where it is
			g["wait"] -= delta
			g["bob"] += delta * 6.0
			if g["wait"] <= 0.0:
				var at: Vector3 = g["at"]
				var a: float = g["yaw"] + _rng.randf_range(-1.4, 1.4)
				var step := _rng.randf_range(0.8, 3.0)
				var goal := _floor_at(at.x - sin(a) * step, at.z - cos(a) * step, at.y)
				g["wait"] = 1.0
				if goal != Vector3.INF and absf(goal.y - at.y) < 0.3:
					g["goal"] = goal
					g["state"] = "walk"
		"walk":
			if _run_to(g, g["goal"], HH_WALK, delta):
				g["state"] = "snuffle"
				g["wait"] = _rng.randf_range(2.0, 7.0)
		"curl":
			if d < HH_UNCURL_M:
				g["curl"] = minf(float(g["curl"]) + delta * 3.0, 1.0)
			else:  # you have gone: it slowly uncurls
				g["curl"] = maxf(float(g["curl"]) - delta * 0.8, 0.0)
				if g["curl"] <= 0.0:
					g["state"] = "snuffle"
					g["wait"] = _rng.randf_range(1.0, 3.0)
	if g["state"] != "curl":
		g["curl"] = maxf(float(g["curl"]) - delta * 1.5, 0.0)
	var c: float = g["curl"]
	var p: Vector3 = g["at"]
	var pitch := 0.0
	if g["state"] == "snuffle":
		pitch = 0.12 * maxf(0.0, sin(g["bob"]))  # nose down to the ground and up
	elif g["state"] == "walk":
		p += Vector3.UP * absf(sin(g["bob"] * 2.0)) * 0.006
	node.global_position = p
	node.rotation = Vector3(pitch * (1.0 - c), g["yaw"], 0.0)
	node.scale = Vector3(1.0 + 0.1 * c, 1.0 + 0.15 * c, 1.0 - 0.3 * c)  # a ball


func _spawn_hedgehog(g: Dictionary, cam: Vector3) -> void:
	var picks := _near(_cover, cam, HH_COME_M.y).filter(func(c):
		var d := _flat(cam, c)
		return d > HH_COME_M.x and d < HH_COME_M.y)
	for k in mini(8, picks.size()):
		var c: Vector3 = picks[_rng.randi() % picks.size()]
		var a := _rng.randf() * TAU
		var p := _floor_at(c.x + cos(a) * _rng.randf_range(0.8, 2.0), c.z + sin(a) * _rng.randf_range(0.8, 2.0), cam.y)
		if p == Vector3.INF:
			continue
		g.merge({"out": true, "at": p, "goal": p, "state": "snuffle", "wait": _rng.randf_range(1.0, 4.0),
				"yaw": _rng.randf() * TAU, "bob": 0.0, "curl": 0.0}, true)
		g["node"].visible = true
		return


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

## Plays `anim` on a rigged creature (`node` from _creature) at its ANIM_RATE, or once every `cycle_s` seconds
## if that is given; "" stands it still, head up (Graze's first frame, before the head dips). Returns false for
## one with no rig, for the code to move it instead.
func _pose(node: Node3D, kind: String, anim: String, cycle_s := 0.0) -> bool:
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
	ap.speed_scale = ap.get_animation(want).length / cycle_s if cycle_s > 0.0 and anim != "" \
			else ANIM_RATE[kind].get(want, 1.0)
	return true


## Pauses a rigged creature's animation while it is not out.
func _rest(node: Node3D) -> void:
	var ap: AnimationPlayer = node.get_meta("ap", null)
	if ap != null and ap.is_playing():
		ap.pause()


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
		var aps := model.find_children("*", "AnimationPlayer", true, false)
		if not aps.is_empty() and ANIM_RATE.has(kind):
			root.set_meta("ap", aps[0])  # rigged (`ag rig`): _pose plays it
		return root
	var fur := StandardMaterial3D.new()
	fur.albedo_color = {"rabbit": Color(0.48, 0.38, 0.28), "hedgehog": Color(0.3, 0.24, 0.18)}.get(kind, Color(0.62, 0.3, 0.14))
	fur.roughness = 1.0
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color(0.92, 0.9, 0.86)
	if kind == "rabbit":  # forward is -z
		_blob(root, fur, Vector3(0, 0.12, 0.03), Vector3(0.14, 0.13, 0.2))
		_blob(root, fur, Vector3(0, 0.2, -0.11), Vector3(0.09, 0.09, 0.1))
		for s in [-1.0, 1.0]:
			_blob(root, fur, Vector3(s * 0.025, 0.31, -0.09), Vector3(0.025, 0.09, 0.015))
		_blob(root, pale, Vector3(0, 0.13, 0.14), Vector3(0.045, 0.045, 0.045))
	elif kind == "hedgehog":  # a mound of spines, a pale pointed face in front
		_blob(root, fur, Vector3(0, 0.06, 0.02), Vector3(0.09, 0.07, 0.12))
		var tip := StandardMaterial3D.new()
		tip.albedo_color = Color(0.6, 0.55, 0.45)
		tip.roughness = 1.0
		for k in 14:  # spines standing out of the mound, pale at the tips
			var a := k * 2.39996
			var r := 0.3 + 0.7 * sqrt(float(k) / 14.0)
			var at := Vector3(cos(a) * r * 0.08, 0.1 + 0.03 * (1.0 - r), 0.03 + sin(a) * r * 0.1)
			_blob(root, tip, at, Vector3(0.012, 0.025, 0.012))
		var face := StandardMaterial3D.new()
		face.albedo_color = Color(0.62, 0.5, 0.38)
		face.roughness = 1.0
		_blob(root, face, Vector3(0, 0.045, -0.1), Vector3(0.045, 0.04, 0.055))
		var nose := StandardMaterial3D.new()
		nose.albedo_color = Color(0.05, 0.04, 0.04)
		_blob(root, nose, Vector3(0, 0.04, -0.155), Vector3(0.012, 0.012, 0.012))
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
