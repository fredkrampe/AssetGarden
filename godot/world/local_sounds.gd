extends Node
## Sounds that belong to a place, found from what the sections hold (no section lists its sounds):
##
## - SPOTS: a sound at each prop whose asset id starts with a given word, or at each building whose name has
##   one, at the hours it is heard (a midsummer's hours, laid over today's sunrise and sunset: daylight.gd
##   solar, so the rooster crows at dawn in winter too). A loop fades in and out over half an hour at the ends of its hours; a
##   call (a one-shot) plays now and then. One spot per sound per section (a stall and its awning are one
##   market).
## - The church bell, from beyond the village to the north-west (BELL_AT), strikes the hour from 07:00 to
##   21:00: once at one o'clock, twelve times at noon. Not when N hurries past the hour.
##
## Sounds with no file (supply sounds/<id>.ogg or .wav, sounds/README.md) are skipped.

const SOUNDS := preload("res://world/sounds.gd")
const DAYLIGHT := preload("res://world/daylight.gd")
# at: "prop:<asset id start>" or "building:<word in its name>". offset: from the prop, or from the middle of
# a building's front (its door side, +z), in their own frame. every: seconds between calls (a one-shot);
# without it the sound loops. unit / far: AudioStreamPlayer3D unit_size and max_distance (m).
const SPOTS := [
	{"at": "prop:fountain", "sound": "fountain", "hours": [0.0, 24.0], "offset": Vector3(0, 1.0, 0),
			"unit": 3.0, "far": 35.0, "db": -2.0},
	{"at": "prop:beehive", "sound": "bees", "hours": [9.0, 19.0], "offset": Vector3(0, 0.6, 0),
			"unit": 1.0, "far": 12.0, "db": -4.0},
	{"at": "prop:stall_market", "sound": "market", "hours": [8.0, 18.0], "offset": Vector3(0, 1.5, 0),
			"unit": 6.0, "far": 60.0, "db": 4.0},  # the recording is quiet
	{"at": "building:tavern", "sound": "tavern", "hours": [18.0, 24.5], "offset": Vector3(0, 1.5, 0.5),
			"unit": 4.0, "far": 35.0, "db": -7.0},
	{"at": "prop:anvil", "sound": "anvil", "hours": [8.0, 17.5], "every": [10.0, 30.0],
			"offset": Vector3(0, 1.0, 0), "unit": 4.0, "far": 70.0, "db": -3.0},
	{"at": "building:farmhouse", "sound": "dog", "hours": [7.0, 22.0], "every": [40.0, 120.0],
			"offset": Vector3(2.5, 0.5, 3.0), "unit": 5.0, "far": 90.0, "db": -7.0},
	{"at": "building:farmhouse", "sound": "rooster", "hours": [4.8, 7.0], "every": [25.0, 60.0],
			"offset": Vector3(-3.0, 1.0, 4.0), "unit": 10.0, "far": 150.0, "db": 0.0},
]
const FADE_H := 0.5
const SMOOTH := 1.5
const BELL_AT := Vector3(-180.0, 30.0, -240.0)
const BELL_DB := 0.0
const BELL_HOURS := Vector2i(7, 21)
const STRIKE_S := 2.6

var world: Node3D  # world.gd: its sections and the hour

var _spots := []  # {player, spec, gain, wait}
var _bell: AudioStreamPlayer3D
var _hour := -1  # the whole hour last seen
var _strikes := 0  # strikes still to come
var _strike_in := 0.0


func _ready() -> void:
	for grid in world._sections:
		var section: Node3D = world._sections[grid]
		for spec in SPOTS:
			var s := SOUNDS.stream(spec["sound"])
			var at: Variant = _find(section, spec)
			if s == null or at == null:
				continue
			var p := AudioStreamPlayer3D.new()
			p.stream = s
			p.unit_size = spec["unit"]
			p.max_distance = spec["far"]
			p.volume_db = -80.0 if not spec.has("every") else spec["db"]
			add_child(p)
			p.global_position = at
			if not spec.has("every"):
				p.play(randf() * s.get_length())
			_spots.append({"player": p, "spec": spec, "gain": 0.0,
					"wait": randf_range(2.0, spec["every"][1]) if spec.has("every") else 0.0})
	var strike := SOUNDS.stream("bell")
	if strike != null:
		_bell = AudioStreamPlayer3D.new()
		_bell.stream = strike
		_bell.max_polyphony = 4  # each stroke rings on under the next
		_bell.unit_size = 80.0
		_bell.max_distance = 0.0
		_bell.volume_db = BELL_DB
		add_child(_bell)
		_bell.global_position = BELL_AT
	_hour = floori(world.hour)


## Where in the world `spec` sounds in `section`, or null.
func _find(section: Node3D, spec: Dictionary) -> Variant:
	var kind_word: PackedStringArray = String(spec["at"]).split(":")
	var offset: Vector3 = spec["offset"]
	if kind_word[0] == "prop" and section.has_node("Props"):
		for prop in section.get_node("Props").get_children():
			if prop.scene_file_path.get_file().get_basename().begins_with(kind_word[1]):
				return prop.to_global(offset)
	elif kind_word[0] == "building" and section.has_node("Buildings"):
		for house in section.get_node("Buildings").get_children():
			if String(house.name).to_lower().contains(kind_word[1]) and "size" in house:
				return house.to_global(offset + Vector3(0, 0, house.size.z / 2.0))
	return null


func _process(delta: float) -> void:
	var h: float = DAYLIGHT.solar(world.hour)  # a midsummer's hour: the rooster crows at today's dawn
	var k := clampf(SMOOTH * delta, 0.0, 1.0)
	for spot in _spots:
		var spec: Dictionary = spot["spec"]
		var open := open_at(h, spec["hours"][0], spec["hours"][1])
		if spec.has("every"):
			spot["wait"] -= delta
			if spot["wait"] <= 0.0:
				spot["wait"] = randf_range(spec["every"][0], spec["every"][1])
				if open > 0.5 and not spot["player"].playing:
					spot["player"].pitch_scale = randf_range(0.96, 1.04)
					spot["player"].play()
		else:
			spot["gain"] = lerpf(spot["gain"], open, k)
			spot["player"].volume_db = spec["db"] + linear_to_db(maxf(spot["gain"], 0.0001))
	_ring(delta)


func _ring(delta: float) -> void:
	if _bell == null:
		return
	var now := floori(world.hour)
	if now != _hour:
		_hour = now
		if world._hurry_to < 0.0 and now >= BELL_HOURS.x and now <= BELL_HOURS.y:
			_strikes = (now - 1) % 12 + 1
			_strike_in = 0.0
	if _strikes > 0:
		_strike_in -= delta
		if _strike_in <= 0.0:
			_bell.play()
			_strikes -= 1
			_strike_in = STRIKE_S


## 0-1: how far into its hours `from`-`to` (to may pass midnight, above 24) the hour `h` is, rising and
## falling over FADE_H at either end.
static func open_at(h: float, from: float, to: float) -> float:
	if to - from >= 24.0:
		return 1.0
	var best := 0.0
	for x in [h, h + 24.0]:
		best = maxf(best, clampf((x - from) / FADE_H, 0.0, 1.0) * clampf((to - x) / FADE_H, 0.0, 1.0))
	return best
