extends Node3D
## Flying there (world.gd adds it; the destination picker's Shift+Enter, or Shift+click on the map), one of two
## ways (`way`, Tab in the picker switches it):
## - "bird": you turn into a bird, a rook by day or a barn owl after dark, and rise in a puff of feathers. Your
##   wings beat at the edges of the view: hard while climbing, in bursts as you glide, flared as you land.
## - "carpet": you sit cross-legged on a magic carpet (carpet.gdshader), lower and slower, its cloth rippling
##   in the wind of its going, its tassels streaming, a trail of gold sparkles behind; at night its gold
##   threads glow. It rises in a burst of sparkles and banks deeply into its turns.
## - "balloon": you stand in the wicker basket of a hot-air balloon (balloon.gdshader, flame.gdshader), the
##   striped envelope high over your head. The burner roars as it climbs and in blasts now and then after,
##   lighting the envelope from within (it glows at night); it is the slowest and the highest, turns lazily,
##   and the basket sways under it. At take-off you look up into the envelope as the burner fires.
## - "broom": you ride astride a knobbly ash broomstick, its handle running ahead of you with a lantern
##   swinging from its tip (lit at night). The fastest and most nimble: it skims just over the treetops,
##   swooping from side to side on its way, rolling hard into the turns and diving as it comes down, and rises
##   and lands in a whirl of autumn leaves.
## - "wisp": you become a will-o'-the-wisp, your body dissolving into blue-green motes, the world seen pale and
##   ghostly through your own light (wisp_veil.gdshader). A wisp floats ahead leading the way and a few small
##   ones drift round you; the way meanders, wavering from side to side and up and down over the trees, to a
##   faint glassy shimmer. As you land the motes gather into you again.
## - "thistle": you are a thistle seed adrift, hanging under the feathery white parasol of your down, other
##   seeds floating by. A thermal lifts you in a lazy spiral at the start; then you drift on the breeze, slow,
##   speeding and slackening with the gusts, swaying and bobbing, and sink softly down at the end.
## Either way you go straight to the section above the trees and come down onto its path where a jump would
## put you (world.gd _middle_of), on your own two feet again. The way keeps CLEAR_M over the highest ground
## near it (so it lifts over the
## hills and the mountain and drops into the hollows), smoothed so it never lurches. The mouse looks round as
## you fly; left alone the view drifts back to looking ahead and a little down. Space comes down at once,
## where you were going. While flying the walker is left alone (walker.gd `flying`), nothing is in reach of
## Q, and the sections flown over do not count as explored on the map (you never stood in them).

const SOUNDS := preload("res://world/sounds.gd")
const CARPET_SHADER := preload("res://world/carpet.gdshader")
const BALLOON_SHADER := preload("res://world/balloon.gdshader")
const FLAME_SHADER := preload("res://world/flame.gdshader")
const VEIL_SHADER := preload("res://world/wisp_veil.gdshader")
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
const LIFT_M := 22.0  # at take-off it rises this high (less for a short hop)...
const LIFT_RUN_M := 5.0  # ...within this far of where you stood
const RAMP := 0.7  # the steepest the way rises to clear a roof or sinks after it (rise per metre)
const BIRDS := {
	"rook": {"name": "a rook", "speed": 18.0, "flap_hz": 3.4, "lift": 0.11, "span": 0.9,
		"top": Color(0.065, 0.055, 0.05), "under": Color(0.11, 0.1, 0.095), "tips": Color(0.03, 0.027, 0.027),
		"rough": 0.9, "feathers": Color(0.05, 0.05, 0.07), "pale": 0.0},
	"owl": {"name": "a barn owl", "speed": 13.0, "flap_hz": 2.2, "lift": 0.08, "span": 1.0,
		"top": Color(0.78, 0.6, 0.36), "under": Color(0.96, 0.93, 0.86), "tips": Color(0.62, 0.5, 0.36),
		"rough": 0.85, "feathers": Color(0.93, 0.88, 0.78), "pale": 0.5},
}
const WAYS := ["bird", "carpet", "balloon", "broom", "wisp", "thistle"]  # Tab in the picker goes round them
const CARPET := {"name": "the magic carpet", "speed": 11.0, "clear": 24.0, "eye": 0.95, "look_down": -0.36,
	"bank": 1.4, "bob_m": 0.12, "bob_hz": 0.45, "wind": 0.6}
const CARPET_M := Vector2(1.3, 2.2)  # the woven part, across and along
const FRINGE_M := 0.12  # the tassels at each end
const CARPET_Z := -0.55  # the carpet's middle is this far ahead of where you sit
const BALLOON := {"name": "the balloon", "speed": 7.0, "clear": 40.0, "climb_k": 0.45, "look_down": -0.3,
	"bank": 0.0, "turn": 0.5, "wind": 0.35}
const BROOM := {"name": "the broomstick", "speed": 21.0, "clear": 27.0, "eye": 1.45, "look_down": -0.2,
	"bank": 1.8, "roll_max": 0.75, "turn": 2.6, "wind": 1.3, "weave": 9.0, "feathers": Color(0.66, 0.38, 0.13)}
## The broom's handle, from the end of its bristles' binding to its tip, as points below and round your eye
## (x right, y up, -z ahead), with its radius at each.
const HANDLE := [Vector4(0.0, -0.56, 0.95, 0.03), Vector4(0.0, -0.53, 0.45, 0.032), Vector4(0.0, -0.5, 0.0, 0.031),
	Vector4(0.0, -0.45, -0.6, 0.028), Vector4(0.01, -0.38, -1.15, 0.025), Vector4(0.0, -0.31, -1.6, 0.022)]
const WISP := {"name": "a will-o'-the-wisp", "speed": 13.0, "clear": 30.0, "look_down": -0.12, "bank": 0.6,
	"turn": 1.6, "wind": 0.25, "weave": 14.0, "rise": 3.0, "climb_k": 0.6}
const THISTLE := {"name": "a thistle seed", "speed": 8.0, "clear": 30.0, "look_down": -0.05, "bank": 0.3,
	"turn": 0.8, "wind": 0.55, "weave": 10.0, "rise": 4.0, "climb_k": 1.6, "spiral": 7.0, "gusty": true,
	"feathers": Color(0.95, 0.94, 0.9)}
const PAPPUS_R := 1.8  # the down's parasol: this far out...
const PAPPUS_H := Vector2(0.8, 0.5)  # ...from its hub this far over your eye down to its rim this high
const LEAD_M := 7.0  # the leading wisp floats this far ahead along the way
const WISP_COLOUR := Color(0.55, 1.0, 0.85)
const VEIL_S := 1.5  # the ghostly view fades in over this long, and out over the last VEIL_M
const VEIL_M := 15.0
const GRIP_Z := Vector2(-0.5, -0.9)  # the cord grip along the handle, where your hands hold it
const LANTERN_K := 1.6  # the lantern's size
const BASKET_M := Vector3(1.3, 1.05, 1.3)  # across, high, deep
const BASKET_Z := -0.1  # the basket's middle is this far ahead of where you stand
const BURNER_Y := 2.65  # the burner, over your head
const LOOK_UP := 0.95  # at take-off you look up this far (radians) into the envelope as the burner fires
## The envelope's outline from its mouth up (radius, height over the basket's floor), a dome on top of this.
const ENVELOPE := [Vector2(1.4, 4.6), Vector2(2.3, 6.0), Vector2(3.6, 7.6), Vector2(5.0, 9.4), Vector2(6.2, 11.2),
	Vector2(7.0, 13.0), Vector2(7.35, 14.6)]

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
var _rig: Node3D  # the balloon: basket, burner, ropes and envelope, at your feet
var _flame_mat: ShaderMaterial
var _envelope_mat: ShaderMaterial
var _burner_light: OmniLight3D
var _burner: AudioStreamPlayer
var _fire := 0.0  # the burner: 0 off, 1 blasting
var _fire_s := 0.0  # cruising: a blast every so often
var _broom: Node3D  # the broom's pivot, at the eye (it banks and pitches with you), the handle below it
var _lantern: Node3D  # hanging from the broom's tip, swinging
var _swing := Vector2.ZERO  # the lantern's swing (x forward and back, y side to side) and how fast it swings
var _swing_v := Vector2.ZERO
var _pitch := 0.0  # the broom's nose: down as it dives, up as it climbs
var _v_was := 0.0
var _veil: MeshInstance3D  # the wisp's ghostly view, just in front of the camera
var _veil_mat: ShaderMaterial
var _guide: Node3D  # the wisp leading the way
var _companions: Array[Node3D] = []  # small wisps drifting round you
var _wisp_snd: AudioStreamPlayer
var _motes: GPUParticles3D  # you dissolving into motes and gathering again
var _pappus: Node3D  # the thistledown's parasol over you, swaying
var _seeds: GPUParticles3D  # other seeds drifting round you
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
	_motes = _sparkles(160, 2.0, true, false)
	add_child(_motes)
	_wisp_snd = AudioStreamPlayer.new()
	_wisp_snd.stream = SOUNDS.stream("wisp")
	_wisp_snd.volume_db = -60.0
	add_child(_wisp_snd)
	_burner = AudioStreamPlayer.new()
	_burner.stream = SOUNDS.stream("burner")
	_burner.volume_db = -60.0
	add_child(_burner)


## The way it will fly next, said for the picker: "as a bird" / "on the magic carpet".
func way_name() -> String:
	return {"carpet": "on the magic carpet", "balloon": "in the balloon", "broom": "on the broomstick",
		"wisp": "as a will-o'-the-wisp", "thistle": "as thistledown"}.get(way, "as a bird")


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
		return "Here already: %s" % world.title_of(to)
	var day: bool = DAYLIGHT.light(world.hour)["sun"] > 0.0
	_bird = {"carpet": CARPET, "balloon": BALLOON, "broom": BROOM, "wisp": WISP, "thistle": THISTLE}.get(way,
			BIRDS["rook"] if day else BIRDS["owl"])
	_plan(walker.global_position, world._middle_of(sec), _bird.get("clear", CLEAR_M), _bird.get("climb_k", 1.0),
			_bird.get("weave", 0.0), _bird.get("rise", 0.0), _bird.get("spiral", 0.0))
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
	if _bird == BALLOON:
		_fire = 0.0
		_fire_s = 0.0
		_build_balloon(not day)
		_burner.play()
		return "The burner roars and the balloon lifts you away to %s" % world.title_of(to)
	if _bird == THISTLE:
		_build_thistle(not day)
		_feathers(walker.global_position + Vector3.UP * 1.2)  # a puff of down
		return "The breeze takes you, a thistle seed, away towards %s" % world.title_of(to)
	if _bird == WISP:
		_build_wisp(not day)
		_motes.global_position = walker.global_position + Vector3.UP * 1.0
		_motes.restart()
		_wisp_snd.play()
		return "You fade into a will-o'-the-wisp and drift away to %s" % world.title_of(to)
	if _bird == BROOM:
		_pitch = 0.0
		_v_was = 0.0
		_swing = Vector2.ZERO
		_swing_v = Vector2.ZERO
		_build_broom(not day)
		_feathers(walker.global_position + Vector3.UP * 0.6)  # a whirl of leaves
		return "You kick off on the broomstick for %s" % world.title_of(to)
	if _bird == CARPET:
		_build_carpet(0.0 if day else 0.55)
		_sparkle_at(walker.global_position + Vector3.UP * 0.4)
		return "The carpet rises beneath you, bound for %s" % world.title_of(to)
	_build_wings()
	_feathers(walker.global_position + Vector3.UP * 1.2)
	if _bird == BIRDS["owl"]:
		_hoot.play()
	return "You take wing as %s for %s" % [_bird["name"], world.title_of(to)]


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
	if _bird.get("gusty", false):  # carried on the breeze: faster in the gusts, slower in the lulls
		var gust: float = world.get("wind_gust") if world.get("wind_gust") != null else 1.0
		want *= (0.7 + 0.45 * (0.5 + 0.5 * sin(_t * 0.37) * sin(_t * 0.23 + 1.0))) * clampf(gust, 0.7, 1.4)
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
		walker.rotation.y = lerp_angle(walker.rotation.y, yaw, 1.0 - exp(-_bird.get("turn", TURN_RATE) * delta))
	var turning := angle_difference(_yaw_was, walker.rotation.y) / maxf(delta, 0.001)
	_yaw_was = walker.rotation.y
	var bank: float = _bird.get("bank", BANK)
	var roll_max: float = _bird.get("roll_max", 0.5)
	camera.rotation.z = lerpf(camera.rotation.z, clampf(turning * bank, -roll_max, roll_max), 1.0 - exp(-3.0 * delta))
	walker._idle_look += delta
	if walker._idle_look > IDLE_S:
		camera.rotation.y = lerp_angle(camera.rotation.y, 0.0, 1.0 - exp(-1.2 * delta))
		camera.rotation.x = lerpf(camera.rotation.x, _bird.get("look_down", LOOK_DOWN), 1.0 - exp(-1.2 * delta))
	var speed_k := clampf(_v / cruise, 0.0, 1.0)
	if _bird == BALLOON:
		_balloon(delta, ahead, left)
	elif _bird == BROOM:
		_ride(delta, ahead, turning)
	elif _bird == WISP:
		_drift(delta, left)
	elif _bird == THISTLE:
		_float(delta, ahead)
	elif carpet:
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
	if _rig != null:
		_rig.queue_free()
		_rig = null
	if _broom != null:
		_broom.queue_free()
		_broom = null
	if _veil != null:
		_veil.queue_free()
		_veil = null
		walker._camera.fov = 75.0
	if _guide != null:
		_guide.queue_free()
		_guide = null
	for c in _companions:
		c.queue_free()
	_companions.clear()
	if _pappus != null:
		_pappus.queue_free()
		_pappus = null
	if _seeds != null:
		_seeds.queue_free()
		_seeds = null
	_wisp_snd.stop()
	_burner.stop()
	world.jump_to(to)  # onto its path near the middle, strolling on
	if _bird == CARPET:
		_sparkle_at(walker.global_position + Vector3.UP * 0.3)
	elif _bird == WISP:  # the motes gather into you
		_motes.global_position = walker.global_position + Vector3.UP * 1.0
		_motes.restart()
	elif _bird != BALLOON:
		_feathers(walker.global_position + Vector3.UP * 1.0)  # feathers, or the broom's whirl of leaves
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
func _plan(a: Vector3, b: Vector3, clear_m: float, climb_k := 1.0, weave_m := 0.0, rise_m := 0.0,
		spiral_m := 0.0, lift := true) -> void:
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var d := flat.length()
	if spiral_m > 0.0 and d > 60.0:  # a thermal first: spiralling up, then on from the top of it
		var coil := _spiral(a, b, spiral_m, clampf(clear_m * 0.8, 12.0, 30.0))
		_plan(coil[-1], b, clear_m, climb_k, weave_m, rise_m, 0.0, false)
		var rest := _pts
		_pts = PackedVector3Array()
		_cum = PackedFloat32Array()
		_len = 0.0
		for p in coil.slice(0, coil.size() - 1) + Array(rest):
			if not _pts.is_empty():
				_len += p.distance_to(_pts[-1])
			_pts.append(p)
			_cum.append(_len)
		return
	var n := maxi(int(d / SAMPLE_M), 2)
	var step := d / n
	# where each point of the way is over the ground: on the straight line, or swooping from side to side of it
	# (`weave_m` at most, nothing at either end, a swoop every 90 m or so)
	var across := flat.normalized().orthogonal() if d > 0.01 else Vector2.ZERO
	var swoops := clampi(roundi(d / 90.0), 1, 8)
	var amp := weave_m * minf(1.0, d / 150.0)
	var xz: Array[Vector2] = []
	for i in n + 1:
		var t := float(i) / n
		# the swaying grows slowly from the start (sin^2), so it climbs clear of the trees first
		xz.append(Vector2(a.x, a.z).lerp(Vector2(b.x, b.z), t) + across * amp * sin(PI * t * swoops) * sin(PI * t) ** 2.0)
	var side := flat.normalized().orthogonal() * AROUND_M if d > 0.01 else Vector2.ZERO
	var along := flat.normalized() * AROUND_M if d > 0.01 else Vector2.ZERO
	var high: Array[float] = []
	for i in n + 1:
		var c := xz[i]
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
	var climb := clampf(d * 0.3 * climb_k, CLIMB_M.x, CLIMB_M.y * climb_k)  # a balloon goes up more steeply
	_pts = PackedVector3Array()
	_cum = PackedFloat32Array()
	_len = 0.0
	# the floor: over roofs and anything else solid along the line and a little either side, rising to each and
	# sinking after it no steeper than RAMP, so there are no sudden hops
	var o := flat.normalized().orthogonal() * 2.0 if d > 0.01 else Vector2.ZERO
	var lowest: Array[float] = []
	for i in n + 1:
		var c := xz[i]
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
		var x := xz[i].x
		var z := xz[i].y
		var y := lerpf(lerpf(a.y, b.y, t), cruise[i], minf(up, down))
		y += rise_m * sin(PI * t * swoops * 1.3 + 0.7) * minf(up, down)  # wavering up and down as it goes
		if lift and s < d * 0.5:  # lifting off nearly straight up, clear of the trees round where you stood, before going on
			y = maxf(y, a.y + minf(LIFT_M, clear * 0.7) * smoothstep(0.0, LIFT_RUN_M, s))
		if i > 0 and i < n:
			y = maxf(y, lowest[i])
		var p := Vector3(x, y, z)
		if i > 0:
			_len += p.distance_to(_pts[i - 1])
		_pts.append(p)
		_cum.append(_len)


## A thermal's spiral from `a`: round and up `height` in 1.25 turns or more, `radius` across, leaving it heading
## for `b`; kept over trunks and roofs.
func _spiral(a: Vector3, b: Vector3, radius: float, height: float) -> Array[Vector3]:
	var to_b := Vector2(b.x - a.x, b.z - a.z).normalized()
	var centre := Vector2(a.x, a.z) + to_b.orthogonal() * radius
	var start := (Vector2(a.x, a.z) - centre).angle()
	# turning one way round, the heading at angle th is (-sin th, cos th): find where it first points at b
	var leave := to_b.angle() - PI * 0.5
	var turns := start + TAU * 1.25
	var end := leave
	while end < turns:
		end += TAU
	var steps := maxi(int((end - start) * radius / SAMPLE_M), 8)
	var out: Array[Vector3] = []
	for i in steps + 1:
		var t := float(i) / steps
		var th := lerpf(start, end, t)
		var p := centre + Vector2(cos(th), sin(th)) * radius
		var y := a.y + height * smoothstep(0.0, 1.0, minf(t * 1.6, 1.0)) * 0.6 + height * 0.4 * t
		if i > 0:
			y = maxf(y, _solid_top(p.x, p.y) + 0.6)
		out.append(Vector3(p.x, y, p.y))
	return out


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


## Adrift as thistledown: the parasol swaying over you like a pendulum and turning slowly, the view swaying
## with it, the other seeds drifting along round you.
func _float(delta: float, ahead: Vector3) -> void:
	var camera: Camera3D = walker._camera
	var sway := Vector2(0.06 * sin(_t * 0.9), 0.08 * sin(_t * 0.67 + 1.3))
	_pappus.rotation = Vector3(sway.x, _pappus.rotation.y + delta * 0.25, sway.y)
	camera.rotation.z = lerpf(camera.rotation.z, sway.y * 0.6, 1.0 - exp(-2.0 * delta))
	_seeds.global_position = walker.global_position + Vector3.UP * 1.5


## The thistledown: its parasol over your head (fine white filaments radiating from a hub, rising to its rim,
## each with feathery hairs along it) and the other seeds drifting round you. `night`: the down catches a
## little of the light, a faint glow.
func _build_thistle(night: bool) -> void:
	_pappus = Node3D.new()
	_pappus.position = Vector3(0.0, walker.EYE_HEIGHT + PAPPUS_H.x, 0.0)
	walker.add_child(_pappus)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var eye := Vector3(0.0, -PAPPUS_H.x, 0.0)  # the camera, below the hub
	var plumes := 30
	for k in plumes:  # feathery plumes arching out and down from the hub, like the ribs of a parasol
		var ang := TAU * (k + rng.randf_range(-0.4, 0.4)) / plumes
		var reach := PAPPUS_R * rng.randf_range(0.8, 1.05)
		var out := Vector3(cos(ang), 0.0, sin(ang))
		var drop := (PAPPUS_H.y - PAPPUS_H.x) * rng.randf_range(0.85, 1.15)
		var segs := 6
		for i in segs:
			var t0 := float(i) / segs
			var t1 := float(i + 1) / segs
			var a := out * reach * t0 + Vector3.UP * drop * t0 * t0
			var b := out * reach * t1 + Vector3.UP * drop * t1 * t1
			_plume(st, a, b, lerpf(0.01, 0.09, t0), lerpf(0.01, 0.09, t1), t0, t1, eye)
	st.generate_normals()
	var down := MeshInstance3D.new()
	down.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.97, 0.96, 0.92)
	m.albedo_texture = _plume_texture()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.6
	m.rim_enabled = true  # silky down shines at its edges against the light
	m.rim = 0.6
	m.backlight_enabled = true
	m.backlight = Color(0.8, 0.78, 0.7)
	if night:
		m.emission_enabled = true
		m.emission = Color(0.75, 0.8, 0.9)
		m.emission_energy_multiplier = 0.25
	down.material_override = m
	down.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	down.extra_cull_margin = 1.0
	_pappus.add_child(down)
	var hub := MeshInstance3D.new()
	var bead := SphereMesh.new()
	bead.radius = 0.035
	bead.height = 0.07
	hub.mesh = bead
	hub.material_override = _plain(Color(0.55, 0.45, 0.3), 0.7)
	_pappus.add_child(hub)
	# the other seeds, floating along with you on the same breeze
	_seeds = GPUParticles3D.new()
	_seeds.amount = 110
	_seeds.lifetime = 12.0
	_seeds.preprocess = 12.0
	_seeds.local_coords = false
	_seeds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seeds.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 80, 120))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(9.0, 4.0, 9.0)
	pm.direction = Vector3(0.0, 0.3, 0.0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.6
	pm.gravity = Vector3(0.0, -0.05, 0.0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 6.0
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.add_point(0.15, Color(1, 1, 1, 0.9))
	fade.add_point(0.85, Color(1, 1, 1, 0.9))
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	_seeds.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.45, 0.45)
	var sm := StandardMaterial3D.new()
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.vertex_color_use_as_albedo = true
	sm.albedo_texture = _down_texture()
	sm.albedo_color = Color(1.0, 0.99, 0.95)
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # bright in the light, as down in sunshine is
	if night:
		sm.albedo_color = Color(0.45, 0.5, 0.6)
	quad.material = sm
	_seeds.draw_pass_1 = quad
	add_child(_seeds)
	_seeds.global_position = walker.global_position + Vector3.UP * 1.5
	_seeds.emitting = true


## A piece of a plume from `a` to `b` (`t0`..`t1` of the way along it), `wa` and `wb` wide, turned flat to `eye`
## so it never shows edge-on; the texture (_plume_texture) draws its shaft and barbs.
func _plume(st: SurfaceTool, a: Vector3, b: Vector3, wa: float, wb: float, t0: float, t1: float, eye: Vector3) -> void:
	var dir := (b - a).normalized()
	var side := dir.cross((a + b) * 0.5 - eye).normalized()
	var pts := [a - side * wa, a + side * wa, b + side * wb, a - side * wa, b + side * wb, b - side * wb]
	var uvs := [Vector2(0, t0), Vector2(1, t0), Vector2(1, t1), Vector2(0, t0), Vector2(1, t1), Vector2(0, t1)]
	for i in 6:
		st.set_uv(uvs[i])
		st.add_vertex(pts[i])


## A plume of down: a fine shaft up the middle (v along it, from the hub at 0 to the rim at 1) and silky barbs
## slanting out from it, longer and fainter towards the rim.
func _plume_texture() -> ImageTexture:
	var w := 64
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var v := float(y) / (h - 1)
		for x in w:
			var u := absf((x + 0.5) / w - 0.5) * 2.0  # 0 at the shaft, 1 at the edges
			var shaft := clampf(1.0 - u / 0.07, 0.0, 1.0) * 0.9
			var phase := fposmod(v * 34.0 - u * 1.6, 1.0)
			var barb := smoothstep(0.0, 0.12, phase) * smoothstep(0.42, 0.18, phase)  # soft-edged barbs, no shimmer
			var reach := lerpf(0.4, 1.0, v)  # the barbs reach further out towards the rim
			barb *= clampf(1.0 - u / reach, 0.0, 1.0) * lerpf(0.55, 0.3, v)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(maxf(shaft, barb), 0.0, 1.0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## A seed's down seen from afar: a soft white star of fine rays round a bright middle.
func _down_texture() -> ImageTexture:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var c := Vector2(x + 0.5, y + 0.5) / size - Vector2(0.5, 0.5)
			var r := c.length() * 2.0
			var rays := pow(absf(cos(c.angle() * 9.0)), 6.0)
			var a := clampf((1.0 - r) * (0.25 + 0.75 * rays), 0.0, 1.0) + clampf(1.0 - r * 6.0, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## Drifting as a wisp: the ghostly view fading in and out, the view breathing a little wider and narrower, the
## leading wisp bobbing ahead along the way (on to where you land at the end), the small ones circling you.
func _drift(delta: float, left: float) -> void:
	var camera: Camera3D = walker._camera
	var k := minf(_t / VEIL_S, 1.0) * clampf(left / VEIL_M, 0.0, 1.0)
	_veil_mat.set_shader_parameter("strength", k)
	camera.fov = 75.0 + 2.5 * sin(_t * 0.9) * k
	_wisp_snd.volume_db = linear_to_db(maxf(k, 0.001)) - 6.0
	var lead := _at(minf(_s + LEAD_M, _len)) + Vector3.UP * 1.6
	var bob := Vector3(0.5 * sin(_t * 1.3), 0.45 * sin(_t * 2.1), 0.0)
	_guide.global_position = _guide.global_position.lerp(lead + walker.global_basis * bob, 1.0 - exp(-4.0 * delta))
	_guide.scale = Vector3.ONE * (1.0 + 0.12 * sin(_t * 5.3) * sin(_t * 3.1))  # its flame flickers
	var eye := walker.global_position + Vector3.UP * 1.5
	for i in _companions.size():
		var ph := TAU * i / _companions.size()
		var r := 2.6 + 0.8 * sin(_t * 0.7 + ph)
		var ang := _t * (0.5 + 0.12 * i) + ph
		_companions[i].global_position = eye + Vector3(cos(ang) * r, 0.8 * sin(_t * 1.1 + ph * 2.0), sin(ang) * r)


## The wisp's things: the veil on the camera, the leading wisp (a glowing orb with a trail of motes and, more
## so at night, a light of its own) and three small wisps round you. `night`: their light is brighter.
func _build_wisp(night: bool) -> void:
	var camera: Camera3D = walker._camera
	_veil = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.6, 0.4)
	_veil.mesh = quad
	_veil_mat = ShaderMaterial.new()
	_veil_mat.shader = VEIL_SHADER
	_veil_mat.render_priority = -1  # drawn before the wisps, so they shine through it unveiled
	_veil.material_override = _veil_mat
	_veil.position = Vector3(0.0, 0.0, -0.12)
	_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_veil.extra_cull_margin = 16.0
	camera.add_child(_veil)
	_guide = _orb(1.0, night)
	_guide.global_position = walker.global_position + walker.global_basis * Vector3(0.0, 1.6, -3.0)
	var trail := _sparkles(90, 1.6, false, false)
	(trail.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(0.12, 0.12, 0.12)
	_guide.add_child(trail)
	trail.emitting = true
	var light := OmniLight3D.new()
	light.omni_range = 10.0 if night else 5.0
	light.light_energy = 1.4 if night else 0.4
	light.light_color = WISP_COLOUR
	light.light_specular = 0.2
	_guide.add_child(light)
	for i in 3:
		_companions.append(_orb(0.45, night))


## A wisp: a soft glow round a bright core, both always facing you.
func _orb(size: float, night: bool) -> Node3D:
	var orb := Node3D.new()
	add_child(orb)
	for layer in [[1.4, 0.35 if night else 0.55], [0.45, 1.0]]:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * size * layer[0]
		mi.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_texture = _round_texture()
		m.albedo_color = WISP_COLOUR.lightened(0.5 if layer[0] < 1.0 else 0.0) * layer[1]
		m.no_depth_test = false
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orb.add_child(mi)
	return orb


## The broomstick in flight: it rolls with the view, its nose dips as it dives and lifts as it climbs (and the
## view with it, while the mouse is left alone), the lantern at its tip swinging out on the turns and back and
## forth as it speeds up and slows.
func _ride(delta: float, ahead: Vector3, turning: float) -> void:
	var camera: Camera3D = walker._camera
	camera.position.y = _bird["eye"]
	var flat := maxf(Vector2(ahead.x, ahead.z).length(), 1.0)
	_pitch = lerpf(_pitch, clampf(atan(ahead.y / flat) * 0.9, -0.45, 0.4), 1.0 - exp(-2.5 * delta))
	if walker._idle_look > IDLE_S:
		camera.rotation.x = lerpf(camera.rotation.x, _bird["look_down"] + _pitch * 0.8, 1.0 - exp(-2.0 * delta))
	# rolled about the view's own axis (as the camera is), so it stays put in the view as you roll, only its
	# nose rising and dipping against it
	var look := camera.rotation.x
	_broom.basis = Basis(Vector3.RIGHT, look) * Basis(Vector3.BACK, camera.rotation.z) * Basis(Vector3.RIGHT, _pitch - look)
	var accel := (_v - _v_was) / maxf(delta, 0.001)
	_v_was = _v
	var want := Vector2(clampf(accel * 0.04, -0.6, 0.6), clampf(turning * _v * 0.03, -0.9, 0.9))
	want += Vector2(0.05 * sin(_t * 2.1), 0.06 * sin(_t * 1.7))  # it never quite hangs still
	_swing_v += ((want - _swing) * 30.0 - _swing_v * 3.0) * delta
	_swing += _swing_v * delta
	_lantern.rotation = Vector3(_swing.x, 0.0, _swing.y)


## The broomstick, under and ahead of you: a pivot at the eye, so it banks and pitches about where you are; the
## handle (a knobbly ash shaft along HANDLE with a cord grip ahead of your hands), the bristles bound at its
## back end, the lantern hanging from a hook at its tip. `night`: the lantern is lit.
func _build_broom(night: bool) -> void:
	_broom = Node3D.new()
	_broom.position = Vector3(0.0, _bird["eye"], 0.0)
	walker.add_child(_broom)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ash := Color(0.34, 0.23, 0.13)
	var grip := Color(0.2, 0.14, 0.09)
	var rings := 64
	var sides := 10
	var pts: Array[Vector3] = []
	var rad: Array[float] = []
	for i in rings + 1:  # sampled along HANDLE, knots here and there
		var t := float(i) / rings * (HANDLE.size() - 1)
		var k := mini(int(t), HANDLE.size() - 2)
		var h: Vector4 = (HANDLE[k] as Vector4).lerp(HANDLE[k + 1], t - k)
		pts.append(Vector3(h.x, h.y, h.z))
		var knot := 0.006 * maxf(0.0, sin(i * 2.7) * sin(i * 0.9)) ** 4.0 * 3.0
		rad.append(h.w + knot)
	var cols: Array[Color] = []
	for i in rings + 1:
		var z := pts[i].z
		var c := ash.darkened(0.12 * (0.5 + 0.5 * sin(i * 1.9)))  # the grain darker and lighter along it
		if z < GRIP_Z.x and z > GRIP_Z.y:  # the cord grip, wound round and round
			c = grip.lightened(0.15 if i % 2 == 0 else 0.0)
		cols.append(c)
	for i in rings:
		var dir := (pts[i + 1] - pts[i]).normalized()
		var u := dir.cross(Vector3.UP).normalized()
		var v := u.cross(dir)
		for j in sides:
			var q := []
			for di in [0, 1]:
				for dj in [0, 1]:
					var ang := TAU * float(j + dj) / sides
					q.append(pts[i + di] + (u * cos(ang) + v * sin(ang)) * rad[i + di])
			for idx in [0, 1, 3, 0, 3, 2]:
				st.set_color(cols[i + (1 if idx >= 2 else 0)])
				st.add_vertex(q[idx])
	# the bristles: a sheaf of straws bound to its back end, spreading out behind
	var back: Vector4 = HANDLE[0]
	var root := Vector3(back.x, back.y, back.z)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 90:
		var ang := rng.randf() * TAU
		var r0 := rng.randf_range(0.0, 0.04)
		var spread := rng.randf_range(0.08, 0.2)
		var a := root + Vector3(cos(ang) * r0, sin(ang) * r0, -0.05)
		var b := root + Vector3(cos(ang) * spread, sin(ang) * spread * 0.8 - 0.03, rng.randf_range(0.65, 0.85))
		var w := (b - a).cross(Vector3(cos(ang), sin(ang), 0.0)).normalized() * 0.008
		var straw := Color(0.72, 0.6, 0.33).darkened(rng.randf_range(0.0, 0.3))
		for p in [a - w, a + w, b + w, a - w, b + w, b - w]:
			st.set_color(straw)
			st.add_vertex(p)
	for z in [0.98, 1.08]:  # the cord binding them
		for j in sides:
			var a0 := TAU * j / sides
			var a1 := TAU * (j + 1) / sides
			var r := 0.052
			var p0 := root + Vector3(cos(a0) * r, sin(a0) * r, z - back.z)
			var p1 := root + Vector3(cos(a1) * r, sin(a1) * r, z - back.z)
			for p in [p0, p1, p1 + Vector3(0, 0, 0.035), p0, p1 + Vector3(0, 0, 0.035), p0 + Vector3(0, 0, 0.035)]:
				st.set_color(grip)
				st.add_vertex(p)
	st.generate_normals()
	var shaft := MeshInstance3D.new()
	shaft.mesh = st.commit()
	var wood := StandardMaterial3D.new()
	wood.vertex_color_use_as_albedo = true
	wood.vertex_color_is_srgb = true
	wood.roughness = 0.8
	wood.cull_mode = BaseMaterial3D.CULL_DISABLED
	shaft.material_override = wood
	_broom.add_child(shaft)
	_build_arms()
	# the lantern, hung from a hook at the tip
	var tip: Vector4 = HANDLE[-1]
	_lantern = Node3D.new()
	_lantern.position = Vector3(tip.x, tip.y - 0.02, tip.z + 0.06)
	_broom.add_child(_lantern)
	var iron := _plain(Color(0.12, 0.11, 0.1), 0.5, 0.7)
	var ring := MeshInstance3D.new()
	var bail := TorusMesh.new()
	bail.inner_radius = 0.018
	bail.outer_radius = 0.026
	ring.mesh = bail
	ring.rotation.z = PI * 0.5
	ring.position.y = -0.03
	ring.material_override = iron
	_lantern.add_child(ring)
	_lantern.scale = Vector3.ONE * LANTERN_K
	var body := Node3D.new()
	body.position.y = -0.14
	_lantern.add_child(body)
	for part in [[Vector3(0.085, 0.012, 0.085), 0.055], [Vector3(0.085, 0.012, 0.085), -0.055]]:
		var plate := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[0]
		plate.mesh = bm
		plate.position.y = part[1]
		plate.material_override = iron
		body.add_child(plate)
	var cap := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.008
	cone.bottom_radius = 0.05
	cone.height = 0.05
	cap.mesh = cone
	cap.position.y = 0.085
	cap.material_override = iron
	body.add_child(cap)
	for c in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.008, 0.11, 0.008)
		post.mesh = pm
		post.position = Vector3(c.x * 0.038, 0.0, c.y * 0.038)
		post.material_override = iron
		body.add_child(post)
	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.07, 0.1, 0.07)
	glass.mesh = gm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(1.0, 0.85, 0.55, 0.55)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.roughness = 0.15
	if night:
		gmat.emission_enabled = true
		gmat.emission = Color(1.0, 0.7, 0.35)
		gmat.emission_energy_multiplier = 2.5
	glass.material_override = gmat
	body.add_child(glass)
	if night:
		var light := OmniLight3D.new()
		light.omni_range = 4.5
		light.light_energy = 0.9
		light.light_color = Color(1.0, 0.72, 0.4)
		light.shadow_enabled = false
		body.add_child(light)


## Your arms reaching forward to the grip in gloved hands, the left ahead of the right: sleeves of green wool
## from below your shoulders, a fist of brown leather round the handle with the thumb over it.
func _build_arms() -> void:
	var wool := _plain(Color(0.16, 0.24, 0.17), 0.95)
	var glove := _plain(Color(0.3, 0.18, 0.1), 0.6)
	for hand in [[-1.0, GRIP_Z.y + 0.1], [1.0, GRIP_Z.x - 0.08]]:
		var side: float = hand[0]
		var z: float = hand[1]
		var k := clampf((z - HANDLE[2].z) / (HANDLE[-1].z - HANDLE[2].z), 0.0, 1.0)
		var on: Vector4 = (HANDLE[2] as Vector4).lerp(HANDLE[-1], k)
		var at := Vector3(on.x + side * 0.012, on.y + 0.02, z)
		var fist := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.5
		ball.height = 1.0
		fist.mesh = ball
		fist.scale = Vector3(0.1, 0.085, 0.12)
		fist.position = at
		fist.material_override = glove
		_broom.add_child(fist)
		var thumb := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.014
		cap.height = 0.07
		thumb.mesh = cap
		thumb.rotation.x = PI * 0.5
		thumb.position = at + Vector3(-side * 0.01, 0.038, -0.03)
		thumb.material_override = glove
		_broom.add_child(thumb)
		var shoulder := Vector3(side * 0.26, -0.42, 0.02)
		var wrist := at + Vector3(side * 0.03, 0.01, 0.07)
		var sleeve := MeshInstance3D.new()
		var arm := CylinderMesh.new()
		arm.top_radius = 0.034
		arm.bottom_radius = 0.042
		arm.height = shoulder.distance_to(wrist)
		sleeve.mesh = arm
		sleeve.material_override = wool
		var up := (shoulder - wrist).normalized()
		var x := up.cross(Vector3.UP).normalized()
		sleeve.transform = Transform3D(Basis(x, up, x.cross(up)).orthonormalized(), (shoulder + wrist) * 0.5)
		_broom.add_child(sleeve)


## The balloon in flight: the basket swaying a little under the envelope, the burner blasting as it climbs and
## now and then as it cruises (the flame, its light on the envelope and the basket, its roar), quiet as it
## comes down to land; at take-off, unless you move the mouse, you look up into the envelope.
func _balloon(delta: float, ahead: Vector3, left: float) -> void:
	var camera: Camera3D = walker._camera
	_rig.rotation.x = 0.022 * sin(_t * 0.8)
	_rig.rotation.z = 0.03 * sin(_t * 0.55 + 1.0)
	camera.rotation.z = _rig.rotation.z
	var target := 0.0
	if _t < 4.0 or ahead.y > 0.8:
		target = 1.0
	elif left > SLOW_M * 2.0:
		_fire_s -= delta
		if _fire_s <= -1.8:  # a blast of a couple of seconds every eight or so
			_fire_s = randf_range(6.0, 9.0)
		target = 1.0 if _fire_s < 0.0 else 0.0
	_fire = move_toward(_fire, target, delta * 5.0)
	var flicker := 0.85 + 0.15 * sin(_t * 31.0) * sin(_t * 17.0)
	_flame_mat.set_shader_parameter("fire", _fire)
	_envelope_mat.set_shader_parameter("fire", _fire * flicker)
	_burner_light.light_energy = 2.5 * _fire * flicker
	_burner.volume_db = linear_to_db(maxf(_fire, 0.001)) - 3.0
	if _t < 3.5 and walker._idle_look >= _t - 0.01:  # the mouse untouched since take-off: looking up
		camera.rotation.x = lerpf(camera.rotation.x, LOOK_UP, 1.0 - exp(-2.0 * delta))
	elif _t < 6.0 and walker._idle_look >= _t - 0.01:
		camera.rotation.x = lerpf(camera.rotation.x, _bird["look_down"], 1.0 - exp(-1.5 * delta))


## The balloon, built round you where you stand: the wicker basket with its leather rim, the uprights holding
## the burner over your head, its flame and light, the ropes up to the envelope's mouth and the envelope
## itself (a lathe of ENVELOPE with a dome on top). `night`: the burner's light shows through the envelope.
func _build_balloon(night: bool) -> void:
	_rig = Node3D.new()
	walker.add_child(_rig)
	var c := Vector3(0.0, 0.0, BASKET_Z)
	var hx := BASKET_M.x * 0.5
	var hz := BASKET_M.z * 0.5
	var top := BASKET_M.y
	var wicker := ShaderMaterial.new()
	wicker.shader = BALLOON_SHADER
	wicker.set_shader_parameter("part", 0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		for v in [a, b, b + Vector3.UP * top, a, b + Vector3.UP * top, a + Vector3.UP * top]:
			st.add_vertex(v)
	for v in [corners[0], corners[2], corners[1], corners[0], corners[3], corners[2]]:
		st.add_vertex(v + Vector3.UP * 0.02)
	st.generate_normals()
	var basket := MeshInstance3D.new()
	basket.mesh = st.commit()
	basket.material_override = wicker
	basket.position = c
	_rig.add_child(basket)
	var leather := _plain(Color(0.24, 0.14, 0.08), 0.6)
	var steel := _plain(Color(0.55, 0.56, 0.58), 0.35, 0.8)
	var rope := _plain(Color(0.62, 0.53, 0.38), 0.95)
	for i in 4:  # the padded rim
		var a: Vector3 = c + corners[i] + Vector3.UP * top
		var b: Vector3 = c + corners[(i + 1) % 4] + Vector3.UP * top
		_rod(a, b, 0.045, leather)
	var frame: Array[Vector3] = []
	for i in 4:  # the uprights, from the basket's corners to the frame round the burner
		var k: Vector3 = corners[i]
		var f := c + Vector3(k.x * 0.45, BURNER_Y, k.z * 0.45)
		frame.append(f)
		_rod(c + k * 0.93 + Vector3.UP * top, f, 0.013, leather)
	for i in 4:
		_rod(frame[i], frame[(i + 1) % 4], 0.02, steel)
	for k in 3:  # the burner: a coil of steel pipe, open in the middle, so from below you see the flame through it
		var jet := MeshInstance3D.new()
		var coil := TorusMesh.new()
		coil.inner_radius = 0.09 + 0.012 * k
		coil.outer_radius = 0.12 + 0.012 * k
		jet.mesh = coil
		jet.material_override = steel
		jet.position = c + Vector3.UP * (BURNER_Y + 0.05 * k)
		_rig.add_child(jet)
	var flame := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.03
	cone.bottom_radius = 0.17
	cone.height = 2.0
	cone.radial_segments = 16
	cone.rings = 8
	flame.mesh = cone
	_flame_mat = ShaderMaterial.new()
	_flame_mat.shader = FLAME_SHADER
	flame.material_override = _flame_mat
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.position = c + Vector3.UP * (BURNER_Y + 1.0)
	flame.extra_cull_margin = 1.0
	_rig.add_child(flame)
	_burner_light = OmniLight3D.new()
	_burner_light.position = c + Vector3.UP * (BURNER_Y + 0.8)
	_burner_light.omni_range = 16.0
	_burner_light.light_color = Color(1.0, 0.6, 0.3)
	_burner_light.light_energy = 0.0
	_rig.add_child(_burner_light)
	# the envelope
	var outline: Array[Vector2] = []
	outline.assign(ENVELOPE)
	var crown: Vector2 = ENVELOPE[-1]
	for k in range(1, 11):
		var ang := k / 10.0 * PI * 0.5
		outline.append(Vector2(crown.x * cos(ang), crown.y + crown.x * sin(ang)))
	var along: Array[float] = [0.0]
	for i in range(1, outline.size()):
		along.append(along[i - 1] + outline[i].distance_to(outline[i - 1]))
	var segs := 48
	var est := SurfaceTool.new()
	est.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size() - 1:
		for j in segs:
			var q := []
			for di in [0, 1]:
				for dj in [0, 1]:
					var o: Vector2 = outline[i + di]
					var ang := TAU * float(j + dj) / segs
					q.append([Vector3(o.x * cos(ang), o.y, o.x * sin(ang)), Vector2(float(j + dj) / segs, along[i + di] / along[-1])])
			for idx in [0, 2, 3, 0, 3, 1]:
				est.set_uv(q[idx][1])
				est.add_vertex(q[idx][0])
	est.generate_normals()
	var envelope := MeshInstance3D.new()
	envelope.mesh = est.commit()
	_envelope_mat = ShaderMaterial.new()
	_envelope_mat.shader = BALLOON_SHADER
	_envelope_mat.set_shader_parameter("part", 1)
	_envelope_mat.set_shader_parameter("glow", 1.0 if night else 0.2)
	envelope.material_override = _envelope_mat
	envelope.position = c
	_rig.add_child(envelope)
	var mouth: Vector2 = ENVELOPE[0]
	for j in 16:  # the cables from the frame up to the mouth, four from each corner
		var ang := TAU * (j + 0.5) / 16.0
		var m := c + Vector3(mouth.x * cos(ang), mouth.y, mouth.x * sin(ang))
		var f: Vector3 = frame[0]
		for fc in frame:
			if fc.distance_to(m) < f.distance_to(m):
				f = fc
		_rod(f, m, 0.008, rope)


func _plain(colour: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


## A rod (a strut, a rope) from `a` to `b` in the balloon's rig.
func _rod(a: Vector3, b: Vector3, radius: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = a.distance_to(b)
	cyl.radial_segments = 8
	cyl.rings = 1
	mi.mesh = cyl
	mi.material_override = mat
	_rig.add_child(mi)
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(side, up, side.cross(up)).orthonormalized(), (a + b) * 0.5)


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
func _sparkles(amount: int, life: float, burst: bool, gold := true) -> GPUParticles3D:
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
	if gold:
		fade.set_color(0, Color(1.0, 0.85, 0.45, 1.0))
		fade.add_point(0.4, Color(1.0, 0.7, 0.3, 0.8))
		fade.set_color(fade.get_point_count() - 1, Color(0.9, 0.5, 0.2, 0.0))
	else:  # the wisp's motes, blue-green
		fade.set_color(0, Color(0.8, 1.0, 0.95, 1.0))
		fade.add_point(0.4, Color(0.45, 1.0, 0.8, 0.8))
		fade.set_color(fade.get_point_count() - 1, Color(0.2, 0.6, 0.9, 0.0))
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
