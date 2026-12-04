extends Node3D
## The birds and bats you see (the birds you hear are ambience.gd's), each kind a MultiMesh of flat
## silhouettes beating their wings (birds.gdshader), moved here every frame round the camera:
##
## - Flocks of rooks crossing over the land by day (FLOCK_H), a few birds loosely together or one alone,
##   flapping and gliding by turns, coming every FLOCK_EVERY_S or so. Most cross the way you are looking, a
##   little way ahead (AHEAD_M), so you see them go over; the rest come from anywhere.
## - Small birds by day (SMALL_H), flitting from perch to perch round you: in the trees, on hedges, bushes,
##   fences, walls, gates and stumps (PERCHES). Each sits a few seconds with its wings folded, then flies in
##   a bounding flight to another perch near you. Out in the open, with nothing to perch on, there are none.
##   Come within FLUSH_M of one and it flies off, fast, to a perch further from you.
## - Flocks of pigeons feeding on the ground by day (GROUND_FLOCKS, on the cobbles and the dirt roads and
##   paths), hopping and pecking; walk up within GROUND_FLUSH_M and they scatter up to perches round about,
##   and settle somewhere else ahead of you a while later.
## - Swallows skimming low over a lake in the morning and evening (SWALLOW_H), looping and swooping just over
##   the water, beating their wings in bursts.
## - Bats at dusk and before first light (BAT_H), fluttering in erratic loops a little way off, over the
##   roofs.
##
## - Skeins of geese going over high up in autumn (and a few in winter and early spring: seasons.gd life
##   "geese"), in a ragged V, wings beating steadily, honking (sounds/geese) as they pass.
## - Flocks of redwings from late autumn through the winter (life "redwing"): a loose, fast flock of small
##   thrushes flying low over the fields and hedges, calling thinly (sounds/redwing).
## - In winter, when most small birds have gone quiet, many of those perching round you are robins (life
##   "robin"), with an orange breast.
##
## How many are out follows the weather (weather.gd "birds", and "crickets" for the bats): none in rain, fewer
## in fog or under a grey sky; and the time of year (seasons.gd life): swallows from mid-spring to early autumn,
## bats asleep through the winter. The hours (FLOCK_H, SMALL_H...) are a midsummer's day's, laid over today's
## sunrise and sunset (daylight.gd solar). With the clock stopped (screenshots, benches) they are seeded, so
## the same.

const SHADER := preload("res://world/birds.gdshader")
const DAYLIGHT := preload("res://world/daylight.gd")
const SOUNDS := preload("res://world/sounds.gd")
const FLOCK_H := Vector2(5.5, 20.5)  # by day, between these hours
const FLOCK_EVERY_S := Vector2(10.0, 28.0)  # a flock comes after this long (in fair weather)
const FLOCK_CAP := 16  # birds in the sky at once
const FLOCK_SPEED := Vector2(9.0, 13.0)  # m/s
const FLOCK_UP_M := Vector2(12.0, 30.0)  # how high over the camera they cross
const FLOCK_FROM_M := 150.0  # where a flock comes from and goes to, from where it crosses
const AHEAD := 0.75  # this share of the flocks cross ahead of you...
const AHEAD_M := Vector2(25.0, 65.0)  # ...this far ahead, across the view (within 40 degrees of square on)
const SMALL_H := Vector2(5.2, 20.6)
const SMALL := 8  # small birds round about
const SMALL_NEAR_M := Vector2(5.0, 28.0)  # they fly to perches this far from you...
const SMALL_HOP_M := 22.0  # ...and no further than this from where they sit
const SMALL_LOST_M := 40.0  # one left this far off moves to a perch ahead of you...
const SMALL_COME_M := Vector2(20.0, 32.0)  # ...this far ahead, too far off to be seen appearing
const SMALL_AHEAD := 0.7  # this share of their flights are to perches ahead of you
const SMALL_SPEED := 7.0  # m/s
const SMALL_SIT_S := Vector2(1.5, 7.0)
const FLUSH_M := 4.5  # a small bird sitting this close to you flies off...
const FLEE_M := Vector2(10.0, 26.0)  # ...to a perch this far from you, on its side of you...
const FLEE_SPEED := 10.0  # ...at this speed (m/s)
const GROUND_FLOCKS := 2
const GROUND_BIRDS := 6  # in each
const GROUND_SPREAD_M := 1.6  # how far they spread about where they feed
const GROUND_FLUSH_M := 7.0  # you come this close and they scatter
const GROUND_STAY_S := Vector2(15.0, 35.0)  # then sit on their perches this long before feeding again...
const GROUND_COME_M := Vector2(18.0, 32.0)  # ...somewhere this far ahead of you (out of sight of where they were)
const GROUND_LOST_M := 45.0  # a flock left this far behind feeds again ahead of you
const GROUND_KINDS := [1, 2]  # surface_patch.gd Kind they feed on: cobbles, dirt
const PERCHES := {"tree": "tree", "bush": "leafy", "shrub": "leafy", "hedge": "leafy", "fence": "top", "wall": "top",
		"gate": "top", "stump": "top", "scarecrow": "post", "sign": "post", "boulder": "top", "lamp": "post",
		"stall": "top", "fountain": "top", "well": "top", "bench": "top", "trough": "top", "cart": "top"}  # a word in the prop id -> where on it (and the houses' roof ridges)
const PERCH_CELL_M := 16.0
const SURFACE_TRIES := 32  # rays down onto an asset, looking for spots to perch on
const SPOTS_CACHE := "user://bird_perches.json"  # the spots found on each asset (_asset_spots)
const SPOTS_VERSION := 1  # bump when the way spots are found changes
const SURFACE_FROM := 0.35  # a perch is at least this share of the way up its prop (not its base or the ground)
const SIT_M := 0.01  # how far above what it sits on a small bird's middle is (its belly just touching)
const GROUND_SIT_M := 0.022  # the same for a pigeon
const PERCHES_PER_PROP := {"tree": 4, "top": 2, "post": 1, "roof": 3}
## Geese and redwings fly over as the rooks do, each kind with its own: how often one comes (s, if the season
## has them all), how many in it, how high over the camera (m), how fast (m/s), how far apart (m), how many
## of them may be in the sky at once, and its call's level (dB).
const SKEINS := {
	"geese": {"every": Vector2(45.0, 120.0), "count": Vector2i(7, 15), "up": Vector2(35.0, 60.0),
			"speed": Vector2(13.0, 16.0), "gap": 2.6, "cap": 24, "db": -2.0},
	"redwing": {"every": Vector2(14.0, 36.0), "count": Vector2i(8, 18), "up": Vector2(4.0, 11.0),
			"speed": Vector2(9.0, 12.0), "gap": 3.0, "cap": 30, "db": -10.0}}
const ROBIN := Color(1.0, 1.0, 1.0, 0.0)  # a small bird's instance colour: alpha 0 draws a robin (birds.gdshader)
const SWALLOW_H := [Vector2(6.5, 9.5), Vector2(16.5, 20.9)]
const SWALLOWS := 7
const BAT_H := [Vector2(20.3, 23.5), Vector2(3.5, 4.9)]
const BATS := 5
const RAMP_H := 0.4  # they come and go over this long at either end of their hours
const RECOUNT_S := 0.5  # how often the weather and the hour are looked at again

var world: Node3D  # world.gd: hour, weather_now(), clock_runs
var lakes := []  # world.json "lakes"

var _rng := RandomNumberGenerator.new()
var _rooks: MultiMesh
var _skein_mm := {}  # "geese", "redwing" -> MultiMesh
var _skeins := []  # {kind, pos, vel, birds: [{off, phase}], left, call: AudioStreamPlayer3D}
var _skein_wait := {}  # kind -> seconds till the next may come
var _skein_f := {}  # kind -> how many are about now (0-1)
var _robin_n := 0  # the first this many small birds are robins
var _swallows: MultiMesh
var _bats: MultiMesh
var _small: MultiMesh
var _perches := PackedVector3Array()
var _spot_cache := {}  # asset scene path -> [its file's time, spots in its frame] (_asset_spots)
var _spot_cache_dirty := false
var _perch_cells := {}  # Vector2i (PERCH_CELL_M) -> PackedVector3Array: the perches in it, so a search looks near by
var _smalls := []  # per small bird: {at, from, to, t (-1 sitting, else 0-1 along its flight), sit, yaw, phase, placed, wait, shown}
var _small_f := 0.0
var _ground: MultiMesh
var _spots := {}  # cells (PERCH_CELL_M) of feeding spots on the ground: Vector3 (x, 0, z; the height is found when used)
var _flocks_g := []  # per ground flock: {spot, flushed, stay, birds: [{at, from, to, t, speed, yaw, phase, wait, off, hop, peck, gone}]}
var _ground_n := 0  # ground flocks out
var _flocks := []  # {pos, vel, birds: [{off, phase}]}
var _flock_wait := 0.0
var _swallow_ps := []  # per swallow: [radius share, turn speed, phase, swoop phases...]
var _bat_ps := []
var _bat_home := Vector3.ZERO  # lags behind the camera, so the bats stay round about
var _lakes := []  # [centre (x, level, z), half size (x, z)]
var _recount := 0.0
var _flock_f := 0.0  # how many of each are out (0-1): the hour and the weather
var _swallow_f := 0.0
var _bat_f := 0.0
var _t := 0.0
var _prev := {}  # swallow index -> its last position, to face where it flies


func _ready() -> void:
	if not world.clock_runs:
		_rng.seed = 7
	else:
		_rng.randomize()
	_rooks = _multimesh(_bird_mesh(0.95, 0.24, 0.05, 0.42, 0.16, 0.0), FLOCK_CAP, Color(0.05, 0.05, 0.06), 3.2, 0.9)
	_swallows = _multimesh(_bird_mesh(0.33, 0.07, 0.07, 0.16, 0.09, 0.05), SWALLOWS, Color(0.05, 0.06, 0.11), 7.0, 1.1)
	_bats = _multimesh(_bird_mesh(0.32, 0.12, -0.01, 0.09, 0.0, 0.0), BATS, Color(0.08, 0.06, 0.05), 9.0, 1.3)
	_small = _multimesh(_bird_mesh(0.24, 0.07, 0.03, 0.13, 0.06, 0.0), SMALL, Color(0.2, 0.14, 0.09), 13.0, 1.2, true)
	for i in SMALL:
		_small.set_instance_color(i, Color.WHITE)
	_skein_mm["geese"] = _multimesh(_bird_mesh(1.6, 0.34, 0.12, 0.85, 0.2, 0.0), SKEINS["geese"]["cap"],
			Color(0.13, 0.12, 0.11), 2.6, 0.55)
	_skein_mm["redwing"] = _multimesh(_bird_mesh(0.34, 0.09, 0.04, 0.2, 0.08, 0.0), SKEINS["redwing"]["cap"],
			Color(0.22, 0.17, 0.12), 11.0, 1.1)
	for kind in SKEINS:
		_skein_wait[kind] = _rng.randf_range(5.0, SKEINS[kind]["every"].x)
		_skein_f[kind] = 0.0
	_ground = _multimesh(_bird_mesh(0.55, 0.13, 0.06, 0.28, 0.1, 0.0), GROUND_FLOCKS * GROUND_BIRDS,
			Color(0.27, 0.28, 0.32), 7.0, 1.0)
	_find_spots()
	for f in GROUND_FLOCKS:
		var birds := []
		for k in GROUND_BIRDS:
			birds.append({"at": Vector3.ZERO, "from": Vector3.ZERO, "to": Vector3.ZERO, "t": -1.0, "speed": FLEE_SPEED,
					"yaw": _rng.randf() * TAU, "phase": _rng.randf(), "wait": 0.0, "off": Vector2.ZERO,
					"hop": _rng.randf_range(0.0, 2.0), "peck": _rng.randf() * TAU, "gone": false})
		_flocks_g.append({"spot": Vector3.INF, "flushed": false, "stay": 0.0, "birds": birds})
	_load_spot_cache()
	_find_perches()
	_save_spot_cache()
	for p in _perches:
		_add_to_cells(_perch_cells, p)
	for i in SMALL:
		_smalls.append({"at": Vector3.ZERO, "from": Vector3.ZERO, "to": Vector3.ZERO, "t": -1.0, "sit": 0.0,
				"yaw": _rng.randf() * TAU, "phase": _rng.randf(), "placed": false, "wait": 0.0, "shown": false, "speed": SMALL_SPEED})
	for lake in lakes:
		var r: Array = lake["rect"]
		_lakes.append([Vector3((r[0] + r[2]) / 2.0, float(lake["level"]), (r[1] + r[3]) / 2.0),
				Vector2((r[2] - r[0]) / 2.0, (r[3] - r[1]) / 2.0)])
	for i in SWALLOWS:
		_swallow_ps.append([_rng.randf_range(0.3, 0.8), _rng.randf_range(0.28, 0.45) * (1 if _rng.randf() < 0.5 else -1),
				_rng.randf() * TAU, _rng.randf() * TAU, _rng.randf() * TAU, _rng.randf() * TAU, _rng.randf()])
	for i in BATS:
		_bat_ps.append([_rng.randf() * TAU, _rng.randf_range(7.0, 18.0), _rng.randf_range(0.5, 0.9),
				_rng.randf_range(4.0, 7.0), _rng.randf() * TAU, _rng.randf_range(6.0, 11.0), _rng.randf()])
	_flock_wait = _rng.randf_range(4.0, 20.0)
	_recount_now()
	if not world.clock_runs and _flock_f > 0.0:  # a screenshot shows one already on its way over
		_spawn_flock(_camera_pos(), 0.4)
	for kind in SKEINS:
		if not world.clock_runs and _skein_f[kind] > 0.5:
			_spawn_skein(kind, _camera_pos(), 0.45)


func _process(delta: float) -> void:
	_t += delta
	_recount -= delta
	if _recount <= 0.0:
		_recount = RECOUNT_S
		_recount_now()
	var cam := _camera_pos()
	_update_flocks(cam, delta)
	_update_skeins(cam, delta)
	_update_swallows(cam)
	_update_bats(cam, delta)
	_update_small(cam, delta)
	_update_ground(cam, delta)


func _camera_pos() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return camera.global_position if camera != null else Vector3.ZERO


## Which way the camera looks, on the ground.
func _camera_fwd() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var f := -camera.global_basis.z if camera != null else Vector3(0, 0, -1)
	f.y = 0.0
	return f.normalized() if f.length() > 0.001 else Vector3(0, 0, -1)


func _recount_now() -> void:
	var w: Dictionary = world.weather_now()
	var h := DAYLIGHT.solar(world.hour)  # the hour of a midsummer's day that looks like now
	var life: Dictionary = world.season_now.get("life", {})
	_flock_f = _window(h, FLOCK_H) * w["birds"]
	_swallow_f = maxf(_window(h, SWALLOW_H[0]), _window(h, SWALLOW_H[1])) * w["birds"] * life.get("swallow", 1.0)
	_bat_f = maxf(_window(h, BAT_H[0]), _window(h, BAT_H[1])) * w["crickets"] * life.get("bat", 1.0)
	for kind in SKEINS:
		_skein_f[kind] = _window(h, FLOCK_H) * w["birds"] * life.get(kind, 0.0)
	_swallows.visible_instance_count = roundi(SWALLOWS * _swallow_f) if not _lakes.is_empty() else 0
	_bats.visible_instance_count = roundi(BATS * _bat_f)
	_small_f = _window(h, SMALL_H) * w["birds"]
	_small.visible_instance_count = roundi(SMALL * _small_f) if not _perches.is_empty() else 0
	var robins := roundi(_small.visible_instance_count * float(life.get("robin", 0.0)))
	if robins != _robin_n:
		_robin_n = robins
		for i in SMALL:
			_small.set_instance_color(i, ROBIN if i < robins else Color.WHITE)
	var n := roundi(GROUND_FLOCKS * _small_f) if not _spots.is_empty() else 0
	if n != _ground_n:
		for f in range(_ground_n, n):  # newly out: feeding somewhere ahead
			_flocks_g[f]["spot"] = Vector3.INF
		_ground_n = n
		_ground.visible_instance_count = n * GROUND_BIRDS


## What is out to be seen now, for the field guide (field_guide.gd): [kind, where] for each bird on show.
func sightings() -> Array:
	var out := []
	for pair in [["rook", _rooks], ["swallow", _swallows], ["bat", _bats], ["songbird", _small], ["pigeon", _ground],
			["goose", _skein_mm["geese"]], ["redwing", _skein_mm["redwing"]]]:
		var mm: MultiMesh = pair[1]
		for i in mm.visible_instance_count:
			var t := mm.get_instance_transform(i)  # hidden ones are scaled to (almost) nothing
			if t.basis.x.length_squared() > 1e-4 and t.origin.y > -500.0:
				out.append(["robin" if mm == _small and i < _robin_n else pair[0], t.origin])
	return out


## 0 outside the hours `from_to` (which may run past midnight), 1 well inside, ramping over RAMP_H.
static func _window(h: float, from_to: Vector2) -> float:
	var since := fposmod(h - from_to.x, 24.0)
	var length := fposmod(from_to.y - from_to.x, 24.0)
	if since >= length:
		return 0.0
	return minf(smoothstep(0.0, RAMP_H, since), smoothstep(0.0, RAMP_H, length - since))


# -- rooks ---------------------------------------------------------------------------------------------------

func _spawn_flock(cam: Vector3, along := 0.0) -> void:
	var count: int = 1 + _rng.randi_range(0, 1) if _rng.randf() < 0.3 else _rng.randi_range(3, 8)
	var used := 0
	for f in _flocks:
		used += f["birds"].size()
	count = mini(count, FLOCK_CAP - used)
	if count <= 0:
		return
	var dir: Vector3
	var cross: Vector3  # where it passes nearest
	if _rng.randf() < AHEAD:  # across the view, ahead
		var fwd := _camera_fwd()
		dir = Vector3(-fwd.z, 0.0, fwd.x).rotated(Vector3.UP, deg_to_rad(_rng.randf_range(-40.0, 40.0)))
		dir *= 1.0 if _rng.randf() < 0.5 else -1.0
		cross = cam + fwd * _rng.randf_range(AHEAD_M.x, AHEAD_M.y)
	else:
		var a := _rng.randf() * TAU
		dir = Vector3(cos(a), 0.0, sin(a))
		cross = cam + Vector3(-dir.z, 0.0, dir.x) * _rng.randf_range(-60.0, 60.0)
	var speed := _rng.randf_range(FLOCK_SPEED.x, FLOCK_SPEED.y)
	var pos := cross - dir * FLOCK_FROM_M * (1.0 - 2.0 * along)
	pos.y = cam.y + _rng.randf_range(FLOCK_UP_M.x, FLOCK_UP_M.y)
	var birds := []
	for i in count:
		birds.append({"off": Vector3(_rng.randf_range(-7.0, 7.0), _rng.randf_range(-2.0, 2.0), _rng.randf_range(0.0, 12.0)) \
				if i > 0 else Vector3.ZERO, "phase": _rng.randf()})
	_flocks.append({"pos": pos, "vel": dir * speed, "birds": birds, "left": FLOCK_FROM_M * 2.0 * (1.0 - along)})


func _update_flocks(cam: Vector3, delta: float) -> void:
	_flock_wait -= delta
	if _flock_wait <= 0.0:
		_flock_wait = _rng.randf_range(FLOCK_EVERY_S.x, FLOCK_EVERY_S.y)
		if _rng.randf() < _flock_f:
			_spawn_flock(cam)
	var n := 0
	var going := []
	for f in _flocks:
		f["pos"] += f["vel"] * delta
		f["left"] -= f["vel"].length() * delta
		if f["left"] <= 0.0:
			continue
		going.append(f)
		var fwd: Vector3 = f["vel"].normalized()
		var basis := Basis.looking_at(fwd, Vector3.UP)
		for b in f["birds"]:
			var ph: float = b["phase"]
			var bob := Vector3(sin(_t * 0.7 + ph * 9.0) * 0.8, sin(_t * 0.5 + ph * 5.0) * 0.6, 0.0)
			var at: Vector3 = f["pos"] + basis * (b["off"] + bob)
			var flapping := smoothstep(-0.4, 0.0, sin(_t * 0.45 + ph * 11.0))  # flap a while, then glide
			_rooks.set_instance_transform(n, Transform3D(basis.rotated(fwd, sin(_t * 0.6 + ph * 7.0) * 0.12), at))
			_rooks.set_instance_custom_data(n, Color(ph, flapping, 0.12 * (1.0 - flapping), 0.0))
			n += 1
	_flocks = going
	_rooks.visible_instance_count = n


# -- geese and redwings -------------------------------------------------------------------------------------

## A skein of `kind` (SKEINS) on its way over: across the view ahead most often, as the rooks; geese in a
## ragged V behind the leader, redwings loosely together. `along`: how far on its way it already is (0-1).
func _spawn_skein(kind: String, cam: Vector3, along := 0.0) -> void:
	var k: Dictionary = SKEINS[kind]
	var used := 0
	for f in _skeins:
		if f["kind"] == kind:
			used += f["birds"].size()
	var count := mini(_rng.randi_range(k["count"].x, k["count"].y), int(k["cap"]) - used)
	if count < 2:
		return
	var dir: Vector3
	var cross: Vector3
	if _rng.randf() < AHEAD:
		var fwd := _camera_fwd()
		dir = Vector3(-fwd.z, 0.0, fwd.x).rotated(Vector3.UP, deg_to_rad(_rng.randf_range(-40.0, 40.0)))
		dir *= 1.0 if _rng.randf() < 0.5 else -1.0
		cross = cam + fwd * _rng.randf_range(AHEAD_M.x, AHEAD_M.y) * (2.0 if kind == "geese" else 1.0)
	else:
		var a := _rng.randf() * TAU
		dir = Vector3(cos(a), 0.0, sin(a))
		cross = cam + Vector3(-dir.z, 0.0, dir.x) * _rng.randf_range(-60.0, 60.0)
	var from_m := FLOCK_FROM_M * (1.6 if kind == "geese" else 1.0)
	var pos := cross - dir * from_m * (1.0 - 2.0 * along)
	pos.y = cam.y + _rng.randf_range(k["up"].x, k["up"].y)
	var gap: float = k["gap"]
	var birds := []
	var long_arm := _rng.randf_range(0.5, 0.8)  # the V's arms are seldom even
	for i in count:
		var off := Vector3.ZERO
		if kind == "geese" and i > 0:
			var arm := 1.0 if i % 2 == 1 else -1.0
			var place := ceili(i / 2.0) * (1.0 if arm > 0.0 else long_arm * 1.4)
			off = Vector3(arm * place * gap * 0.75, _rng.randf_range(-0.4, 0.4), place * gap) \
					+ Vector3(_rng.randf_range(-0.5, 0.5), 0.0, _rng.randf_range(-0.6, 0.6))
		elif i > 0:
			off = Vector3(_rng.randf_range(-1.0, 1.0) * gap * 2.0, _rng.randf_range(-1.5, 1.5), _rng.randf_range(0.0, gap * 4.0))
		birds.append({"off": off, "phase": _rng.randf()})
	var call: AudioStreamPlayer3D = null
	var stream := SOUNDS.variants(kind)
	if stream != null and world.clock_runs:
		call = AudioStreamPlayer3D.new()
		call.stream = stream
		call.volume_db = k["db"]
		call.unit_size = 30.0 if kind == "geese" else 12.0
		call.max_distance = 400.0 if kind == "geese" else 120.0
		add_child(call)
		call.global_position = pos
	var speed := _rng.randf_range(k["speed"].x, k["speed"].y)
	_skeins.append({"kind": kind, "pos": pos, "vel": dir * speed, "birds": birds, "left": from_m * 2.0 * (1.0 - along),
			"call": call, "call_wait": _rng.randf_range(0.5, 3.0) if along == 0.0 else 0.0})


func _update_skeins(cam: Vector3, delta: float) -> void:
	for kind in SKEINS:
		_skein_wait[kind] -= delta
		if _skein_wait[kind] <= 0.0:
			var every: Vector2 = SKEINS[kind]["every"]
			_skein_wait[kind] = _rng.randf_range(every.x, every.y)
			if _rng.randf() < _skein_f[kind]:
				_spawn_skein(kind, cam)
	var n := {}
	for kind in SKEINS:
		n[kind] = 0
	var going := []
	for f in _skeins:
		f["pos"] += f["vel"] * delta
		f["left"] -= f["vel"].length() * delta
		var call: AudioStreamPlayer3D = f["call"]
		if f["left"] <= 0.0:
			if call != null:
				call.queue_free()
			continue
		going.append(f)
		if call != null:
			call.global_position = f["pos"]
			f["call_wait"] -= delta
			if f["call_wait"] <= 0.0 and not call.playing:
				call.pitch_scale = _rng.randf_range(0.94, 1.06)
				call.play()
				f["call_wait"] = _rng.randf_range(3.0, 9.0)
		var kind: String = f["kind"]
		var mm: MultiMesh = _skein_mm[kind]
		var fwd: Vector3 = f["vel"].normalized()
		var basis := Basis.looking_at(fwd, Vector3.UP)
		for b in f["birds"]:
			var ph: float = b["phase"]
			var at: Vector3
			var flapping := 1.0
			if kind == "geese":  # steady, holding the V, rising and falling a little
				at = f["pos"] + basis * (b["off"] + Vector3(sin(_t * 0.4 + ph * 9.0) * 0.3, sin(_t * 0.6 + ph * 5.0) * 0.4, 0.0))
			else:  # redwings: bounding, a few beats and a dip with the wings shut
				var bound := sin(_t * 1.6 + ph * 13.0)
				flapping = smoothstep(-0.2, 0.2, bound)
				at = f["pos"] + basis * (b["off"] + Vector3(sin(_t * 0.9 + ph * 7.0) * 1.2, bound * 0.4, 0.0))
			mm.set_instance_transform(n[kind], Transform3D(basis.rotated(fwd, sin(_t * 0.5 + ph * 7.0) * 0.06), at))
			mm.set_instance_custom_data(n[kind], Color(ph, flapping, 0.08 * (1.0 - flapping), 0.0))
			n[kind] += 1
	_skeins = going
	for kind in SKEINS:
		_skein_mm[kind].visible_instance_count = n[kind]


# -- small birds ---------------------------------------------------------------------------------------------

## Perches for the small birds, from the props in the sections: out in a tree's crown, on top of a hedge.
func _find_perches() -> void:
	for section in world._sections.values():
		if section.has_node("Buildings"):  # along the roof ridges (house_placeholder.gd: the ridge runs along x)
			for house in section.get_node("Buildings").get_children():
				var roof := _bounds(house, true)
				if roof.size == Vector3.ZERO:
					continue
				var along: Vector3 = house.global_basis.x.normalized()
				var length := absf(along.x) * roof.size.x + absf(along.z) * roof.size.z
				for k in PERCHES_PER_PROP["roof"]:
					var p := roof.get_center() + along * length * _rng.randf_range(-0.42, 0.42)
					p.y = roof.end.y
					_perches.append(p)
		for group in ["Props", "Boundaries"]:
			if not section.has_node(group):
				continue
			for prop in section.get_node(group).get_children():
				var id: String = prop.scene_file_path.get_file().get_basename() if prop.scene_file_path != "" else String(prop.name)
				var where := ""
				for word in PERCHES:
					if id.contains(word):
						where = PERCHES[word]
						break
				if where == "":
					continue
				var box := _bounds(prop)
				if box.size == Vector3.ZERO:
					continue
				if where == "tree":  # out in the crown, half to four fifths of the way up (hidden in the leaves)
					for k in PERCHES_PER_PROP[where]:
						var a := _rng.randf() * TAU
						var r := minf(box.size.x, box.size.z) * _rng.randf_range(0.2, 0.42)
						var p := box.get_center() + Vector3(cos(a) * r, 0.0, sin(a) * r)
						p.y = box.position.y + box.size.y * _rng.randf_range(0.5, 0.8)
						_perches.append(p)
				elif where == "leafy":  # on top, in among the leaves (dense meshes: not worth rays)
					for k in PERCHES_PER_PROP["top"]:
						var p := box.get_center() + Vector3(box.size.x * _rng.randf_range(-0.3, 0.3), 0.0,
								box.size.z * _rng.randf_range(-0.3, 0.3))
						p.y = box.end.y - 0.1
						_perches.append(p)
				else:  # on its surface: the highest level spots for a post, anywhere on top for the rest
					_perches.append_array(_surface_spots(prop, PERCHES_PER_PROP[where], where == "post"))


## Up to `count` spots a bird can stand on on `prop` (world frame): the asset's spots (_asset_spots) placed with
## the prop. `highest`: the highest (a post's top), else any.
func _surface_spots(prop: Node3D, count: int, highest: bool) -> PackedVector3Array:
	var found := []
	for p in _asset_spots(prop):
		found.append(prop.global_transform * p)
	if highest:
		found.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y > b.y)
	else:
		found.shuffle()
	var out := PackedVector3Array()
	for p in found:
		var apart := true
		for q in out:
			apart = apart and p.distance_to(q) > 0.25
		if apart:
			out.append(p)
			if out.size() >= count:
				break
	return out


## The spots a bird can stand on on the asset `prop` is an instance of, in the prop's own frame: rays straight
## down onto its meshes (the bounds' top is often well above any surface: a lantern's ring, the fountain's
## spout), keeping the first surface each meets where it is near-level and in the upper part of the asset
## (SURFACE_FROM). Every instance of an asset shares them, and they are kept on disk (SPOTS_CACHE) by the
## asset's file and its time, since turning the meshes into something rays can hit takes a while.
func _asset_spots(prop: Node3D) -> Array:
	var key := prop.scene_file_path
	if key == "":
		return []
	var stamp := str(FileAccess.get_modified_time(key))
	if _spot_cache.has(key) and _spot_cache[key][0] == stamp:
		return _spot_cache[key][1]
	var to_local := prop.global_transform.affine_inverse()
	var meshes := []
	var box := AABB()
	var stack: Array[Node] = [prop]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and n.mesh != null:
			var tri: TriangleMesh = n.mesh.generate_triangle_mesh()
			if tri != null:
				var xf: Transform3D = to_local * n.global_transform
				meshes.append([xf, tri])
				box = xf * n.get_aabb() if meshes.size() == 1 else box.merge(xf * n.get_aabb())
		stack.append_array(n.get_children())
	var spots := []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	for tries in SURFACE_TRIES:
		var from := Vector3(rng.randf_range(box.position.x, box.end.x), box.end.y + 1.0,
				rng.randf_range(box.position.z, box.end.z))
		var top := Vector3.INF
		var top_up := Vector3.ZERO
		for m in meshes:
			var inv: Transform3D = m[0].affine_inverse()
			var hit: Dictionary = m[1].intersect_ray(inv * from, inv.basis * Vector3.DOWN)
			if hit.is_empty():
				continue
			var at: Vector3 = m[0] * hit["position"]
			if top == Vector3.INF or at.y > top.y:
				top = at
				top_up = (m[0].basis * hit["normal"]).normalized()
		if top != Vector3.INF and absf(top_up.y) > 0.75 and top.y >= box.position.y + box.size.y * SURFACE_FROM:
			spots.append([snappedf(top.x, 0.001), snappedf(top.y, 0.001), snappedf(top.z, 0.001)])
	var out := []
	for v in spots:
		out.append(Vector3(v[0], v[1], v[2]))
	_spot_cache[key] = [stamp, out]
	_spot_cache_dirty = true
	return out


func _load_spot_cache() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(SPOTS_CACHE)) if FileAccess.file_exists(SPOTS_CACHE) else null
	if not data is Dictionary or data.get("version", 0) != SPOTS_VERSION:
		return
	for key in data["assets"]:
		var entry: Dictionary = data["assets"][key]
		var pts := []
		for v in entry["spots"]:
			pts.append(Vector3(v[0], v[1], v[2]))
		_spot_cache[key] = [entry["stamp"], pts]


func _save_spot_cache() -> void:
	if not _spot_cache_dirty:
		return
	var assets := {}
	for key in _spot_cache:
		var pts := []
		for v in _spot_cache[key][1]:
			pts.append([v.x, v.y, v.z])
		assets[key] = {"stamp": _spot_cache[key][0], "spots": pts}
	var f := FileAccess.open(SPOTS_CACHE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"version": SPOTS_VERSION, "assets": assets}))


## The bounds (world frame) of the meshes under `node` (`roof_only`: only a placeholder house's roof).
static func _bounds(node: Node, roof_only := false) -> AABB:
	var box := AABB()
	var first := true
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and n.mesh != null and (not roof_only or n.mesh is PrismMesh):
			var b: AABB = n.global_transform * n.get_aabb()
			box = b if first else box.merge(b)
			first = false
		stack.append_array(n.get_children())
	return box


## A perch between `near` metres from `cam`, and within `hop` of `from` (0: anywhere); `ahead`: only one in
## front of you (within about 70 degrees of where you look). Vector3.INF if there is none.
func _pick_perch(cam: Vector3, near: Vector2, from: Vector3, hop: float, ahead := false) -> Vector3:
	var fwd := _camera_fwd()
	var picks := []
	for p in _near_cells(_perch_cells, cam, near.y):
		var off := Vector2(p.x - cam.x, p.z - cam.z)
		var d := off.length()
		if d < near.x or d > near.y or (hop > 0.0 and p.distance_to(from) > hop):
			continue
		if ahead and off.dot(Vector2(fwd.x, fwd.z)) < 0.35 * d:
			continue
		picks.append(p)
	return picks[_rng.randi() % picks.size()] if not picks.is_empty() else Vector3.INF


func _update_small(cam: Vector3, delta: float) -> void:
	for i in _small.visible_instance_count:
		var b: Dictionary = _smalls[i]
		var sitting: bool = b["t"] < 0.0
		if b["wait"] > 0.0:
			b["wait"] -= delta
			continue
		if not b["placed"] or (sitting and Vector2(b["at"].x - cam.x, b["at"].z - cam.z).length() > SMALL_LOST_M):
			# first placed, or left behind: to a perch ahead of you, far enough off that it is not seen to appear
			var p := _pick_perch(cam, SMALL_COME_M, Vector3.ZERO, 0.0, true)
			if p == Vector3.INF:
				p = _pick_perch(cam, Vector2(8.0, 45.0), Vector3.ZERO, 0.0)
			if p == Vector3.INF:  # nothing to perch on round here: hidden, and it looks again in a while
				_small.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), cam - Vector3(0, 50, 0)))
				b["placed"] = false
				b["wait"] = 1.0
				continue
			b["at"] = p
			b["placed"] = true
			b["shown"] = false
			b["t"] = -1.0
			b["sit"] = _rng.randf_range(0.0, SMALL_SIT_S.y)
			sitting = true
		if sitting:
			b["sit"] -= delta
			if b["at"].distance_to(cam) < FLUSH_M:  # too close: away, fast
				var away := _flee_perch(cam, b["at"])
				if away != Vector3.INF:
					b["shown"] = false
					b["from"] = b["at"]
					b["to"] = away
					b["t"] = 0.0
					b["speed"] = FLEE_SPEED
					continue
			if b["sit"] <= 0.0:
				var to := _pick_perch(cam, SMALL_NEAR_M, b["at"], SMALL_HOP_M, _rng.randf() < SMALL_AHEAD)
				if to == Vector3.INF:
					to = _pick_perch(cam, SMALL_NEAR_M, b["at"], SMALL_HOP_M)
				if to == Vector3.INF or to.distance_to(b["at"]) < 1.5:
					b["sit"] = _rng.randf_range(1.0, 3.0)
				else:
					b["shown"] = false
					b["from"] = b["at"]
					b["to"] = to
					b["t"] = 0.0
					b["speed"] = SMALL_SPEED
			if not b["shown"]:  # set once as it lands: a sitting bird costs nothing a frame
				var folded := Basis(Vector3.UP, b["yaw"]) * Basis.from_scale(Vector3(0.3, 1.0, 1.0))
				_small.set_instance_transform(i, Transform3D(folded, b["at"] + Vector3(0, SIT_M, 0)))
				_small.set_instance_custom_data(i, Color(b["phase"], 0.0, 0.0, 0.0))
				b["shown"] = true
			continue
		_fly(_small, i, b, delta)
		if b["t"] < 0.0:  # landed
			b["shown"] = false
			b["sit"] = _rng.randf_range(SMALL_SIT_S.x, SMALL_SIT_S.y)


## A small bird `b` (instance `i` of `mm`) flying from b.from to b.to at b.speed: a low arc, beating its wings
## in bursts and dipping with them shut between. Sets b.t to -1 when it lands.
func _fly(mm: MultiMesh, i: int, b: Dictionary, delta: float) -> void:
	var from: Vector3 = b["from"]
	var to: Vector3 = b["to"]
	var length := from.distance_to(to)
	b["t"] = minf(1.0, b["t"] + delta * b["speed"] / maxf(length, 0.1))
	var t: float = b["t"]
	var beat := 0.5 + 0.5 * cos(t * length / 1.6 * TAU)  # 1 beating, 0 bounding along with wings shut
	if b["speed"] > SMALL_SPEED:
		beat = maxf(beat, 0.7)  # in a hurry
	var arc := sin(t * PI)
	var at := from.lerp(to, t) + Vector3(0, arc * (minf(2.5, 0.2 * length) - 0.25 * (1.0 - beat)), 0)
	var dir := Vector3(to.x - from.x, 0.0, to.z - from.z)
	dir = dir.normalized() if dir.length() > 0.001 else Vector3(0, 0, -1)
	b["yaw"] = atan2(-dir.x, -dir.z)
	var basis := Basis.looking_at(dir, Vector3.UP) * Basis.from_scale(Vector3(lerpf(0.3, 1.0, beat), 1.0, 1.0))
	mm.set_instance_transform(i, Transform3D(basis, at))
	mm.set_instance_custom_data(i, Color(b["phase"], beat, 0.0, 0.0))
	b["at"] = at
	if t >= 1.0:
		b["at"] = to
		b["t"] = -1.0


## A perch to flee to from `cam`, for a bird at `from`: FLEE_M from you, on the far side of the bird from you.
func _flee_perch(cam: Vector3, from: Vector3) -> Vector3:
	var away := Vector2(from.x - cam.x, from.z - cam.z).normalized()
	for tries in 2:
		var picks := []
		for p in _near_cells(_perch_cells, cam, FLEE_M.y):
			var off := Vector2(p.x - cam.x, p.z - cam.z)
			var d := off.length()
			if d >= FLEE_M.x and d <= FLEE_M.y and p.distance_to(from) <= 30.0 and (tries == 1 or off.dot(away) > 0.3 * d):
				picks.append(p)
		if not picks.is_empty():
			return picks[_rng.randi() % picks.size()]
	return Vector3.INF


## The points in the cells of `cells` (PERCH_CELL_M) within `radius` of `at`, in x and z.
static func _near_cells(cells: Dictionary, at: Vector3, radius: float) -> PackedVector3Array:
	var lo := Vector2i(floori((at.x - radius) / PERCH_CELL_M), floori((at.z - radius) / PERCH_CELL_M))
	var hi := Vector2i(floori((at.x + radius) / PERCH_CELL_M), floori((at.z + radius) / PERCH_CELL_M))
	var out := PackedVector3Array()
	for cx in range(lo.x, hi.x + 1):
		for cz in range(lo.y, hi.y + 1):
			out.append_array(cells.get(Vector2i(cx, cz), PackedVector3Array()))
	return out


static func _add_to_cells(cells: Dictionary, p: Vector3) -> void:
	var c := Vector2i(floori(p.x / PERCH_CELL_M), floori(p.z / PERCH_CELL_M))
	if not cells.has(c):
		cells[c] = PackedVector3Array()
	cells[c].append(p)


# -- pigeons on the ground ------------------------------------------------------------------------------------

## Where the pigeons may feed: points on the cobbles and dirt (GROUND_KINDS), about one per 40 m2 of a patch.
func _find_spots() -> void:
	for section in world._sections.values():
		if not section.has_node("Ground"):
			continue
		for patch in section.get_node("Ground").get_children():
			if not ("size" in patch and "kind" in patch) or not GROUND_KINDS.has(int(patch.kind)):
				continue
			var size: Vector2 = patch.size
			if size.x < 2.0 or size.y < 2.0:
				continue
			for k in clampi(roundi(size.x * size.y / 40.0), 1, 8):
				var local := Vector3(_rng.randf_range(-0.4, 0.4) * size.x, 0.0, _rng.randf_range(-0.4, 0.4) * size.y)
				var p: Vector3 = patch.to_global(local)
				_add_to_cells(_spots, Vector3(p.x, 0.0, p.z))


## A feeding spot `near` metres (between the two) from `cam` (`ahead`: in front of you), with its height found
## on the ground; Vector3.INF if there is none.
func _pick_spot(cam: Vector3, near: Vector2, ahead: bool) -> Vector3:
	var fwd := _camera_fwd()
	var picks := []
	for p in _near_cells(_spots, cam, near.y):
		var off := Vector2(p.x - cam.x, p.z - cam.z)
		var d := off.length()
		if d >= near.x and d <= near.y and (not ahead or off.dot(Vector2(fwd.x, fwd.z)) > 0.35 * d):
			picks.append(p)
	while not picks.is_empty():
		var k := _rng.randi() % picks.size()
		var y := _ground_y(picks[k], cam)
		if y != INF:
			return Vector3(picks[k].x, y, picks[k].z)
		picks.remove_at(k)
	return Vector3.INF


## The height of what stands on the ground at `p` (x, z), or INF if nothing level is found near `cam`'s height.
func _ground_y(p: Vector3, cam: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, cam.y + 25.0, p.z), Vector3(p.x, cam.y - 40.0, p.z))
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit["normal"].y < 0.85:
		return INF
	return hit["position"].y


func _update_ground(cam: Vector3, delta: float) -> void:
	for f in _ground_n:
		var flock: Dictionary = _flocks_g[f]
		var spot: Vector3 = flock["spot"]
		var far := spot == Vector3.INF or Vector2(spot.x - cam.x, spot.z - cam.z).length() > GROUND_LOST_M
		if flock["flushed"]:
			flock["stay"] -= delta
			if flock["stay"] <= 0.0 and Vector2(spot.x - cam.x, spot.z - cam.z).length() > 20.0:
				far = true
		if far:  # to feed somewhere ahead, out of sight of where they were
			var to := _pick_spot(cam, GROUND_COME_M, true)
			if to == Vector3.INF:
				to = _pick_spot(cam, Vector2(12.0, 40.0), false)
			if to == Vector3.INF:
				for k in GROUND_BIRDS:
					_ground.set_instance_transform(f * GROUND_BIRDS + k,
							Transform3D(Basis.from_scale(Vector3.ONE * 0.001), cam - Vector3(0, 50, 0)))
				flock["spot"] = Vector3.INF
				continue
			flock["spot"] = to
			flock["flushed"] = false
			spot = to
			for b in flock["birds"]:
				var a := _rng.randf() * TAU
				b["off"] = Vector2(cos(a), sin(a)) * sqrt(_rng.randf()) * GROUND_SPREAD_M
				b["t"] = -1.0
				b["gone"] = false
		if not flock["flushed"] and Vector2(spot.x - cam.x, spot.z - cam.z).length() < GROUND_FLUSH_M:
			flock["flushed"] = true
			flock["stay"] = _rng.randf_range(GROUND_STAY_S.x, GROUND_STAY_S.y)
			for b in flock["birds"]:  # all up, a moment apart, each to its own perch away from you
				var from: Vector3 = spot + Vector3(b["off"].x, 0.05, b["off"].y)
				var to := _flee_perch(cam, from)
				if to == Vector3.INF:  # nowhere to go: away and up, out of sight
					var away := Vector3(from.x - cam.x, 0.0, from.z - cam.z).normalized()
					to = from + away * 25.0 + Vector3(0, 10.0, 0)
					b["gone"] = true
				b["from"] = from
				b["to"] = to
				b["t"] = 0.0
				b["speed"] = FLEE_SPEED * _rng.randf_range(0.8, 1.2)
				b["wait"] = _rng.randf_range(0.0, 0.35)
		for k in GROUND_BIRDS:
			var b: Dictionary = flock["birds"][k]
			var i := f * GROUND_BIRDS + k
			if flock["flushed"]:
				if b["wait"] > 0.0:
					b["wait"] -= delta
					continue
				if b["t"] >= 0.0:
					_fly(_ground, i, b, delta)
					if b["t"] < 0.0:  # landed on its perch (or gone out of sight)
						var scale := Vector3(0.3, 1.0, 1.0) if not b["gone"] else Vector3.ONE * 0.001
						var basis := Basis(Vector3.UP, b["yaw"]) * Basis.from_scale(scale)
						_ground.set_instance_transform(i, Transform3D(basis, b["at"] + Vector3(0, GROUND_SIT_M, 0)))
						_ground.set_instance_custom_data(i, Color(b["phase"], 0.0, 0.0, 0.0))
				continue
			# feeding: now and then a little hop to one side, and pecking at the ground
			b["hop"] -= delta
			var lift := 0.0
			if b["hop"] <= 0.0:
				b["hop"] = _rng.randf_range(0.6, 2.5)
				var step := Vector2(_rng.randf_range(-0.25, 0.25), _rng.randf_range(-0.25, 0.25))
				b["off"] = (b["off"] + step).limit_length(GROUND_SPREAD_M)
				b["yaw"] = atan2(-step.x, -step.y)
			elif b["hop"] > 0.0 and b["hop"] < 0.12:
				lift = sin(b["hop"] / 0.12 * PI) * 0.06
			b["peck"] += delta * 7.0
			var dip := maxf(0.0, sin(b["peck"])) * 0.5  # nose down
			var basis := Basis(Vector3.UP, b["yaw"]) * Basis(Vector3.RIGHT, -dip) * Basis.from_scale(Vector3(0.3, 1.0, 1.0))
			b["at"] = spot + Vector3(b["off"].x, GROUND_SIT_M + lift, b["off"].y)
			_ground.set_instance_transform(i, Transform3D(basis, b["at"]))
			_ground.set_instance_custom_data(i, Color(b["phase"], 0.0, 0.0, 0.0))


# -- swallows ------------------------------------------------------------------------------------------------

func _update_swallows(cam: Vector3) -> void:
	var count := _swallows.visible_instance_count
	if count == 0:
		return
	var lake: Array = _lakes[0]
	for l in _lakes:
		if Vector2(l[0].x - cam.x, l[0].z - cam.z).length() < Vector2(lake[0].x - cam.x, lake[0].z - cam.z).length():
			lake = l
	var centre: Vector3 = lake[0]
	var half: Vector2 = lake[1]
	for i in count:
		var p: Array = _swallow_ps[i]
		var th: float = p[1] * _t + p[2]
		var rx: float = half.x * p[0]
		var rz: float = half.y * p[0]
		var at := centre + Vector3(cos(th) * rx + 0.3 * rx * sin(2.3 * th + p[3]),
				0.35 + 2.2 * pow(0.5 + 0.5 * sin(0.8 * _t + p[4]), 3.0),
				sin(th) * rz + 0.3 * rz * cos(1.7 * th + p[5]))
		var was: Vector3 = _prev.get(i, at - Vector3(0, 0, 0.1))
		_prev[i] = at
		var fwd := at - was
		if fwd.length() < 0.0001:
			fwd = Vector3(0, 0, -1)
		fwd = fwd.normalized()
		var bank := clampf(-p[1] * 2.5, -1.0, 1.0)  # leaning into the loop
		var basis := Basis.looking_at(fwd, Vector3.UP).rotated(fwd, bank)
		var flapping := smoothstep(0.2, 0.6, sin(_t * 1.6 + p[6] * 20.0))
		_swallows.set_instance_transform(i, Transform3D(basis, at))
		_swallows.set_instance_custom_data(i, Color(p[6], flapping, 0.0, 0.0))


# -- bats ----------------------------------------------------------------------------------------------------

func _update_bats(cam: Vector3, delta: float) -> void:
	var count := _bats.visible_instance_count
	if count == 0:
		_bat_home = cam
		return
	_bat_home = _bat_home.lerp(cam, minf(1.0, 0.3 * delta))
	var ground := cam.y - 1.7
	for i in count:
		var p: Array = _bat_ps[i]
		var centre := Vector3(_bat_home.x + cos(p[0]) * p[1], ground + p[5], _bat_home.z + sin(p[0]) * p[1])
		var t: float = _t * p[2] + p[4]
		var at := centre + Vector3(sin(t) * p[3] + sin(t * 3.7) * 1.2, sin(t * 2.3) * 1.0 + sin(t * 5.1) * 0.3,
				cos(t * 1.13) * p[3] + cos(t * 4.3) * 1.2)
		var ahead := centre + Vector3(sin(t + 0.05) * p[3] + sin((t + 0.05) * 3.7) * 1.2, 0.0,
				cos((t + 0.05) * 1.13) * p[3] + cos((t + 0.05) * 4.3) * 1.2)
		var fwd := Vector3(ahead.x - at.x, 0.0, ahead.z - at.z)
		fwd = fwd.normalized() if fwd.length() > 0.0001 else Vector3(0, 0, -1)
		_bats.set_instance_transform(i, Transform3D(Basis.looking_at(fwd, Vector3.UP), at))
		_bats.set_instance_custom_data(i, Color(p[6], 1.0, 0.0, 0.0))


# -- shapes --------------------------------------------------------------------------------------------------

func _multimesh(mesh: ArrayMesh, cap: int, colour: Color, flap_hz: float, flap: float, colours := false) -> MultiMesh:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("colour", colour)
	mat.set_shader_parameter("flap_hz", flap_hz)
	mat.set_shader_parameter("flap", flap)
	mesh.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = colours
	mm.mesh = mesh
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))  # they go anywhere
	add_child(mi)
	return mm


## A bird's flat silhouette (forward -z, up y): a body `body_m` long, wings `span_m` across, `chord_m` deep at
## the root and swept back `sweep_m` at the tips, a tail `tail_m` long, forked `fork_m` wide (0: a fan).
## UV.x: 0 at the body to 1 at a wingtip (birds.gdshader bends the wings by it).
static func _bird_mesh(span_m: float, chord_m: float, sweep_m: float, body_m: float, tail_m: float,
		fork_m: float) -> ArrayMesh:
	var bw := body_m * 0.12
	var half := span_m / 2.0
	var verts := []  # Arrays, not packed ones: the lambda below must add to these, not to copies
	var uvs := []
	var tri := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		for v in [a, b, c]:
			verts.append(v)
			uvs.append(Vector2(clampf((absf(v.x) - bw) / maxf(half - bw, 0.001), 0.0, 1.0), 0.0))
	var nose := Vector3(0, 0, -body_m * 0.5)
	var rump := Vector3(0, 0, body_m * 0.5)
	tri.call(nose, Vector3(-bw, 0, 0), rump)
	tri.call(nose, rump, Vector3(bw, 0, 0))
	# an upright body (seen from the side, and a smaller cross piece seen end on), so that a bird sitting with its
	# wings folded, or one on the ground seen from eye height, still has a shape
	var h := body_m * 0.5
	var mid := Vector3(0, 0.35 * h, 0)
	var profile := [Vector3(0, 0.35 * h, -0.5 * body_m), Vector3(0, h, -0.3 * body_m), Vector3(0, 0.75 * h, 0.1 * body_m),
			Vector3(0, 0.3 * h, 0.5 * body_m), Vector3(0, -0.15 * h, 0.05 * body_m), Vector3(0, 0.1 * h, -0.35 * body_m)]
	for k in profile.size():
		tri.call(mid, profile[k], profile[(k + 1) % profile.size()])
	var across := [Vector3(-1.6 * bw, 0.35 * h, 0), Vector3(0, 0.85 * h, 0), Vector3(1.6 * bw, 0.35 * h, 0),
			Vector3(0, -0.15 * h, 0)]
	tri.call(across[0], across[1], across[2])
	tri.call(across[0], across[2], across[3])
	for s in [-1.0, 1.0]:
		var root_f := Vector3(s * bw, 0, -chord_m * 0.5)
		var root_b := Vector3(s * bw, 0, chord_m * 0.5)
		var mid_f := Vector3(s * half * 0.45, 0, -chord_m * 0.5 + sweep_m * 0.3)
		var mid_b := Vector3(s * half * 0.45, 0, chord_m * 0.45 + sweep_m * 0.4)
		var tip := Vector3(s * half, 0, sweep_m)
		tri.call(root_f, mid_f, root_b)
		tri.call(mid_f, mid_b, root_b)
		tri.call(mid_f, tip, mid_b)
	if tail_m > 0.0:
		var base := rump - Vector3(0, 0, body_m * 0.1)
		if fork_m > 0.0:
			for s in [-1.0, 1.0]:
				tri.call(base, Vector3(s * fork_m, 0, rump.z + tail_m), Vector3(0, 0, rump.z + tail_m * 0.35))
		else:
			tri.call(base + Vector3(-bw, 0, 0), Vector3(-tail_m * 0.45, 0, rump.z + tail_m),
					Vector3(tail_m * 0.45, 0, rump.z + tail_m))
			tri.call(base + Vector3(-bw, 0, 0), Vector3(tail_m * 0.45, 0, rump.z + tail_m), base + Vector3(bw, 0, 0))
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
