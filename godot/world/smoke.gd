extends Node3D
## Smoke from the houses' chimneys (house_placeholder.gd chimney_top): a thin plume of soft, lit puffs rising
## from each, leaning and drifting downwind (world.gd wind_now, WIND_DIR): straight up on a still morning, bent
## over in a breeze, torn along when it blows hard.
##
## How much there is follows the time of day (BY_HOUR: fires lit for breakfast and in the evening, banked low by
## day and at night) and the weather (BY_WEATHER: more on a grey, wet day), and each chimney draws a little
## differently. One ParticleProcessMaterial serves every chimney, so the wind is set once for all of them. The
## puffs are coloured like the haze (TINT), not lit as solid things, which would show them sooty and dark.

const PUFFS := 70  # per chimney, alive at once at full smoke
const LIFE_S := 12.0
const RISE_M_S := Vector2(0.45, 0.75)
const WIND_PUSH := 0.2  # m/s2 downwind, times wind_strength: well over in a breeze, flat out when blustery
const BUOYANCY := 0.02  # m/s2 upward
const PUFF_M := 2.4  # a puff's size when grown
const BY_HOUR := [[0.0, 0.25], [5.0, 0.25], [6.5, 1.0], [9.0, 0.9], [10.5, 0.35], [16.5, 0.35], [18.0, 0.85],
		[22.0, 0.8], [23.5, 0.25], [24.0, 0.25]]
const BY_WEATHER := {"fair": 1.0, "overcast": 1.15, "rain": 1.25, "fog": 1.1}
const UPDATE_S := 0.5
const TINT := 1.15  # the smoke's colour: the haze's light (world.gd fog_light_color and energy) times this

var world: Node3D  # world.gd: hour, weather, wind_now(), WIND_DIR

var _process_mat: ParticleProcessMaterial
var _mat: StandardMaterial3D
var _plumes := []  # [GPUParticles3D, how well its fire draws (0-1)]
var _wait := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_process_mat = _make_process()
	var mesh := _make_mesh()
	for section in world._sections.values():
		if not section.has_node("Buildings"):
			continue
		for house in section.get_node("Buildings").get_children():
			if not house.has_method("chimney_top"):
				continue
			var top: Vector3 = house.chimney_top()
			if top == Vector3.INF:
				continue
			var p := GPUParticles3D.new()
			p.amount = PUFFS
			p.lifetime = LIFE_S
			p.preprocess = LIFE_S  # already rising when it comes into view
			p.randomness = 0.4
			p.local_coords = false  # the puffs drift in the world, not with the chimney
			p.process_material = _process_mat
			p.draw_pass_1 = mesh
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			p.visibility_aabb = AABB(Vector3(-30, -2, -30), Vector3(60, 24, 60))
			p.position = house.to_global(top)
			add_child(p)
			_plumes.append([p, rng.randf_range(0.6, 1.0)])
	_update()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = UPDATE_S
		_update()


func _update() -> void:
	var w: float = world.wind_now()
	var dir: Vector2 = world.WIND_DIR
	_process_mat.gravity = Vector3(dir.x, 0.0, dir.y) * WIND_PUSH * w + Vector3(0, BUOYANCY, 0)
	var env: Environment = world._env  # lit like the haze: pale by day, warm at sunset, dark at night
	var c: Color = env.fog_light_color * env.fog_light_energy * TINT
	_mat.albedo_color = Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0))
	var level: float = _by_hour(world.hour) * BY_WEATHER.get(world.weather, 1.0)
	for plume in _plumes:
		var p: GPUParticles3D = plume[0]
		var amount := clampf(level * plume[1], 0.0, 1.0)
		p.amount_ratio = amount
		p.emitting = amount > 0.02


static func _by_hour(h: float) -> float:
	for k in range(1, BY_HOUR.size()):
		if h <= BY_HOUR[k][0]:
			var a: Array = BY_HOUR[k - 1]
			var b: Array = BY_HOUR[k]
			return lerpf(a[1], b[1], smoothstep(0.0, 1.0, (h - a[0]) / (b[0] - a[0])))
	return BY_HOUR[-1][1]


func _make_process() -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.15
	m.direction = Vector3.UP
	m.spread = 8.0
	m.initial_velocity_min = RISE_M_S.x
	m.initial_velocity_max = RISE_M_S.y
	m.damping_min = 0.02
	m.damping_max = 0.05
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.angular_velocity_min = -12.0
	m.angular_velocity_max = 12.0
	m.scale_min = 0.6
	m.scale_max = 1.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.12))
	grow.add_point(Vector2(0.35, 0.6))
	grow.add_point(Vector2(1.0, 1.0))
	var grow_tex := CurveTexture.new()
	grow_tex.curve = grow
	m.scale_curve = grow_tex
	var fade := Gradient.new()  # in quickly, thinning as it spreads, gone at the end
	fade.offsets = PackedFloat32Array([0.0, 0.08, 0.5, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.26), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0.0)])
	var fade_tex := GradientTexture1D.new()
	fade_tex.gradient = fade
	m.color_ramp = fade_tex
	m.turbulence_enabled = true  # a little wandering, so the plume is wispy rather than a straight column
	m.turbulence_noise_strength = 0.6
	m.turbulence_noise_scale = 5.0
	m.turbulence_influence_min = 0.03
	m.turbulence_influence_max = 0.08
	return m


func _make_mesh() -> QuadMesh:
	var puff := Gradient.new()  # a soft round puff
	puff.offsets = PackedFloat32Array([0.0, 0.3, 0.65, 1.0])
	puff.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.2), Color(1, 1, 1, 0)])
	puff.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	var tex := GradientTexture2D.new()
	tex.gradient = puff
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var mat := StandardMaterial3D.new()
	_mat = mat
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # coloured by _update, like the haze
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.8, 0.8, 0.82)
	mat.albedo_texture = tex
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	var quad := QuadMesh.new()
	quad.size = Vector2(PUFF_M, PUFF_M)
	quad.material = mat
	return quad
