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
## - Swallows skimming low over a lake in the morning and evening (SWALLOW_H), looping and swooping just over
##   the water, beating their wings in bursts.
## - Bats at dusk and before first light (BAT_H), fluttering in erratic loops a little way off, over the
##   roofs.
##
## How many are out follows the weather (weather.gd "birds", and "crickets" for the bats): none in rain, fewer
## in fog or under a grey sky. With the clock stopped (screenshots, benches) they are seeded, so the same.

const SHADER := preload("res://world/birds.gdshader")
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
const PERCHES := {"tree": "tree", "bush": "top", "shrub": "top", "hedge": "top", "fence": "top", "wall": "top",
		"gate": "top", "stump": "top", "scarecrow": "post", "sign": "post", "boulder": "top", "lamp": "post",
		"stall": "top", "fountain": "top", "well": "top", "bench": "top", "trough": "top", "cart": "top"}  # a word in the prop id -> where on it (and the houses' roof ridges)
const PERCH_CELL_M := 16.0
const PERCHES_PER_PROP := {"tree": 4, "top": 2, "post": 1, "roof": 3}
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
var _swallows: MultiMesh
var _bats: MultiMesh
var _small: MultiMesh
var _perches := PackedVector3Array()
var _perch_cells := {}  # Vector2i (PERCH_CELL_M) -> PackedVector3Array: the perches in it, so a search looks near by
var _smalls := []  # per small bird: {at, from, to, t (-1 sitting, else 0-1 along its flight), sit, yaw, phase, placed, wait, shown}
var _small_f := 0.0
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
	_small = _multimesh(_bird_mesh(0.24, 0.07, 0.03, 0.13, 0.06, 0.0), SMALL, Color(0.2, 0.14, 0.09), 13.0, 1.2)
	_find_perches()
	for p in _perches:
		var c := Vector2i(floori(p.x / PERCH_CELL_M), floori(p.z / PERCH_CELL_M))
		if not _perch_cells.has(c):
			_perch_cells[c] = PackedVector3Array()
		_perch_cells[c].append(p)
	for i in SMALL:
		_smalls.append({"at": Vector3.ZERO, "from": Vector3.ZERO, "to": Vector3.ZERO, "t": -1.0, "sit": 0.0,
				"yaw": _rng.randf() * TAU, "phase": _rng.randf(), "placed": false, "wait": 0.0, "shown": false})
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


func _process(delta: float) -> void:
	_t += delta
	_recount -= delta
	if _recount <= 0.0:
		_recount = RECOUNT_S
		_recount_now()
	var cam := _camera_pos()
	_update_flocks(cam, delta)
	_update_swallows(cam)
	_update_bats(cam, delta)
	_update_small(cam, delta)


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
	var h: float = world.hour
	_flock_f = _window(h, FLOCK_H) * w["birds"]
	_swallow_f = maxf(_window(h, SWALLOW_H[0]), _window(h, SWALLOW_H[1])) * w["birds"]
	_bat_f = maxf(_window(h, BAT_H[0]), _window(h, BAT_H[1])) * w["crickets"]
	_swallows.visible_instance_count = roundi(SWALLOWS * _swallow_f) if not _lakes.is_empty() else 0
	_bats.visible_instance_count = roundi(BATS * _bat_f)
	_small_f = _window(h, SMALL_H) * w["birds"]
	_small.visible_instance_count = roundi(SMALL * _small_f) if not _perches.is_empty() else 0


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
				for k in PERCHES_PER_PROP[where]:
					var p := box.get_center()
					if where == "tree":  # out in the crown, half to four fifths of the way up
						var a := _rng.randf() * TAU
						var r := minf(box.size.x, box.size.z) * _rng.randf_range(0.2, 0.42)
						p += Vector3(cos(a) * r, 0.0, sin(a) * r)
						p.y = box.position.y + box.size.y * _rng.randf_range(0.5, 0.8)
					elif where == "post":  # right on top
						p.y = box.end.y
					else:  # on top, somewhere along it
						p.x += box.size.x * _rng.randf_range(-0.4, 0.4)
						p.z += box.size.z * _rng.randf_range(-0.4, 0.4)
						p.y = box.end.y
					_perches.append(p)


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
	var lo := Vector2i(floori((cam.x - near.y) / PERCH_CELL_M), floori((cam.z - near.y) / PERCH_CELL_M))
	var hi := Vector2i(floori((cam.x + near.y) / PERCH_CELL_M), floori((cam.z + near.y) / PERCH_CELL_M))
	var near_by := PackedVector3Array()
	for cx in range(lo.x, hi.x + 1):
		for cz in range(lo.y, hi.y + 1):
			near_by.append_array(_perch_cells.get(Vector2i(cx, cz), PackedVector3Array()))
	for p in near_by:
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
			if not b["shown"]:  # set once as it lands: a sitting bird costs nothing a frame
				var folded := Basis(Vector3.UP, b["yaw"]) * Basis.from_scale(Vector3(0.3, 1.0, 1.0))
				_small.set_instance_transform(i, Transform3D(folded, b["at"] + Vector3(0, 0.04, 0)))
				_small.set_instance_custom_data(i, Color(b["phase"], 0.0, 0.0, 0.0))
				b["shown"] = true
			continue
		# flying: a low arc, beating its wings in bursts and dipping with them shut between
		var from: Vector3 = b["from"]
		var to: Vector3 = b["to"]
		var length := from.distance_to(to)
		b["t"] = minf(1.0, b["t"] + delta * SMALL_SPEED / maxf(length, 0.1))
		var t: float = b["t"]
		var beat := 0.5 + 0.5 * cos(t * length / 1.6 * TAU)  # 1 beating, 0 bounding along with wings shut
		var arc := sin(t * PI)
		var at := from.lerp(to, t) + Vector3(0, arc * (minf(2.5, 0.2 * length) - 0.25 * (1.0 - beat)), 0)
		var dir := Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
		b["yaw"] = atan2(-dir.x, -dir.z)
		var basis := Basis.looking_at(dir, Vector3.UP) * Basis.from_scale(Vector3(lerpf(0.3, 1.0, beat), 1.0, 1.0))
		_small.set_instance_transform(i, Transform3D(basis, at))
		_small.set_instance_custom_data(i, Color(b["phase"], beat, 0.0, 0.0))
		b["at"] = at
		if t >= 1.0:
			b["shown"] = false
			b["at"] = to
			b["t"] = -1.0
			b["sit"] = _rng.randf_range(SMALL_SIT_S.x, SMALL_SIT_S.y)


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

func _multimesh(mesh: ArrayMesh, cap: int, colour: Color, flap_hz: float, flap: float) -> MultiMesh:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("colour", colour)
	mat.set_shader_parameter("flap_hz", flap_hz)
	mat.set_shader_parameter("flap", flap)
	mesh.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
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
