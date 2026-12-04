extends Node
## The world's ambient sound, placed from what the world already holds (no section lists its sounds):
##
## - Birds: each section's theme picks its birdsong (THEME_BIRDS; woods or fields). It plays at full level
##   inside the section and fades out over FADE_M beyond its edge, so neighbours crossfade.
## - The dawn chorus, from before sunrise, wherever there is birdsong (fuller in the woods).
## - Crickets at night, quieter in the woods.
## - Owls call now and then at night from the woods round about, up in the trees.
## How loud the birds, the chorus, the crickets and the owls are follows the time of day (daylight.gd sound),
## and the birds and the chorus the time of year too (seasons.gd life "song", "chorus"): fullest in spring,
## thinning through the autumn, a few robins in winter.
## - Rain, everywhere, as hard as the weather's rain (weather.gd); the weather also quietens the wildlife. Snow
##   (world.gd snowing) falls silently, and the cold of winter stills the crickets. Under a roof or a tree
##   (shelter.gd rain_mix) the rain beyond is dulled (a low-pass on the "Weather" bus) and you hear it drumming on
##   the roof (rain_roof) or pattering on the leaves (rain_leaves); after rain, drops fall from the trees (drips).
## - Wind: as hard as it blows (world.gd wind_now: the weather's, or G's setting), sheltered in the woods, gusting
##   and stronger on high ground, quieter under a roof (shelter.gd wind_factor); higher in pitch as it gusts.
## - Brooks: one sound per stream, kept at the point on the stream nearest the listener, so it is heard from
##   the water and grows louder as you near it. A stream crossing several sections is one stream (its parts
##   share a node name), so it plays once.
## - Sheep and cows call now and then, once their sound files are supplied (sounds/sheep.ogg, sounds/cow.ogg).
##
## The sound files: sounds.gd. Levels are below, in dB.

const SOUNDS := preload("res://world/sounds.gd")
const DAYLIGHT := preload("res://world/daylight.gd")
const THEME_BIRDS := {"woods": "birds_woods", "countryside": "birds_fields", "street": "birds_fields",
		"market": "birds_fields"}
const FADE_M := 16.0  # a section's birds fade out over this far beyond its edge
const TILE_M := 48.0
const LEVEL_DB := {"birds_woods": -9.0, "birds_fields": -11.0, "dawn_chorus": -8.0, "crickets": -15.0,
		"wind": -15.0, "rain": -9.0, "rain_roof": -7.0, "rain_leaves": -9.0, "drips": -12.0}
const WEATHER_BEDS := ["rain", "wind", "rain_roof", "rain_leaves", "drips"]  # on the "Weather" bus
const MUFFLE_HZ := Vector2(20000.0, 1400.0)  # the Weather bus's low-pass: open, and under a roof
const FIELDS_CHORUS := 0.6  # the dawn chorus out in the open, against in the woods
const WIND_GAIN := 0.5  # times wind_strength (world.gd wind_now): still silent, a breeze -6 dB, blustery full
const WOODS_WIND := 0.45  # how much of the wind gets in under the trees
const BROOK_DB := 2.0
const BROOK_UNIT_M := 3.0  # the brook is at BROOK_DB this far from the water, quieter further off
const BROOK_MAX_M := 45.0
const CALLS := {"sheep": "sheep", "cow": "cow"}  # prop name prefix -> sound
const CALL_EVERY_S := {"sheep": Vector2(40.0, 150.0), "cow": Vector2(60.0, 180.0)}  # each animal, so a flock of
# eight sheep bleats about every 12 s
const CALL_DB := {"sheep": -3.0, "cow": -2.0}
const CALL_NIGHT := 0.25  # at night (22:00 to 05:00) only this share of the calls are made
const OWL_EVERY_S := Vector2(20.0, 60.0)
const OWL_DB := -4.0
const OWL_FROM_M := Vector2(18.0, 45.0)  # how far off an owl calls from
const SMOOTH := 1.5  # levels follow their targets at this rate (per second)

var world: Node3D  # world.gd: its sections, wind setting and time of day

var _beds := {}  # sound id -> AudioStreamPlayer (non-positional, looping)
var _gain := {}  # sound id -> current linear gain
var _brooks := {}  # stream name -> {"player": AudioStreamPlayer3D, "nodes": [stream_water nodes]}
var _calls := []  # [AudioStreamPlayer3D, seconds until its next call, kind (CALLS)]
var _owl: AudioStreamPlayer3D
var _owl_in := 0.0  # seconds until an owl may call
var _lowpass: AudioEffectLowPassFilter
var _shelter: Node  # shelter.gd


func _ready() -> void:
	_weather_bus()
	for id in LEVEL_DB:
		var s := SOUNDS.stream(id)
		if s == null:
			continue
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.volume_db = -80.0
		if id in WEATHER_BEDS and _lowpass != null:
			p.bus = "Weather"
		add_child(p)
		p.play(randf() * s.get_length())  # the loops start at different points
		_beds[id] = p
		_gain[id] = 0.0
	_find_brooks()
	_find_animals()
	var hoot := SOUNDS.stream("owl")
	if hoot != null:
		_owl = AudioStreamPlayer3D.new()
		_owl.stream = hoot
		_owl.volume_db = OWL_DB
		_owl.unit_size = 10.0
		_owl.max_distance = 120.0
		add_child(_owl)
		_owl_in = randf_range(3.0, OWL_EVERY_S.x)


## A bus for the weather's sounds, with a low-pass that dulls them under a roof.
func _weather_bus() -> void:
	var i := AudioServer.get_bus_index("Weather")
	if i < 0:
		i = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, "Weather")
		AudioServer.set_bus_send(i, "Master")
		var f := AudioEffectLowPassFilter.new()
		f.cutoff_hz = MUFFLE_HZ.x
		AudioServer.add_bus_effect(i, f)
	_lowpass = AudioServer.get_bus_effect(i, 0) as AudioEffectLowPassFilter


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
				p.volume_db = CALL_DB[prefix]
				p.unit_size = 4.0
				p.max_distance = 60.0
				p.position.y = 1.0
				prop.add_child(p)
				_calls.append([p, randf_range(2.0, CALL_EVERY_S[prefix].y), prefix])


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
	var now: Dictionary = DAYLIGHT.sound(world.hour)
	var wx: Dictionary = world.weather_now()  # rain quietens the birds and stills the crickets and owls
	var life: Dictionary = world.season_now.get("life", {})
	now["birds"] *= wx["birds"] * float(life.get("song", 1.0))
	now["chorus"] *= wx["birds"] * float(life.get("chorus", 1.0))
	var snow: float = world.snowing()
	now["crickets"] *= wx["crickets"] * (1.0 - snow)
	now["owls"] *= wx["crickets"] if snow < 0.5 else 1.0  # owls call on a still winter's night
	if _shelter == null or not is_instance_valid(_shelter):  # world._life is filled once all are made
		_shelter = null
		for n in world._life:
			if is_instance_valid(n) and n.has_method("rain_mix"):
				_shelter = n
	var mix: Dictionary = _shelter.rain_mix() if _shelter != null else {"rain": 1.0, "roof": 0.0, "leaves": 0.0,
			"drips": 0.0, "muffle": 0.0}
	var wind_k: float = _shelter.wind_factor() if _shelter != null else 1.0
	var target := {"crickets": crickets * now["crickets"],
			"wind": clampf(world.wind_now() * WIND_GAIN * wind_k, 0.0, 1.0) * lerpf(1.0, WOODS_WIND, woods),
			"rain": wx["rain"] * (1.0 - snow) * float(mix["rain"]),
			"rain_roof": mix["roof"], "rain_leaves": mix["leaves"], "drips": mix["drips"],
			"dawn_chorus": now["chorus"] * maxf(birds.get("birds_woods", 0.0),
					birds.get("birds_fields", 0.0) * FIELDS_CHORUS)}
	for id in ["birds_woods", "birds_fields"]:
		target[id] = birds.get(id, 0.0) * now["birds"]
	var k := clampf(SMOOTH * delta, 0.0, 1.0)
	for id in _beds:
		_gain[id] = lerpf(_gain[id], target.get(id, 0.0), k)
		_beds[id].volume_db = LEVEL_DB[id] + linear_to_db(maxf(_gain[id], 0.0001))
	if _beds.has("wind") and _shelter != null:
		_beds["wind"].pitch_scale = clampf(0.92 + 0.2 * (_shelter.gust - 1.0) + 0.04 * world.wind_now(), 0.85, 1.15)
	if _lowpass != null:
		_lowpass.cutoff_hz = lerpf(MUFFLE_HZ.x, MUFFLE_HZ.y, clampf(float(mix["muffle"]), 0.0, 1.0))

	for name in _brooks:
		var b: Dictionary = _brooks[name]
		b["player"].global_position = _nearest_on_stream(b["nodes"], at)

	_owl_in -= delta
	if _owl != null and _owl_in <= 0.0:
		_owl_in = randf_range(OWL_EVERY_S.x, OWL_EVERY_S.y)
		if randf() < now["owls"] and woods > 0.0 and not _owl.playing:
			_owl_call(at)

	for c in _calls:
		c[1] -= delta
		if c[1] <= 0.0:
			var night: bool = world.hour >= 22.0 or world.hour < 5.0
			if not night or randf() < CALL_NIGHT:
				c[0].pitch_scale = randf_range(0.9, 1.1)
				c[0].play()
			c[1] = randf_range(CALL_EVERY_S[c[2]].x, CALL_EVERY_S[c[2]].y)


## An owl calls from up in a tree somewhere round `at` (in whichever direction: you are in or near woods).
func _owl_call(at: Vector3) -> void:
	var a := randf() * TAU
	var d := randf_range(OWL_FROM_M.x, OWL_FROM_M.y)
	_owl.global_position = at + Vector3(cos(a) * d, randf_range(6.0, 10.0), sin(a) * d)
	_owl.pitch_scale = randf_range(0.94, 1.06)
	_owl.play()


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
