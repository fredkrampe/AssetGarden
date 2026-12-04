extends Node
## The walker's footsteps (walker.gd calls step() at each footfall and land() after a fall or jump). Each
## step sounds of what is underfoot, worked out from the world:
##
## 1. A prop being stood on (what a short ray down from the feet hits belongs to one): wood or stone by its
##    id. Before water, so a stepping stone in a brook or the jetty over a lake sound of themselves.
## 2. Water: the depth at the foot, in a lake or a stream. Shallow splashes, deeper wades.
## 3. The topmost road patch under the foot: dirt or cobbles (a stream's bed is dirt; a grass path is grass).
## 4. Otherwise the section's own ground: leaves in woods, grass elsewhere.
##
## While the ground is wet (world.gd wet, after rain: it dries slowly) a soft wet squelch (step_wet) is laid
## under each step on land, louder the wetter; water already sounds of itself.
##
## The sounds: sounds.gd variants() of step_<surface>; footsteps are heard as your own, not placed in 3D.
## In snow each step also leaves a boot print (tracks.gd boot).

const SOUNDS := preload("res://world/sounds.gd")
const SURFACES := ["grass", "dirt", "stone", "leaves", "wood", "splash", "wade"]
const VOLUME := 0.6  # all footsteps against the rest of the world's sound (1 = as LEVEL_DB says)
const LEVEL_DB := {"grass": -14.0, "dirt": -14.0, "stone": -15.0, "leaves": -13.0, "wood": -13.0,
		"splash": -11.0, "wade": -10.0}  # each surface against the others
const WET_DB := -13.0  # the wet layer on soaked ground, before WET_BY
const WET_BY := {"grass": 0.8, "dirt": 1.0, "stone": 0.7, "leaves": 0.9, "wood": 0.5}  # how wet each sounds
const WADE_DEPTH_M := 0.35  # deeper water than this is waded (a lake), shallower splashed (a brook: 0.3 m)
const WET_M := 0.02  # water at least this deep counts
const PATCH_KINDS := {0: "grass", 1: "stone", 2: "dirt", 3: "leaves"}  # surface_patch.gd Kind
const PROP_SURFACES := {"hedge": "leaves", "hay": "grass", "jetty": "wood", "boat": "wood", "bench": "wood",
		"table": "wood", "cart": "wood", "crate": "wood", "barrel": "wood", "log": "wood", "stump": "wood",
		"ladder": "wood", "wheelbarrow": "wood", "chest": "wood", "rack": "wood", "stall": "wood",
		"gate": "wood", "fence_rail": "wood"}  # a prop underfoot whose id has one of these; any other is stone
const TILE_M := 48.0

var world: Node3D   # world.gd: sections, lakes
var walker: CharacterBody3D

var _player: AudioStreamPlayer
var _wet_player: AudioStreamPlayer
var _sounds := {}  # surface -> AudioStreamRandomizer
var _lakes := []   # [rect (x0, z0, x1, z1), level]


func _ready() -> void:
	for s in SURFACES:
		var v := SOUNDS.variants("step_" + s)
		if v != null:
			_sounds[s] = v
	_player = AudioStreamPlayer.new()
	_player.max_polyphony = 3  # a step's tail may still ring as the next begins
	add_child(_player)
	_wet_player = AudioStreamPlayer.new()
	_wet_player.max_polyphony = 3
	var wet := SOUNDS.variants("step_wet")
	if wet != null:
		_wet_player.stream = wet
	add_child(_wet_player)
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://world/world.json"))
	if data is Dictionary:
		for lake in data.get("lakes", []):
			_lakes.append([lake["rect"], float(lake["level"])])


## A footfall; `speed` (m/s) makes it louder when hurrying.
func step(speed: float) -> void:
	_play(surface(walker.global_position), clampf(remap(speed, 1.0, 7.0, -3.0, 3.0), -4.0, 3.0))
	var tracks: Node3D = world.tracks  # a boot print in the snow (tracks.gd)
	if tracks != null and is_instance_valid(tracks):
		var v := walker.velocity
		var yaw := atan2(-v.x, -v.z) if Vector2(v.x, v.z).length() > 0.2 else walker.global_rotation.y
		tracks.boot(walker.global_position, yaw)


## Coming down after a jump or a fall: a heavier step.
func land() -> void:
	_play(surface(walker.global_position), 4.0)


func _play(s: String, extra_db: float) -> void:
	if not _sounds.has(s):
		return
	_player.stream = _sounds[s]
	_player.volume_db = LEVEL_DB[s] + extra_db + linear_to_db(VOLUME)
	_player.play()
	var wet: float = world.wet * WET_BY.get(s, 0.0)
	if wet > 0.02 and _wet_player.stream != null:
		_wet_player.volume_db = WET_DB + extra_db + linear_to_db(VOLUME * wet)
		_wet_player.play()


## What the foot at `at` (world frame) comes down on: one of SURFACES.
func surface(at: Vector3) -> String:
	var prop := _prop_under(at)
	if prop != "":
		for word in PROP_SURFACES:
			if prop.contains(word):
				return PROP_SURFACES[word]
		return "stone"
	var depth := _water_depth(at)
	if depth >= WET_M:
		return "wade" if depth >= WADE_DEPTH_M else "splash"
	var section: Node3D = world._sections.get(Vector2i(roundi(at.x / TILE_M), roundi(-at.z / TILE_M)))
	if section == null:
		return "grass"
	return _ground(section, at)


func _water_depth(at: Vector3) -> float:
	var depth := 0.0
	for lake in _lakes:
		var r: Array = lake[0]
		if at.x > r[0] and at.x < r[2] and at.z > r[1] and at.z < r[3]:
			depth = maxf(depth, lake[1] - at.y)
	var section: Node3D = world._sections.get(Vector2i(roundi(at.x / TILE_M), roundi(-at.z / TILE_M)))
	if section != null and section.has_node("Streams"):
		for stream in section.get_node("Streams").get_children():
			var pts: PackedVector3Array = stream.points
			var local: Vector3 = stream.to_local(at)
			for i in pts.size() - 1:
				var p := Geometry3D.get_closest_point_to_segment(Vector3(local.x, 0, local.z),
						Vector3(pts[i].x, 0, pts[i].z), Vector3(pts[i + 1].x, 0, pts[i + 1].z))
				if p.distance_to(Vector3(local.x, 0, local.z)) < stream.half_width:
					var t := 0.0 if pts[i].distance_to(pts[i + 1]) < 0.001 else \
							Vector2(p.x - pts[i].x, p.z - pts[i].z).length() / Vector2(pts[i + 1].x - pts[i].x, pts[i + 1].z - pts[i].z).length()
					depth = maxf(depth, lerpf(pts[i].y, pts[i + 1].y, t) - local.y)
	return depth


## The id of the prop right under the foot at `at` (the asset instance under a section's Props or
## Boundaries that a short ray down hits first), or "" over the ground or water.
func _prop_under(at: Vector3) -> String:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.3, 0), at - Vector3(0, 0.3, 0))
	ray.exclude = [walker.get_rid()]
	var hit := walker.get_world_3d().direct_space_state.intersect_ray(ray)
	var n := hit.get("collider") as Node
	while n != null and n.get_parent() != null:
		var parent := n.get_parent()
		if parent.name == "Props" or parent.name == "Boundaries":
			# its asset id, from the GLB it was made from (boundary pieces are named after their line)
			return n.scene_file_path.get_file().get_basename() if n.scene_file_path != "" else String(n.name)
		n = parent
	return ""


func _ground(section: Node3D, at: Vector3) -> String:
	var best := ""
	var best_layer := -1
	if section.has_node("Ground"):
		for patch in section.get_node("Ground").get_children():
			if not ("size" in patch and "kind" in patch and "layer" in patch):
				continue
			var local: Vector3 = patch.to_local(at)
			if absf(local.x) <= patch.size.x / 2.0 and absf(local.z) <= patch.size.y / 2.0 and patch.layer > best_layer:
				best_layer = patch.layer
				best = PATCH_KINDS.get(int(patch.kind), "grass")
	return best if best != "" else "grass"
