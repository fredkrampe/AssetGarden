extends Node3D
## Tracks in the snow (made with the sections' other life, world.gd _add_life, which keeps it as world.tracks):
## while snow lies, the animals leave prints where they go and so do you, and old trails cross the snow round
## you, showing where animals went before you came.
##
## - The wildlife calls walk() as it moves (critters.gd, beasts.gd): each kind leaves its own pattern every
##   stride (KINDS): a rabbit's four prints, two long hind feet ahead of two small fore feet; a squirrel's
##   smaller four; a fox's neat single line; a deer's cloven slots; a bird's three-toed arrows.
## - Your own boots, one print each step (footsteps.gd calls boot()).
## - Old trails (TRAILS): a line of one kind's prints across open ground 15-45 m from you, wandering a little,
##   fainter than fresh ones (made a while ago), more of them the deeper the snow; they are laid out of sight,
##   mostly ahead of you, and dropped from the count once you are far from them.
##
## Every print is one instance of a MultiMesh (tracks.gdshader: a soft blue-grey dent of the print's shape),
## CAP of them, the oldest reused first. A print fades over FADE_S, faster while snow falls (it fills them in),
## and all of them go with the snow (they show only where snow_cover is deep enough).

const SHADER := preload("res://world/tracks.gdshader")
const CAP := 1800
const FADE_S := 900.0  # a fresh print fades away over this long...
const FILL := 6.0  # ...this many times faster in falling snow
const SNOW_MIN := 0.12  # no prints are made below this much snow lying
const UP_M := 0.03  # a print sits this far above the ground (not to fight it on gentle slopes)
const SIZE := 1.5  # prints are drawn this much bigger than life (and their spacing with them), to be seen
## Each kind: how far it goes between one group of prints and the next (m), and the group: prints in the
## animal's own frame (x right, z back), each [x, z, width, length, shape]. Shapes (tracks.gdshader): 0 a pad,
## 1 a cloven slot, 2 a boot, 3 a bird's foot. A group with "alt" is mirrored every other stride (left, right).
const KINDS := {
	"rabbit": {"stride": 0.9, "prints": [[-0.05, -0.1, 0.045, 0.12, 0], [0.05, -0.1, 0.045, 0.12, 0],
			[0.0, 0.08, 0.035, 0.045, 0], [0.01, 0.17, 0.035, 0.045, 0]]},
	"squirrel": {"stride": 0.5, "prints": [[-0.035, -0.06, 0.03, 0.05, 0], [0.035, -0.06, 0.03, 0.05, 0],
			[-0.02, 0.06, 0.022, 0.028, 0], [0.02, 0.06, 0.022, 0.028, 0]]},
	"fox": {"stride": 0.33, "alt": true, "prints": [[0.025, 0.0, 0.045, 0.055, 0]]},
	"deer": {"stride": 0.45, "alt": true, "prints": [[0.07, 0.0, 0.05, 0.07, 1]]},
	"bird": {"stride": 0.11, "alt": true, "prints": [[0.025, 0.0, 0.05, 0.055, 3]]},
	"boot": {"stride": 0.0, "alt": true, "prints": [[0.12, 0.0, 0.1, 0.28, 2]]}}
## The old trails round you: how many at most (in deep snow), and how often each kind is the one laid.
const TRAILS := 7
const TRAIL_KINDS := {"rabbit": 0.38, "fox": 0.25, "deer": 0.15, "bird": 0.22}
const TRAIL_M := Vector2(15.0, 45.0)  # laid this far from you...
const TRAIL_AHEAD := 0.7  # ...most of them ahead
const TRAIL_LOST_M := 110.0  # one this far off no longer counts
const TRAIL_STEPS := Vector2i(10, 26)  # strides in a trail
const EVERY_S := 1.5

var world: Node3D  # world.gd: set before adding to the tree

var _mm: MultiMesh
var _age := PackedFloat32Array()  # seconds since laid, per print (as if: old trails start part faded)
var _strength := PackedFloat32Array()  # how deep it was made, 0-1
var _next := 0
var _used := 0
var _trails := []  # where each old trail lies (its middle)
var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _fade_wait := 0.0
var _boot_side := 1.0
var _filled := false  # the old trails round you have been laid (all at once, the first time snow is found)


func _ready() -> void:
	if world.clock_runs:
		_rng.randomize()
	else:
		_rng.seed = 23
	var quad := PlaneMesh.new()  # 1 x 1 in x, z; UV.y 0 at its front (-z)
	quad.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	quad.material = mat
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = quad
	_mm.instance_count = CAP
	_mm.visible_instance_count = 0
	_age.resize(CAP)
	_strength.resize(CAP)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))
	add_child(mi)


func _process(delta: float) -> void:
	var snow := _snow()
	_fade_wait -= delta
	if _fade_wait <= 0.0 and _used > 0:
		var step := EVERY_S - _fade_wait
		_fade_wait = EVERY_S
		var falling: float = world.snowing() * float(world.weather_now()["rain"])
		var aged := step * (1.0 + FILL * falling)
		for i in _used:
			_age[i] += aged
			_mm.set_instance_custom_data(i, Color(_alpha(i), _mm.get_instance_custom_data(i).g, 0.0, 0.0))
	_wait -= delta
	if _wait > 0.0 and _filled:
		return
	_wait = EVERY_S
	if snow < SNOW_MIN:
		_trails.clear()
		_filled = false
		return
	var cam := _camera_pos()
	_trails = _trails.filter(func(at: Vector3) -> bool: return _flat(at, cam) < TRAIL_LOST_M)
	var want := roundi(TRAILS * smoothstep(SNOW_MIN, 0.7, snow))
	for k in (want if not _filled else 1):  # the first time all at once: you come upon them already made
		if _trails.size() < want:
			_lay_trail(cam)
	_filled = true


## An animal of `kind` (KINDS) at `at` (on the ground), facing `yaw` (forward is -z turned by it), moving:
## leaves its prints each stride. `c` is the animal's own dictionary, where its last prints are kept.
func walk(c: Dictionary, kind: String, at: Vector3, yaw: float) -> void:
	var last: Vector3 = c.get("_tracks_at", Vector3.INF)
	var d := _flat(last, at) if last != Vector3.INF else INF
	if d > 6.0:  # first seen, or it jumped (came into being somewhere else): start afresh
		c["_tracks_at"] = at
		return
	var k: Dictionary = KINDS[kind]
	if d < float(k["stride"]):
		return
	c["_tracks_at"] = at
	if _snow() < SNOW_MIN:
		return
	var side: float = c.get("_tracks_side", 1.0)
	c["_tracks_side"] = -side
	_group(kind, at, yaw, side, 1.0, 0.0)


## One of your footsteps at `at` (the walker's feet), facing `yaw`.
func boot(at: Vector3, yaw: float) -> void:
	if _snow() < SNOW_MIN:
		return
	var g := _ground(at.x, at.z, at.y + 0.5)
	if g == Vector3.INF:
		return
	_boot_side = -_boot_side
	_group("boot", g, yaw, _boot_side, 1.0, 0.0)


func _group(kind: String, at: Vector3, yaw: float, side: float, strength: float, age: float) -> void:
	var k: Dictionary = KINDS[kind]
	var turn := Basis(Vector3.UP, yaw)
	var mirror: float = side if k.get("alt", false) else 1.0
	for p in k["prints"]:
		var off := turn * Vector3(float(p[0]) * mirror, 0.0, float(p[1])) * SIZE
		var basis := turn * Basis.from_scale(Vector3(float(p[2]) * SIZE, 1.0, float(p[3]) * SIZE))
		if int(p[4]) == 3:  # a bird's foot turns out a little
			basis = Basis(Vector3.UP, 0.25 * mirror) * basis
		_add(Transform3D(basis, at + off + Vector3.UP * UP_M), int(p[4]), strength, age)


func _add(t: Transform3D, shape: int, strength: float, age: float) -> void:
	var i := _next
	_next = (_next + 1) % CAP
	_used = maxi(_used, i + 1)
	_mm.visible_instance_count = _used
	_age[i] = age
	_strength[i] = strength
	_mm.set_instance_transform(i, t)
	_mm.set_instance_custom_data(i, Color(_alpha(i), float(shape), 0.0, 0.0))


func _alpha(i: int) -> float:
	return _strength[i] * clampf(1.0 - _age[i] / FADE_S, 0.0, 1.0)


## A trail made a while ago: one kind's prints in a wandering line over open ground, out of sight of you.
func _lay_trail(cam: Vector3) -> void:
	var fwd := _camera_fwd()
	for k in 6:
		var a := atan2(fwd.z, fwd.x) + (_rng.randf_range(-1.0, 1.0) if _rng.randf() < TRAIL_AHEAD else _rng.randf() * TAU)
		var r := _rng.randf_range(TRAIL_M.x, TRAIL_M.y)
		var mid := _ground(cam.x + cos(a) * r, cam.z + sin(a) * r, cam.y)
		if mid == Vector3.INF:
			continue
		var kind := _pick_kind()
		var stride: float = KINDS[kind]["stride"]
		var steps := _rng.randi_range(TRAIL_STEPS.x, TRAIL_STEPS.y) * (3 if kind == "bird" else 1)
		var yaw := _rng.randf() * TAU
		var strength := _rng.randf_range(0.45, 0.9)
		var age := _rng.randf_range(0.0, 0.4) * FADE_S
		var at := mid - Vector3(-sin(yaw), 0.0, -cos(yaw)) * stride * steps * 0.5  # it passes through `mid`
		var side := 1.0
		var laid := 0
		for s in steps:
			yaw += _rng.randf_range(-0.12, 0.12)
			at += Vector3(-sin(yaw), 0.0, -cos(yaw)) * stride
			var g := _ground(at.x, at.z, mid.y)
			if g == Vector3.INF or absf(g.y - at.y) > 0.5 and s > 0:
				if laid > 0:
					break  # into a hedge, a wall or water: the trail ends there
				at = Vector3(at.x, g.y if g != Vector3.INF else at.y, at.z)
				continue
			at = g
			side = -side
			_group(kind, at, yaw, side, strength, age)
			laid += 1
		if laid > 3:
			_trails.append(mid)
			return


func _pick_kind() -> String:
	var r := _rng.randf()
	for kind in TRAIL_KINDS:
		r -= TRAIL_KINDS[kind]
		if r <= 0.0:
			return kind
	return "rabbit"


## How much snow lies now (world.gd season_now "snow_now").
func _snow() -> float:
	return float(world.season_now.get("snow_now", 0.0))


## Open, near-level ground at (x, z): a section's floor, not under water; Vector3.INF if there is none.
func _ground(x: float, z: float, near_y: float) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(x, near_y + 30.0, z), Vector3(x, near_y - 60.0, z))
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit["normal"].y < 0.9 or hit["collider"].name != "Floor":
		return Vector3.INF
	var p: Vector3 = hit["position"]
	for lake in world.lakes:
		var r: Array = lake["rect"]
		if p.x > r[0] and p.x < r[2] and p.z > r[1] and p.z < r[3] and p.y < float(lake["level"]) + 0.08:
			return Vector3.INF
	return p


func _camera_pos() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return camera.global_position if camera != null else Vector3.ZERO


func _camera_fwd() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var f := -camera.global_basis.z if camera != null else Vector3(0, 0, -1)
	f.y = 0.0
	return f.normalized() if f.length() > 0.001 else Vector3(0, 0, -1)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
