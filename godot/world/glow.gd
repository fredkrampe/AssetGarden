extends Node3D
## The walker's glow (L): a warm, faintly shimmering light carried with you, for finding your way at night.
## A child of the walker's camera, so it lights where you look:
## - a wide, soft-edged spot (SPOT_ANGLE each side of straight ahead, tipped down a little) lights the way ahead
##   and to either side out to SPOT_RANGE_M, casting soft shadows;
## - a small aura (an omni light just below and ahead of the eyes) lights the ground round your feet and the
##   nearest things beside you;
## - a few golden motes drift up in front of you and fade, so it reads as magic rather than a torch.
## Its brightness breathes very slowly (SHIMMER) and its colour drifts between gold and amber. It fades in and
## out over FADE_S. It works by day too, where the sun drowns it.

const GOLD := Color(1.0, 0.76, 0.44)
const AMBER := Color(1.0, 0.62, 0.34)
const SPOT_ENERGY := 2.4
const SPOT_RANGE_M := 16.0
const SPOT_ANGLE := 52.0  # degrees each side of the middle: the sides as well as the front
const SPOT_TILT := -14.0  # degrees: tipped down towards the path ahead
const AURA_ENERGY := 1.0
const AURA_RANGE_M := 6.5
const SHIMMER := 0.07  # how much the brightness breathes
const FADE_S := 0.9
const MOTES := 26

var lit := false

var _level := 0.0  # 0 dark .. 1 fully lit (eased towards lit)
var _t := 0.0
var _spot: SpotLight3D
var _aura: OmniLight3D
var _motes: CPUParticles3D
var _mote_mat: StandardMaterial3D


func _ready() -> void:
	_spot = SpotLight3D.new()
	_spot.position = Vector3(0.0, 0.15, 0.25)  # just above and behind the eyes: no hard hot spot in the face
	_spot.rotation_degrees.x = SPOT_TILT
	_spot.spot_range = SPOT_RANGE_M
	_spot.spot_angle = SPOT_ANGLE
	_spot.spot_angle_attenuation = 0.55  # a soft rim rather than a torch's hard edge
	_spot.spot_attenuation = 1.2
	_spot.shadow_enabled = true
	_spot.shadow_blur = 2.0
	_spot.light_specular = 0.3
	add_child(_spot)

	_aura = OmniLight3D.new()
	_aura.position = Vector3(0.0, -0.7, -0.6)
	_aura.omni_range = AURA_RANGE_M
	_aura.omni_attenuation = 1.4
	_aura.shadow_enabled = false
	_aura.light_specular = 0.2
	add_child(_aura)

	_mote_mat = StandardMaterial3D.new()
	_mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mote_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_mote_mat.vertex_color_use_as_albedo = true
	_mote_mat.albedo_texture = _dot()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.045, 0.045)
	quad.material = _mote_mat
	_motes = CPUParticles3D.new()
	_motes.mesh = quad
	_motes.amount = MOTES
	_motes.lifetime = 4.5
	_motes.local_coords = false  # they stay where they rose as you walk on
	_motes.position = Vector3(0.0, -0.7, -2.2)  # out ahead and below the eyes, never up against them
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(2.2, 0.6, 1.0)
	_motes.direction = Vector3.UP
	_motes.spread = 60.0
	_motes.initial_velocity_min = 0.03
	_motes.initial_velocity_max = 0.15
	_motes.gravity = Vector3(0.0, 0.06, 0.0)
	_motes.scale_amount_min = 0.5
	_motes.scale_amount_max = 1.2
	var ramp := Gradient.new()  # fade in, glow, fade out
	ramp.set_offset(0, 0.0)
	ramp.set_color(0, Color(1.0, 0.65, 0.25, 0.0))
	ramp.set_offset(1, 1.0)
	ramp.set_color(1, Color(0.9, 0.45, 0.15, 0.0))
	ramp.add_point(0.25, Color(1.0, 0.7, 0.3, 0.75))
	ramp.add_point(0.7, Color(0.95, 0.55, 0.2, 0.5))
	_motes.color_ramp = ramp
	_motes.emitting = false
	add_child(_motes)
	_apply()


## Lit at once (screenshots), rather than fading in.
func light_now() -> void:
	lit = true
	_level = 1.0
	_motes.emitting = true
	_apply()


func _process(delta: float) -> void:
	_t += delta
	var to := 1.0 if lit else 0.0
	if _level != to or lit:
		_level = move_toward(_level, to, delta / FADE_S)
		_apply()
	if _motes.emitting != lit:
		_motes.emitting = lit


func _apply() -> void:
	var on := _level > 0.0
	_spot.visible = on
	_aura.visible = on
	if not on:
		return
	var e := smoothstep(0.0, 1.0, _level) * (1.0 + SHIMMER * sin(_t * 1.3) + SHIMMER * 0.6 * sin(_t * 3.1 + 1.7))
	var colour := GOLD.lerp(AMBER, 0.5 + 0.5 * sin(_t * 0.4))
	_spot.light_color = colour
	_aura.light_color = colour
	_spot.light_energy = SPOT_ENERGY * e
	_aura.light_energy = AURA_ENERGY * e


## A soft round dot for the motes.
static func _dot() -> ImageTexture:
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length() / (n / 2.0)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)
