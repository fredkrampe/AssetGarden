extends Node3D
## Flying there (world.gd adds it; the destination picker's Shift+Enter, or Shift+click on the map), one of two
## ways (`way`, Tab in the picker switches it):
## - "bird": you turn into a bird, a rook by day or a barn owl after dark, and rise in a puff of feathers. Your
##   wings beat at the edges of the view: hard while climbing, in bursts as you glide, flared as you land.
## - "carpet": you sit cross-legged on a magic carpet (carpet.gdshader), lower and slower, its cloth rippling
##   in the wind of its going, its tassels streaming, a trail of gold sparkles behind; at night its gold
##   threads glow. It rises in a burst of sparkles and banks deeply into its turns.
## Either way you go straight to the section above the trees and come down onto its path where a jump would
## put you (world.gd _middle_of), on your own two feet again. The way keeps CLEAR_M over the highest ground
## near it (so it lifts over the
## hills and the mountain and drops into the hollows), smoothed so it never lurches. The mouse looks round as
## you fly; left alone the view drifts back to looking ahead and a little down. Space comes down at once,
## where you were going. While flying the walker is left alone (walker.gd `flying`), nothing is in reach of
## Q, and the sections flown over do not count as explored on the map (you never stood in them).

const SOUNDS := preload("res://world/sounds.gd")
const CARPET_SHADER := preload("res://world/carpet.gdshader")
const DAYLIGHT := preload("res://world/daylight.gd")

const CLEAR_M := 34.0  # cruise this high over the highest ground round the way (the tallest trees are ~25 m)
const AROUND_M := 10.0  # ...looking this far either side of the line for it
const SAMPLE_M := 3.0  # a point of the way every this far
const LOOK_M := 45.0  # high ground this far ahead lifts the way already (and this far behind holds it up)
const CLIMB_M := Vector2(12.0, 110.0)  # the climb at the start and the glide down at the end, at least / at most
const ACCEL_S := 2.5  # seconds to get up to speed
const SLOW_M := 25.0  # slows down over the last this many metres
const LAND_V := 4.0  # ...to this speed as it lands
const TURN_RATE := 2.0  # how fast it turns to its heading (1/s)
const BANK := 0.9  # it leans this much (radians) per radian a second of turning
const IDLE_S := 2.5  # mouse left alone this long: the view drifts back
const LOOK_DOWN := -0.22  # ...to looking ahead and this far down (radians)
const PUFF_S := 1.6  # the feathers' puff at take-off and landing lasts this long
const WIND_DB := Vector2(-30.0, -10.0)  # the rush of air: at rest, and at full speed
const SHOT_EVERY_S := 1.5  # --fly-shots
const SWEEP := 0.45  # the wings held swept forward (radians), so they show at the lower corners of the view
const RAMP := 0.7  # the steepest the way rises to clear a roof or sinks after it (rise per metre)
const BIRDS := {
	"rook": {"name": "a rook", "speed": 18.0, "flap_hz": 3.4, "lift": 0.11, "span": 0.9,
		"top": Color(0.065, 0.055, 0.05), "under": Color(0.11, 0.1, 0.095), "tips": Color(0.03, 0.027, 0.027),
		"rough": 0.9, "feathers": Color(0.05, 0.05, 0.07), "pale": 0.0},
	"owl": {"name": "a barn owl", "speed": 13.0, "flap_hz": 2.2, "lift": 0.08, "span": 1.0,
		"top": Color(0.78, 0.6, 0.36), "under": Color(0.96, 0.93, 0.86), "tips": Color(0.62, 0.5, 0.36),
		"rough": 0.85, "feathers": Color(0.93, 0.88, 0.78), "pale": 0.5},
}
const WAYS := ["bird", "carpet"]  # Tab in the picker goes round them
const CARPET := {"name": "the magic carpet", "speed": 11.0, "clear": 24.0, "eye": 0.95, "look_down": -0.36,
	"bank": 1.4, "bob_m": 0.12, "bob_hz": 0.45, "wind": 0.6}
const CARPET_M := Vector2(1.3, 2.2)  # the woven part, across and along
const FRINGE_M := 0.12  # the tassels at each end
const CARPET_Z := -0.55  # the carpet's middle is this far ahead of where you sit

var world: Node  # world.gd: set before adding to the tree
var way := "bird"  # how it flies: one of WAYS
var walker: CharacterBody3D

var _to := ""
var _pts := PackedVector3Array()  # where the walker's feet go along the way
var _cum := PackedFloat32Array()  # metres along the way to each point
var _len := 0.0
var _s := 0.0  # how far along the way it is
var _v := 0.0
var _t := 0.0
var _yaw_was := 0.0
var _bird := {}
var _wings: Array[Node3D] = []
var _flap := 0.0  # the wingbeat's phase
var _beat := 0.0  # how hard the wings are beating now (0 gliding, 1 flat out)
var _burst_s := 0.0  # gliding: a burst of wingbeats every so often
var _carpet: Node3D  # the carpet's pivot, at the eye (it banks with the view), the cloth below it
var _carpet_mat: ShaderMaterial
var _sparkle_mat: StandardMaterial3D
var _burst: GPUParticles3D  # the carpet's sparkles at take-off and landing
var _puff: GPUParticles3D
var _puff_mat: StandardMaterial3D
var _wind: AudioStreamPlayer
var _hoot: AudioStreamPlayer
var shots_dir := ""  # --fly-shots: a picture every SHOT_EVERY_S of the flight, then quit when it lands
var _shot_wait := 0.0
var _shot_n := 0


func _ready() -> void:
	_puff_mat = StandardMaterial3D.new()
	_puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_puff_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_puff_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_puff_mat.vertex_color_use_as_albedo = true
	_puff_mat.albedo_texture = _feather_texture()
	_puff = GPUParticles3D.new()
	_puff.amount = 60
	_puff.lifetime = PUFF_S
	_puff.one_shot = true
	_puff.explosiveness = 0.85
	_puff.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.6
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 2.6
	pm.gravity = Vector3(0, -0.5, 0)  # feathers drift down slowly
	pm.damping_min = 1.5
	pm.damping_max = 2.5
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.angular_velocity_min = -160.0
	pm.angular_velocity_max = 160.0
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	_puff.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.22)
	quad.material = _puff_mat
	_puff.draw_pass_1 = quad
	add_child(_puff)
	_wind = AudioStreamPlayer.new()
	_wind.stream = SOUNDS.stream("wind")
	_wind.volume_db = WIND_DB.x
	add_child(_wind)
	_hoot = AudioStreamPlayer.new()
	_hoot.stream = SOUNDS.stream("owl")
	_hoot.volume_db = -8.0
	add_child(_hoot)
	_sparkle_mat = StandardMaterial3D.new()
	_sparkle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sparkle_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_sparkle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sparkle_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_sparkle_mat.vertex_color_use_as_albedo = true
	_sparkle_mat.albedo_texture = _round_texture()
	_burst = _sparkles(90, 1.4, true)
	add_child(_burst)


## The way it will fly next, said for the picker: "as a bird" / "on the magic carpet".
func way_name() -> String:
	return "on the magic carpet" if way == "carpet" else "as a bird"


func next_way() -> void:
	way = WAYS[(WAYS.find(way) + 1) % WAYS.size()]

func flying() -> bool:
	return walker != null and walker.flying


## Takes off for the section `to`. Returns what to say ("" when it does not).
func fly_to(to: String) -> String:
	if walker == null or flying() or not world._by_name.has(to):
		return ""
	var sec: Node3D = world._by_name[to]
	var here: Node3D = world.section_at(walker.global_position.x, walker.global_position.z)
	if here == sec:
		return "Here already: %s" % to.capitalize()
	var day: bool = DAYLIGHT.light(world.hour)["sun"] > 0.0
	_bird = CARPET if way == "carpet" else (BIRDS["rook"] if day else BIRDS["owl"])
	_plan(walker.global_position, world._middle_of(sec), _bird.get("clear", CLEAR_M))
	_to = to
	_s = 0.0
	_v = 0.0
	_t = 0.0
	_flap = 0.0
	_beat = 1.0
	_burst_s = 0.0
	world.destination = ""
	world.stops = []
	world._route = []
	walker.halt_path = null
	walker.seated = false
	walker.auto = true  # the mouse turns the head, the body keeps the heading
	walker.flying = true
	walker.velocity = Vector3.ZERO
	_yaw_was = walker.rotation.y
	_wind.play()
	print("flight: %s flies to %s, %.0f m (%s)" % [_bird["name"], to, _len, "climbing to %.0f m over the ground" % _top()])
	if _bird == CARPET:
		_build_carpet(0.0 if day else 0.55)
		_sparkle_at(walker.global_position + Vector3.UP * 0.4)
		return "The carpet rises beneath you, bound for %s" % to.capitalize()
	_build_wings()
	_feathers(walker.global_position + Vector3.UP * 1.2)
	if _bird == BIRDS["owl"]:
		_hoot.play()
	return "You take wing as %s for %s" % [_bird["name"], to.capitalize()]


## Space: comes down at once, where it was going.
func _unhandled_input(event: InputEvent) -> void:
	if flying() and event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		_land()


func _process(delta: float) -> void:
	if not flying():
		return
	_t += delta
	var cruise: float = _bird["speed"]
	var want := cruise * minf(1.0, 0.15 + _t / ACCEL_S)
	var left := _len - _s
	if left < SLOW_M:
		want = minf(want, lerpf(LAND_V, cruise, left / SLOW_M))
	_v = move_toward(_v, want, cruise * delta)
	_s = minf(_s + _v * delta, _len)
	var p := _at(_s)
	var carpet := _bird == CARPET
	if carpet:  # the carpet bobs gently on the air, settling as it lands
		p.y += _bird["bob_m"] * sin(_t * TAU * _bird["bob_hz"]) * clampf((_len - _s) / SLOW_M, 0.0, 1.0)
	walker.global_position = p
	var ahead := _at(minf(_s + 10.0, _len)) - p
	var camera: Camera3D = walker._camera
	if Vector2(ahead.x, ahead.z).length() > 0.5:
		var yaw := atan2(-ahead.x, -ahead.z)
		walker.rotation.y = lerp_angle(walker.rotation.y, yaw, 1.0 - exp(-TURN_RATE * delta))
	var turning := angle_difference(_yaw_was, walker.rotation.y) / maxf(delta, 0.001)
	_yaw_was = walker.rotation.y
	var bank: float = _bird.get("bank", BANK)
	camera.rotation.z = lerpf(camera.rotation.z, clampf(turning * bank, -0.5, 0.5), 1.0 - exp(-3.0 * delta))
	walker._idle_look += delta
	if walker._idle_look > IDLE_S:
		camera.rotation.y = lerp_angle(camera.rotation.y, 0.0, 1.0 - exp(-1.2 * delta))
		camera.rotation.x = lerpf(camera.rotation.x, _bird.get("look_down", LOOK_DOWN), 1.0 - exp(-1.2 * delta))
	var speed_k := clampf(_v / cruise, 0.0, 1.0)
	if carpet:
		camera.position.y = _bird["eye"]
		_carpet.rotation.z = camera.rotation.z  # the carpet leans into the turn with you
		_carpet_mat.set_shader_parameter("speed_k", speed_k)
	else:
		_wingbeat(delta, ahead, left)
		camera.position.y = walker.EYE_HEIGHT + _bird["lift"] * _beat * sin(_flap + PI * 0.5)
	_wind.volume_db = lerpf(WIND_DB.x, WIND_DB.y, speed_k) + linear_to_db(_bird.get("wind", 1.0))
	_wind.pitch_scale = 0.9 + 0.25 * speed_k
	if shots_dir != "":
		_shot_wait -= delta
		if _shot_wait <= 0.0:
			_shot_wait = SHOT_EVERY_S
			_shoot("%02d_flying" % _shot_n)
	if _s >= _len:
		_land()


## The wings: beating hard to climb, gliding with a burst of beats now and then at height, flared to land.
func _wingbeat(delta: float, ahead: Vector3, left: float) -> void:
	var climbing := ahead.y > 1.5
	var landing := left < SLOW_M * 1.6
	var target := 0.0
	if _t < 2.5 or climbing:
		target = 1.0
	elif landing:
		target = 0.75
	else:
		_burst_s -= delta
		if _burst_s <= -2.0:  # a burst of a couple of seconds' beating every five or six
			_burst_s = randf_range(3.5, 5.5)
		target = 1.0 if _burst_s < 0.0 else 0.0
	_beat = move_toward(_beat, target, delta * 2.5)
	var hz: float = _bird["flap_hz"] * (0.6 + 0.4 * _beat)
	_flap = fposmod(_flap + TAU * hz * delta, TAU) if _beat > 0.02 else lerp_angle(_flap, PI * 0.15, 1.0 - exp(-4.0 * delta))
	var flare := clampf(1.0 - left / (SLOW_M * 1.6), 0.0, 1.0)
	for i in mini(_wings.size(), 2):  # the two wings (a third is the owl's light)
		var side := 1.0 if i == 0 else -1.0
		var w := _wings[i]
		# up and down about the shoulder (the downstroke longer than the up), held a little up when gliding
		var stroke := (0.55 * sin(_flap) + 0.12 * sin(2.0 * _flap)) * _beat + 0.14 * (1.0 - _beat)
		w.rotation.z = side * (stroke + 0.5 * flare)
		w.rotation.y = side * (SWEEP + 0.25 * flare + 0.06 * cos(_flap) * _beat)  # swept forward, more to brake
		w.rotation.x = -0.15 * flare


func _land() -> void:
	var to := _to
	walker.flying = false
	_wind.stop()
	for w in _wings:
		w.queue_free()
	_wings.clear()
	if _carpet != null:
		_carpet.queue_free()
		_carpet = null
	world.jump_to(to)  # onto its path near the middle, strolling on
	if _bird == CARPET:
		_sparkle_at(walker.global_position + Vector3.UP * 0.3)
	else:
		_feathers(walker.global_position + Vector3.UP * 1.0)
	print("flight: landed in %s" % to)
	if shots_dir != "":
		_after_landing.call_deferred()


func _after_landing() -> void:
	for i in 40:
		await get_tree().process_frame
	_shoot("%02d_landed" % _shot_n)
	get_tree().quit()


func _shoot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [shots_dir, name])
	_shot_n += 1


## The way: a straight line to the landing point, CLEAR_M over the highest ground near it, climbing from where
## you stand and gliding down to where you land.
func _plan(a: Vector3, b: Vector3, clear_m: float) -> void:
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var d := flat.length()
	var n := maxi(int(d / SAMPLE_M), 2)
	var step := d / n
	var side := flat.normalized().orthogonal() * AROUND_M if d > 0.01 else Vector2.ZERO
	var along := flat.normalized() * AROUND_M if d > 0.01 else Vector2.ZERO
	var high: Array[float] = []
	for i in n + 1:
		var c := Vector2(a.x, a.z).lerp(Vector2(b.x, b.z), float(i) / n)
		var g := -INF
		for o in [Vector2.ZERO, side, -side, along, -along]:
			g = maxf(g, world.ground_at(c.x + o.x, c.y + o.y))
		high.append(g)
	var clear := minf(clear_m, 8.0 + d * 0.35)  # a short hop does not go so high
	var w := maxi(int(LOOK_M / step), 1)
	var cruise: Array[float] = []
	for i in n + 1:
		var top := -INF
		for j in range(maxi(i - w, 0), mini(i + w, n) + 1):
			top = maxf(top, high[j])
		cruise.append(top + clear)
	for _pass in 2:  # smoothed, so it rises and sinks in long easy curves
		var smooth: Array[float] = []
		var k := maxi(w / 2, 1)
		for i in n + 1:
			var sum := 0.0
			var cnt := 0
			for j in range(maxi(i - k, 0), mini(i + k, n) + 1):
				sum += cruise[j]
				cnt += 1
			smooth.append(maxf(sum / cnt, high[i] + clear * 0.8))
		cruise = smooth
	var climb := clampf(d * 0.3, CLIMB_M.x, CLIMB_M.y)
	_pts = PackedVector3Array()
	_cum = PackedFloat32Array()
	_len = 0.0
	# the floor: over roofs and anything else solid along the line and a little either side, rising to each and
	# sinking after it no steeper than RAMP, so there are no sudden hops
	var o := flat.normalized().orthogonal() * 2.0 if d > 0.01 else Vector2.ZERO
	var lowest: Array[float] = []
	for i in n + 1:
		var c := Vector2(a.x, a.z).lerp(Vector2(b.x, b.z), float(i) / n)
		var f := -INF
		for q in [Vector2.ZERO, o, -o]:
			f = maxf(f, _solid_top(c.x + q.x, c.y + q.y) + 0.6)
		lowest.append(f)
	var drop := step * RAMP
	for i in range(1, n + 1):
		lowest[i] = maxf(lowest[i], lowest[i - 1] - drop)
	for i in range(n - 1, -1, -1):
		lowest[i] = maxf(lowest[i], lowest[i + 1] - drop)
	for i in n + 1:
		var t := float(i) / n
		var s := d * t
		var up := smoothstep(0.0, climb, s)
		var down := smoothstep(0.0, climb * 0.6, d - s)  # it comes down more steeply than it went up
		var x := lerpf(a.x, b.x, t)
		var z := lerpf(a.z, b.z, t)
		var y := lerpf(lerpf(a.y, b.y, t), cruise[i], minf(up, down))
		if i > 0 and i < n:
			y = maxf(y, lowest[i])
		var p := Vector3(x, y, z)
		if i > 0:
			_len += p.distance_to(_pts[i - 1])
		_pts.append(p)
		_cum.append(_len)


## The highest solid thing at (x, z): the ground, or a roof, wall or trunk over it.
func _solid_top(x: float, z: float) -> float:
	var g: float = world.ground_at(x, z)
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, g + 60.0, z), Vector3(x, g - 1.0, z))
	q.exclude = [walker.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return maxf(g, hit.position.y) if not hit.is_empty() else g


func _top() -> float:
	var best := 0.0
	for p in _pts:
		best = maxf(best, p.y - world.ground_at(p.x, p.z))
	return best


## The point `s` metres along the way.
func _at(s: float) -> Vector3:
	if _pts.size() < 2:
		return walker.global_position
	var lo := 0
	var hi := _cum.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if _cum[mid] <= s:
			lo = mid
		else:
			hi = mid
	var span := _cum[hi] - _cum[lo]
	return _pts[lo].lerp(_pts[hi], 0.0 if span <= 0.0 else (s - _cum[lo]) / span)


## A puff of feathers in the bird's colour.
func _feathers(at: Vector3) -> void:
	_puff_mat.albedo_color = _bird.get("feathers", Color(0.5, 0.5, 0.5))
	_puff.global_position = at
	_puff.restart()


## The two wings, on the camera: from the shoulders just below and beside the eye, swept out to the edges of
## the view, the long primaries splayed at the tips.
func _build_wings() -> void:
	for w in _wings:
		w.queue_free()
	_wings.clear()
	var camera: Camera3D = walker._camera
	for side in [1.0, -1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(side * 0.2, -0.34, -0.3)
		camera.add_child(pivot)
		var mi := MeshInstance3D.new()
		mi.mesh = _wing_mesh(side, _bird["span"])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = _bird["rough"]
		m.metallic_specular = 0.15  # matte feathers, no sheen of sky
		mi.material_override = m
		pivot.add_child(mi)
		_wings.append(pivot)
	if _bird["pale"] > 0.0:  # the barn owl's wings show ghostly pale in the dark: a faint light on them alone
		var glow := OmniLight3D.new()
		glow.position = Vector3(0.0, 0.1, -0.15)
		glow.omni_range = 1.6
		glow.light_energy = _bird["pale"]
		glow.light_color = Color(0.8, 0.85, 1.0)
		glow.light_specular = 0.0
		camera.add_child(glow)
		_wings.append(glow)


## One wing (x out to the side, -z forward): the arm, a row of coverts over it, the secondaries along its trailing
## edge and the primaries fanned out from the hand like fingers, gaps between their tips. Each feather is a
## blade, darker towards its tip; the upper side is the bird's top colour, the under side paler.
func _wing_mesh(side: float, span: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: Color = _bird["top"]
	var under: Color = _bird["under"]
	var tips: Color = _bird["tips"]
	var f := func(p: Vector3) -> Vector3: return Vector3(p.x * side * span, p.y, p.z * span)
	# the arm, shoulder to wrist
	var arm := [Vector3(0.0, 0.0, -0.06), Vector3(0.5, 0.03, -0.13), Vector3(0.5, 0.02, 0.05), Vector3(0.0, 0.0, 0.11)]
	for tri in [[0, 1, 2], [0, 2, 3]]:
		_tri(st, [f.call(arm[tri[0]]), f.call(arm[tri[1]]), f.call(arm[tri[2]])], [top, top, top], under)
	# the primaries: long fingers from the hand, fanned from back-and-out to out-and-forward
	for k in 7:
		var t := k / 6.0
		var root := Vector3(lerpf(0.44, 0.52, t), 0.025, lerpf(0.04, -0.1, t))
		var ang := lerpf(0.75, -0.18, t)  # radians from straight out towards the back
		var dir := Vector3(cos(ang), -0.06, sin(ang)).normalized()
		_blade(st, f, root, dir, lerpf(0.3, 0.44, sin(t * PI * 0.8)), 0.042, 0.02, top, tips, under, -0.003)
	# the secondaries along the trailing edge, pointing back
	for k in 9:
		var t := k / 8.0
		var root := Vector3(lerpf(0.03, 0.46, t), 0.01, lerpf(0.09, 0.03, t))
		var dir := Vector3(lerpf(0.08, 0.45, t), -0.04, 1.0).normalized()
		_blade(st, f, root, dir, lerpf(0.17, 0.21, t), 0.034, 0.03, top, tips.lerp(top, 0.4), under, -0.006)
	# the coverts: a scalloped row over the middle of the arm
	for k in 8:
		var t := k / 7.0
		var root := Vector3(lerpf(0.04, 0.46, t), 0.03, lerpf(-0.03, -0.08, t))
		_blade(st, f, root, Vector3(0.1, 0.0, 1.0).normalized(), 0.11, 0.032, 0.03, top.lightened(0.08), top, under,
				0.004)
	st.generate_normals()
	return st.commit()


## A feather: a blade from `root` along `dir`, `w0` wide at the root and `w1` near the rounded tip, `lift` up or
## down so the layers overlap the right way round.
func _blade(st: SurfaceTool, f: Callable, root: Vector3, dir: Vector3, length: float, w0: float, w1: float,
		c0: Color, c1: Color, under: Color, lift: float) -> void:
	var across := Vector3(-dir.z, 0.0, dir.x).normalized()
	var up := Vector3(0, lift, 0)
	var droop := Vector3(0, -0.04 * length, 0)  # each feather curves a little down at the tip
	var a: Vector3 = f.call(root + across * w0 + up)
	var b: Vector3 = f.call(root - across * w0 + up)
	var c: Vector3 = f.call(root + dir * length * 0.82 - across * w1 + up + droop * 0.7)
	var e: Vector3 = f.call(root + dir * length + up + droop)
	var g: Vector3 = f.call(root + dir * length * 0.82 + across * w1 + up + droop * 0.7)
	var mid := c0.lerp(c1, 0.8)
	_tri(st, [a, b, c], [c0, c0, mid], under)
	_tri(st, [a, c, g], [c0, mid, mid], under)
	_tri(st, [g, c, e], [mid, mid, c1], under)


## Both sides of a triangle: the upper in the given colours, the under side (wound the other way) paler.
func _tri(st: SurfaceTool, p: Array, cols: Array, under: Color) -> void:
	var lift := Vector3.UP * 0.001
	for i in 3:
		st.set_color(cols[i])
		st.add_vertex(p[i] + lift)
	for i in [0, 2, 1]:
		st.set_color(under.lerp(cols[i], 0.25))
		st.add_vertex(p[i] - lift)


## The carpet, under you as you sit at its back: a pivot at the eye, so it banks about where you are, the cloth
## below it, a trail of sparkles from its back edge. `glow`: its gold threads' glow (at night).
func _build_carpet(glow: float) -> void:
	var eye: float = _bird["eye"]
	_carpet = Node3D.new()
	_carpet.position = Vector3(0.0, eye, 0.0)
	walker.add_child(_carpet)
	var whole := CARPET_M.y + 2.0 * FRINGE_M
	var plane := PlaneMesh.new()
	plane.size = Vector2(CARPET_M.x, whole)
	plane.subdivide_width = 14
	plane.subdivide_depth = 44
	_carpet_mat = ShaderMaterial.new()
	_carpet_mat.shader = CARPET_SHADER
	_carpet_mat.set_shader_parameter("size_m", CARPET_M)
	_carpet_mat.set_shader_parameter("fringe", FRINGE_M / whole)
	_carpet_mat.set_shader_parameter("glow", glow)
	var cloth := MeshInstance3D.new()
	cloth.mesh = plane
	cloth.material_override = _carpet_mat
	cloth.position = Vector3(0.0, 0.02 - eye, CARPET_Z)
	cloth.extra_cull_margin = 0.5  # the waves lift it out of its plane
	_carpet.add_child(cloth)
	if glow > 0.0:  # at night it gives off a faint warm light of its own, enough to see its colours by
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0.0, 0.5 - eye, CARPET_Z)
		lamp.omni_range = 2.4
		lamp.light_energy = 0.4
		lamp.light_color = Color(1.0, 0.8, 0.5)
		lamp.light_specular = 0.0
		_carpet.add_child(lamp)
	var trail := _sparkles(140, 1.8, false)
	trail.position = Vector3(0.0, 0.02 - eye, CARPET_Z + whole * 0.5)
	_carpet.add_child(trail)
	trail.emitting = true


## Gold sparkles: a one-shot burst, or a trail left hanging in the air behind.
func _sparkles(amount: int, life: float, burst: bool) -> GPUParticles3D:
	var ps := GPUParticles3D.new()
	ps.amount = amount
	ps.lifetime = life
	ps.one_shot = burst
	ps.explosiveness = 0.9 if burst else 0.0
	ps.emitting = false
	ps.local_coords = false
	ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	if burst:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.9
		pm.direction = Vector3.UP
		pm.spread = 180.0
		pm.initial_velocity_min = 0.5
		pm.initial_velocity_max = 2.2
	else:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(CARPET_M.x * 0.5, 0.03, 0.08)
		pm.initial_velocity_min = 0.0
		pm.initial_velocity_max = 0.3
		pm.spread = 180.0
	pm.gravity = Vector3(0, -0.35, 0)
	pm.damping_min = 0.8
	pm.damping_max = 1.6
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.85, 0.45, 1.0))
	fade.add_point(0.4, Color(1.0, 0.7, 0.3, 0.8))
	fade.set_color(fade.get_point_count() - 1, Color(0.9, 0.5, 0.2, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	ps.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.06, 0.06)
	quad.material = _sparkle_mat
	ps.draw_pass_1 = quad
	return ps


func _sparkle_at(at: Vector3) -> void:
	_burst.global_position = at
	_burst.restart()


func _round_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.add_point(0.25, Color(1, 1, 1, 0.6))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 32
	tex.height = 32
	return tex


func _feather_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 32
	tex.height = 64
	return tex
