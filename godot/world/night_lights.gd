extends Node
## Lights in the dark: windows that light up in the evening, and the street lamps.
##
## - Windows (house_placeholder.gd panes): each has its own evening, lit from some time between 19:36 and
##   21:12 until some time between 21:48 and 00:30, so the village lights up and goes to bed a window at a
##   time. About a third stay dark all night (nobody in that room), and a few light up again early in the
##   morning. A tavern's ground floor is lit all evening, until 01:00.
## - Lamps (LAMPS, by asset id): a warm light and a glow where the flame is, lit with daylight.gd "lamps"
##   (from sunset to sunrise). Lantern motes (the fairy lights round Stag Summit's stag, the will-o'-wisps over
##   the mires) give a faint, short light of their own, enough to pick out what they hang round.
##
## When a window is lit is worked out from where it is, so it is the same every evening and in screenshots.

const DAYLIGHT := preload("res://world/daylight.gd")
## asset id -> where the flame is (the prop's frame), the light's energy and range, and the halo's radius
const LAMPS := {
	"lamp_lantern": [Vector3(0.32, 1.85, 0.0), 1.6, 9.0, 0.2],
	"lantern_mote": [Vector3(0.0, 0.2, 0.0), 0.7, 6.0, 0.12],
}
const LAMP_COLOR := Color(1.0, 0.70, 0.38)
const WINDOW_COLOR := Color(1.0, 0.66, 0.34)
const WINDOW_ENERGY := 1.6
const DARK_ROOMS := 0.35  # this share of windows stays dark
const EARLY_RISERS := 0.2  # this share lights up again before dawn, 04:40 to 05:50
const CHECK_S := 0.5

var world: Node3D  # world.gd: its sections and the hour

var _windows := []  # [MeshInstance3D, the glass material, evening on, evening off, early riser, tavern]
var _lit_mat: StandardMaterial3D
var _lamps := []  # [OmniLight3D, glow MeshInstance3D, energy]
var _glow_mat: StandardMaterial3D
var _glow_on_mat: StandardMaterial3D  # a lantern lit by hand in daylight (interactions.gd)
var _lamps_lit := false  # the lamps are lit (dusk to dawn); when this turns, lanterns lit or put out by hand go back
var _wait := 0.0


func _ready() -> void:
	_lit_mat = StandardMaterial3D.new()
	_lit_mat.albedo_color = Color(0.25, 0.18, 0.10)
	_lit_mat.emission_enabled = true
	_lit_mat.emission = WINDOW_COLOR
	_lit_mat.emission_energy_multiplier = WINDOW_ENERGY
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD  # a halo round the lantern (its glass is solid)
	_glow_mat.albedo_color = Color(LAMP_COLOR.r, LAMP_COLOR.g, LAMP_COLOR.b, 0.0)
	_glow_on_mat = _glow_mat.duplicate()
	_glow_on_mat.albedo_color.a = 0.35
	for grid in world._sections:
		var section: Node3D = world._sections[grid]
		if section.has_node("Buildings"):
			for house in section.get_node("Buildings").get_children():
				if "panes" in house:
					_find_windows(house)
		if section.has_node("Props"):
			for prop in section.get_node("Props").get_children():
				var id := prop.scene_file_path.get_file().get_basename()
				if LAMPS.has(id):
					_add_lamp(prop, LAMPS[id])
	_update()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = CHECK_S
		_update()


func _find_windows(house: Node3D) -> void:
	var tavern := String(house.name).to_lower().contains("tavern")
	for pane in house.panes:
		var at: Vector3 = pane.global_position
		var r := _hash(at, 1.0)
		if r < DARK_ROOMS and not tavern:
			continue
		var ground := at.y - house.global_position.y < 3.0
		var on := 19.6 + _hash(at, 2.0) * 1.6
		var off := 21.8 + _hash(at, 3.0) * 2.7
		var pub := tavern and ground
		if pub:
			on = 19.5
			off = 25.0
		_windows.append([pane, pane.material_override, on, off, _hash(at, 4.0) < EARLY_RISERS, pub])


func _add_lamp(prop: Node3D, lamp: Array) -> void:
	var flame: Vector3 = lamp[0]
	var light := OmniLight3D.new()
	light.position = flame
	light.light_color = LAMP_COLOR
	light.omni_range = lamp[2]
	light.omni_attenuation = 1.4
	light.visible = false
	prop.add_child(light)
	var glow := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = lamp[3]
	ball.height = lamp[3] * 2.0
	glow.mesh = ball
	glow.material_override = _glow_mat
	glow.position = flame
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.visible = false
	prop.add_child(glow)
	_lamps.append([light, glow, lamp[1]])


func _update() -> void:
	var h: float = world.hour
	var lamps: float = DAYLIGHT.light(h)["lamps"]
	var turned := (lamps > 0.01) != _lamps_lit
	_lamps_lit = lamps > 0.01
	for lamp in _lamps:
		# a lantern lit or put out by hand (the prop's "lamp" meta, "on" or "off") stays so till dusk or dawn
		var prop: Node = lamp[0].get_parent()
		if turned and prop.has_meta("lamp"):
			prop.remove_meta("lamp")
		var hand: String = prop.get_meta("lamp", "")
		var k := 1.0 if hand == "on" else (0.0 if hand == "off" else lamps)
		lamp[0].visible = k > 0.01
		lamp[0].light_energy = lamp[2] * k
		lamp[1].visible = k > 0.01
		lamp[1].material_override = _glow_on_mat if hand == "on" else _glow_mat
	_glow_mat.albedo_color.a = 0.35 * lamps
	for w in _windows:
		var lit: bool = _within(h, w[2], w[3]) or (w[4] and _within(h, 4.67, 5.83))
		var mat: Material = _lit_mat if lit else w[1]
		if w[0].material_override != mat:
			w[0].material_override = mat


## Shows a lantern lit or put out by hand at once (interactions.gd), not at the next check.
func relight() -> void:
	_update()


## Whether `h` is between `from` and `to` hours, which may run past midnight (to above 24).
static func _within(h: float, from: float, to: float) -> bool:
	return (h >= from and h < to) or (h + 24.0 >= from and h + 24.0 < to)


## 0-1, the same for the same place and salt.
static func _hash(at: Vector3, salt: float) -> float:
	return fposmod(sin(at.x * 12.9898 + at.y * 78.233 + at.z * 37.719 + salt * 4.1414) * 43758.5453, 1.0)
