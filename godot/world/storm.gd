extends Node3D
## Thunderstorms: while it rains hard, lightning strikes now and then somewhere round about, and its thunder
## follows as late as the strike is far (sound covers about 343 m a second).
##
## Not every rain is a storm: when the weather turns to rain, it is stormy one time in STORM_CHANCE (always,
## if the weather was set on the command line, `--weather=rain`). A strike flickers two or three times
## (FLICKERS): a light from high over the strike lights the ground (FLASH_ENERGY, no shadows, so it costs
## little), and the clouds that way light up (sky.gdshader flash). Close strikes are bright and crack
## (sounds thunder_near); far ones are a dim glow and a low roll (thunder_far). The thunder comes from the
## strike's side.
##
## The sounds: sounds.gd. Screenshots and benches have no storm (world.gd adds this with the sounds).

const SOUNDS := preload("res://world/sounds.gd")

const STORM_CHANCE := 0.5
const STORM_FROM := 0.75  # how hard it must rain (weather.gd "rain", 0-1) before lightning can strike
const EVERY_S := Vector2(12.0, 45.0)  # between chances of a strike, at the storm's height
const FAR_M := Vector2(300.0, 6000.0)  # how far off it strikes
const NEAR_M := 1500.0  # closer than this it cracks (thunder_near)
const SOUND_M_S := 343.0
const FLASH_ENERGY := 3.0  # the light on the ground from a strike close by
const FLASH_SKY := 2.5  # how bright the clouds light up, close by
const DAY_BOOST := 2.0  # by day (the sky as bright as a rainy noon's, DAY_SKY) a flash is this much brighter
const DAY_SKY := 0.6  # again, so it still shows against the daylight
const FLASH_COLOR := Color(0.82, 0.86, 1.0)
const FLICKERS := [[0.0, 1.0], [0.09, 0.55], [0.2, 0.8], [0.34, 0.3]]  # [seconds in, how bright]; each dies away
const FLICKER_S := 0.045  # (FLICKER_S) and the later ones are only sometimes there
const THUNDER_DB := -3.0  # at NEAR_M; louder closer (up to 0 dB), quieter further
const FAR_DB := -3.0  # and the far roll a little quieter again

var world: Node3D  # world.gd: weather, weather_now(), weather_drifts, _sky_mat

var _light: DirectionalLight3D
var _stormy := false
var _was_weather := ""
var _wait := 0.0
var _strike_t := -1.0  # seconds since the strike now flashing (-1: none)
var _flickers := []  # this strike's [seconds in, how bright]
var _bright := 0.0  # this strike's brightness (falls off with distance)
var _pending := []  # thunder on its way: [seconds until it arrives, distance m, direction (unit, flat)]


func _ready() -> void:
	_light = DirectionalLight3D.new()
	_light.light_color = FLASH_COLOR
	_light.shadow_enabled = false
	_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY  # the sky is lit by flash, not as by a sun
	_light.visible = false
	add_child(_light)
	_was_weather = world.weather
	_stormy = world.weather == "rain"
	if world.weather_drifts:
		_stormy = _stormy and randf() < STORM_CHANCE
	_wait = randf_range(3.0, EVERY_S.x)


func _process(delta: float) -> void:
	if world.weather != _was_weather:
		_was_weather = world.weather
		_stormy = world.weather_name() == "rain" and randf() < STORM_CHANCE
	var storm := smoothstep(STORM_FROM, 1.0, world.weather_now()["rain"]) if _stormy else 0.0
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(EVERY_S.x, EVERY_S.y)
		if randf() < storm:
			strike(randf_range(FAR_M.x, FAR_M.y))
	_flash(delta)
	for i in range(_pending.size() - 1, -1, -1):
		_pending[i][0] -= delta
		if _pending[i][0] <= 0.0:
			_thunder(_pending[i][1], _pending[i][2])
			_pending.remove_at(i)


## Lightning strikes `distance` m away, in a random direction: it flashes now and thunders later.
func strike(distance: float) -> void:
	var a := randf() * TAU
	var dir := Vector3(cos(a), 0.0, sin(a))
	_bright = clampf(1.6 * NEAR_M / (NEAR_M + distance), 0.15, 1.0)  # full within ~600 m, a third at 6 km
	_bright *= 1.0 + DAY_BOOST * clampf(world._env.background_energy_multiplier / DAY_SKY, 0.0, 1.0)
	_flickers = [FLICKERS[0]]
	for k in range(1, FLICKERS.size()):
		if randf() < 0.65:
			_flickers.append([FLICKERS[k][0] + randf_range(-0.02, 0.03), FLICKERS[k][1] * randf_range(0.6, 1.1)])
	_strike_t = 0.0
	# the light comes from high over the strike (a directional light shines along its -z)
	var from := (dir * 0.6 + Vector3.UP).normalized()
	_light.basis = Basis.looking_at(-from, Vector3.UP if absf(from.y) < 0.99 else Vector3.FORWARD)
	world._sky_mat.set_shader_parameter("flash_dir", (dir + Vector3(0, 0.35, 0)).normalized())
	_pending.append([distance / SOUND_M_S, distance, dir])


func _flash(delta: float) -> void:
	if _strike_t < 0.0:
		return
	_strike_t += delta
	var b := 0.0
	for f in _flickers:
		var since: float = _strike_t - f[0]
		if since >= 0.0:
			b = maxf(b, f[1] * exp(-since / FLICKER_S))
	b *= _bright
	_light.light_energy = FLASH_ENERGY * b
	_light.visible = b > 0.005
	world._sky_mat.set_shader_parameter("flash", FLASH_SKY * b)
	if _strike_t > float(_flickers[-1][0]) + FLICKER_S * 6.0:
		_strike_t = -1.0
		_light.visible = false
		world._sky_mat.set_shader_parameter("flash", 0.0)


func _thunder(distance: float, dir: Vector3) -> void:
	var near := distance < NEAR_M
	var s := SOUNDS.stream("thunder_near" if near else "thunder_far")
	var camera := get_viewport().get_camera_3d()
	if s == null or camera == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED  # loudness set here, by the distance
	p.volume_db = minf(THUNDER_DB + 10.0 * log(NEAR_M / distance) / log(10.0), 0.0) + (0.0 if near else FAR_DB)
	p.pitch_scale = randf_range(0.88, 1.08) * (1.0 if near else 0.92)
	p.position = camera.global_position + dir * 40.0  # from its side
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
