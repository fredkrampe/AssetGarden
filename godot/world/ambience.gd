extends Node
## The world's ambient sound, placed from what the world already holds (no section lists its sounds):
##
## - Birds: each section's theme picks its birdsong (THEME_BIRDS; woods or fields). It plays at full level
##   inside the section and fades out over FADE_M beyond its edge, so neighbours crossfade. Day only.
## - Crickets at night instead, quieter in the woods.
## - Wind: follows the wind setting (G in world.gd: still, a breeze, blustery), sheltered in the woods.
## - Brooks: one sound per stream, kept at the point on the stream nearest the listener, so it is heard from
##   the water and grows louder as you near it. A stream crossing several sections is one stream (its parts
##   share a node name), so it plays once.
## - Sheep and cows call now and then, once their sound files are supplied (sounds/sheep.ogg, sounds/cow.ogg).
##
## The sound files: sounds.gd. Levels are below, in dB.

const SOUNDS := preload("res://world/sounds.gd")
const THEME_BIRDS := {"woods": "birds_woods", "countryside": "birds_fields", "street": "birds_fields",
		"market": "birds_fields"}
const FADE_M := 16.0  # a section's birds fade out over this far beyond its edge
const TILE_M := 48.0
const LEVEL_DB := {"birds_woods": -9.0, "birds_fields": -11.0, "crickets": -15.0, "wind": -15.0}
const WIND_GAIN := {0.0: 0.0, 1.0: 0.5, 2.0: 1.0}  # by wind_strength: still, a breeze (-6 dB), blustery
const WOODS_WIND := 0.45  # how much of the wind gets in under the trees
const BROOK_DB := 2.0
const BROOK_UNIT_M := 3.0  # the brook is at BROOK_DB this far from the water, quieter further off
const BROOK_MAX_M := 45.0
const CALLS := {"sheep": "sheep", "cow": "cow"}  # prop name prefix -> sound
const CALL_EVERY_S := Vector2(12.0, 45.0)
const SMOOTH := 1.5  # levels follow their targets at this rate (per second)

var world: Node3D  # world.gd: its sections, wind setting and night

var _beds := {}  # sound id -> AudioStreamPlayer (non-positional, looping)
var _gain := {}  # sound id -> current linear gain
var _brooks := {}  # stream name -> {"player": AudioStreamPlayer3D, "nodes": [stream_water nodes]}
var _calls := []  # [AudioStreamPlayer3D, seconds until its next call]


func _ready() -> void:
	for id in LEVEL_DB:
		var s := SOUNDS.stream(id)
		if s == null:
			continue
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.volume_db = -80.0
		add_child(p)
		p.play(randf() * s.get_length())  # the loops start at different points
		_beds[id] = p
		_gain[id] = 0.0
	_find_brooks()
	_find_animals()


func _find_brooks() -> void:
	var s := SOUNDS.stream("brook")
	if s == null:
		return
	for grid in world._sections:
		var section: Node3D = world._sections[grid]
		if not section.has_node("Streams"):
			continue
		for node in section.get_node("Streams").get_children():
			if not _brooks.has(node.name):
				var p := AudioStreamPlayer3D.new()
				p.stream = s
				p.volume_db = BROOK_DB
				p.unit_size = BROOK_UNIT_M
				p.max_distance = BROOK_MAX_M
				p.attenuation_filter_cutoff_hz = 12000.0  # a little duller from afar, not muffled
				add_child(p)
				p.play(randf() * s.get_length())
				_brooks[node.name] = {"player": p, "nodes": []}
			_brooks[node.name]["nodes"].append(node)


func _find_animals() -> void:
	for grid in world._sections:
		var section: Node3D = world._sections[grid]
		if not section.has_node("Props"):
			continue
		for prop in section.get_node("Props").get_children():
			for prefix in CALLS:
				var s := SOUNDS.stream(CALLS[prefix])
				if s == null or not String(prop.name).begins_with(prefix):
					continue
				var p := AudioStreamPlayer3D.new()
				p.stream = s
				p.unit_size = 4.0
				p.max_distance = 60.0
				p.position.y = 1.0
				prop.add_child(p)
				_calls.append([p, randf_range(2.0, CALL_EVERY_S.y)])


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var at := camera.global_position
	var birds := {}
	var woods := 0.0  # how far into woods the listener is (0-1)
	var crickets := 0.0
	for grid in world._sections:
		var section: Node3D = world._sections[grid]
		var w := _nearness(section, at)
		if w <= 0.0:
			continue
		var themes: Array[String] = []
		for t in String(section.theme).split(","):
			themes.append(t.strip_edges())
		for t in themes:  # the first theme with birds of its own
			if THEME_BIRDS.has(t):
				birds[THEME_BIRDS[t]] = maxf(birds.get(THEME_BIRDS[t], 0.0), w)
				break
		var is_woods := themes.has("woods")
		if is_woods:
			woods = maxf(woods, w)
		crickets = maxf(crickets, w * (0.5 if is_woods else 1.0))
	var night: bool = world._night
	var target := {"crickets": crickets if night else 0.0,
			"wind": WIND_GAIN.get(world.WINDS[world._wind], 0.5) * lerpf(1.0, WOODS_WIND, woods)}
	for id in ["birds_woods", "birds_fields"]:
		target[id] = 0.0 if night else birds.get(id, 0.0)
	var k := clampf(SMOOTH * delta, 0.0, 1.0)
	for id in _beds:
		_gain[id] = lerpf(_gain[id], target.get(id, 0.0), k)
		_beds[id].volume_db = LEVEL_DB[id] + linear_to_db(maxf(_gain[id], 0.0001))

	for name in _brooks:
		var b: Dictionary = _brooks[name]
		b["player"].global_position = _nearest_on_stream(b["nodes"], at)

	for c in _calls:
		c[1] -= delta
		if c[1] <= 0.0:
			c[0].pitch_scale = randf_range(0.9, 1.1)
			c[0].play()
			c[1] = randf_range(CALL_EVERY_S.x, CALL_EVERY_S.y)


## 1 inside the section's tile, falling to 0 at FADE_M beyond its edge.
func _nearness(section: Node3D, at: Vector3) -> float:
	var local := at - section.global_position
	var out := Vector2(maxf(absf(local.x) - TILE_M / 2.0, 0.0), maxf(absf(local.z) - TILE_M / 2.0, 0.0)).length()
	return clampf(1.0 - out / FADE_M, 0.0, 1.0)


## The point on a stream (its parts in every section it crosses) nearest `at`.
func _nearest_on_stream(nodes: Array, at: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var best_d := INF
	for node in nodes:
		var pts: PackedVector3Array = node.points
		for i in pts.size() - 1:
			var p := Geometry3D.get_closest_point_to_segment(at, node.to_global(pts[i]), node.to_global(pts[i + 1]))
			var d := p.distance_squared_to(at)
			if d < best_d:
				best_d = d
				best = p
	return best
