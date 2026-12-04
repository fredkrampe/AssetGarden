extends CanvasLayer
## The info panel (world.gd adds it; I shows it, I again hides it): the section you are in and its description,
## then the time and day, the sun or moon, the weather, the wind, how wet the ground is, what you can hear,
## where you stand (in the section and in the world), which way you face, the slope underfoot, how you are
## moving, how far you have walked and how many sections you have seen, and the frame rate. It fades in and
## out, and updates a few times a second. Walked distance and sections seen are counted while it is hidden too.

const DAYLIGHT := preload("res://world/daylight.gd")
const SEASONS := preload("res://world/seasons.gd")

const UPDATE_S := 0.2
const FADE_S := 0.18
const WIDTH := 390.0
const KEY_W := 92.0  # the row names' column, the same in every group so the values line up
const BG := Color(0.05, 0.07, 0.06, 0.74)
const EDGE := Color(1.0, 1.0, 1.0, 0.10)
const TITLE := Color(0.97, 0.94, 0.86)
const SUBTLE := Color(0.72, 0.74, 0.70)
const KEY := Color(0.86, 0.74, 0.48)  # a warm gold for the row names
const VALUE := Color(0.94, 0.95, 0.92)
const HEAD := Color(0.55, 0.70, 0.58)  # the group headings
# the parts of the day (by the hour they begin), as daylight.gd LIGHT_KEYS has them
const PARTS := [[0.0, "night"], [4.4, "first light"], [5.4, "sunrise"], [7.0, "morning"], [12.0, "midday"],
		[14.0, "afternoon"], [19.0, "golden hour"], [19.8, "sunset"], [20.6, "dusk"], [21.6, "night"]]
const COMPASS := ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]

var world: Node  # world.gd: set before adding to the tree
var walker: CharacterBody3D  # walker.gd

var _panel: PanelContainer
var _title: Label
var _cell: Label
var _desc: Label
var _values := {}  # row name -> its value Label
var _wait := 0.0
var _shown := false
var _tween: Tween
var _walked_m := 0.0
var _last_pos := Vector3.INF
var _seen := {}  # section names walked into


func _ready() -> void:
	layer = 10
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = BG
	style.border_color = EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(18)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 8
	_panel.add_theme_stylebox_override("panel", style)
	_panel.position = Vector2(20, 20)
	_panel.custom_minimum_size.x = WIDTH
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_panel.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	_title = _label(24, TITLE)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	_cell = _label(13, SUBTLE)
	_cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_cell)
	_desc = _label(14, SUBTLE)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size.x = WIDTH
	box.add_child(_desc)

	for group in [["Time and weather", ["Time", "Season", "Sun", "Weather", "Wind", "Ground", "Hearing"]],
			["Where you are", ["In section", "In world", "Height", "Facing", "Underfoot"]],
			["The walk", ["Moving", "Heading for", "Walked", "Seen", "Frame rate"]]]:
		box.add_child(_gap(6))
		var head := _label(12, HEAD)
		head.text = group[0].to_upper()
		box.add_child(head)
		var rule := ColorRect.new()
		rule.color = Color(HEAD, 0.35)
		rule.custom_minimum_size.y = 1
		box.add_child(rule)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 2)
		box.add_child(grid)
		for row in group[1]:
			var k := _label(15, KEY)
			k.text = row
			k.custom_minimum_size.x = KEY_W
			grid.add_child(k)
			var v := _label(15, VALUE)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			grid.add_child(v)
			_values[row] = v
	box.add_child(_gap(6))
	var foot := _label(12, Color(SUBTLE, 0.7))
	foot.text = "I to hide"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(foot)

	_panel.modulate.a = 0.0
	_panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_I:
		toggle()


## Show the panel, or hide it if it is showing.
func toggle() -> void:
	_shown = not _shown
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if _shown:
		_refresh()
		_panel.visible = true
		_tween.tween_property(_panel, "modulate:a", 1.0, FADE_S)
	else:
		_tween.tween_property(_panel, "modulate:a", 0.0, FADE_S)
		_tween.tween_callback(func() -> void: _panel.visible = false)


func _process(delta: float) -> void:
	if walker == null:
		return
	var p := walker.global_position
	if _last_pos != Vector3.INF:
		var step := Vector2(p.x - _last_pos.x, p.z - _last_pos.z).length()
		if step < 5.0:  # not a jump (a respawn, say)
			_walked_m += step
	_last_pos = p
	var sec: Node3D = world.section_at(p.x, p.z)
	if sec != null:
		_seen[sec.section_name] = true
	if not _shown:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = UPDATE_S
		_refresh()


func _refresh() -> void:
	var p := walker.global_position
	var sec: Node3D = world.section_at(p.x, p.z)
	if sec != null:
		_title.text = String(sec.section_name).capitalize()
		var grid := Vector2i(roundi(sec.position.x / 48.0), -roundi(sec.position.z / 48.0))
		_cell.text = "cell %d, %d" % [grid.x, grid.y]
		_desc.text = world.descriptions.get(sec.section_name, "")
	else:
		_title.text = "Beyond the paths"
		_cell.text = ""
		_desc.text = "Out on the hills past the edge of the built world."
	_desc.visible = _desc.text != ""

	var hour: float = world.hour
	var clock_note := ""
	if world._hurry_to >= 0.0:
		clock_note = "  · hurrying on"
	elif not world.clock_runs:
		clock_note = "  · clock stopped"
	_show_row("Time", "%s  · %s  · day %d%s" % [world.clock(), _part(DAYLIGHT.solar(hour)), world.day, clock_note])
	_show_row("Season", "%s  · sunrise %s, sunset %s" % [_upper_first(SEASONS.label(world.season())),
			_clock(DAYLIGHT.rise_h), _clock(DAYLIGHT.set_h)])

	var w: Dictionary = world.weather_now()
	var elev := DAYLIGHT.sun_elevation(hour)
	if elev > 0.0:
		var bearing := DAYLIGHT.sun_bearing(hour)
		_show_row("Sun", "%d° up in the %s" % [roundi(elev), _compass(bearing)])
	else:
		var phase := DAYLIGHT.moon_phase(DAYLIGHT.moon_age(world.day, hour))
		var moon := "%s hidden by cloud" % phase if w["cover"] > 0.9 else "%s in the %s" % [phase, _compass(DAYLIGHT.MOON.x)]
		if phase == "new moon":
			moon = "new moon: no moonlight"
		_show_row("Sun", "set, %d° below  · %s" % [roundi(-elev), moon])

	var turned: float = world.weather_turned()
	if turned < 1.0 and world.weather_was != world.weather:
		_show_row("Weather", "%s, turning %s (%d%%)" % [world.weather_name(world.weather_was).capitalize(),
				world.weather_name(), roundi(turned * 100.0)])
	else:
		_show_row("Weather", "%s  · cloud %d%%" % [world.weather_name().capitalize(), roundi(w["cover"] * 100.0)])
	var wind: float = world.wind_now()
	_show_row("Wind", "%s (%.1f)%s" % [_wind_word(wind), wind, "  · set with G" if world.wind_is_set() else ""])
	_show_row("Ground", _ground_word())
	_show_row("Hearing", _hearing(hour, w, sec))

	if sec != null:
		var lx := p.x - sec.position.x
		var lz := p.z - sec.position.z
		_show_row("In section", "x %+.1f  z %+.1f  · %s" % [lx, lz, _where_in_tile(lx, lz)])
		var slope := _slope(sec, lx, lz)
		var lake := _lake_at(p)
		_show_row("Underfoot", ("wading in the %s" % lake.replace("_", " ")) if lake != "" \
				else "%s ground, %d° slope" % [_slope_word(slope), roundi(slope)])
	else:
		_show_row("In section", "—")
		_show_row("Underfoot", "—")
	_show_row("In world", "x %+.1f  z %+.1f" % [p.x, p.z])
	_show_row("Height", "%.1f m" % p.y)
	var camera := get_viewport().get_camera_3d()
	var fwd := -camera.global_basis.z if camera != null else -walker.global_basis.z
	var heading := fposmod(rad_to_deg(atan2(fwd.x, -fwd.z)), 360.0)
	var pitch := rad_to_deg(asin(clampf(fwd.y, -1.0, 1.0)))
	var look := ""
	if pitch > 20.0:
		look = ", looking up"
	elif pitch < -20.0:
		look = ", looking down"
	_show_row("Facing", "%s (%03d°)%s" % [_compass(heading), roundi(heading), look])

	var speed := Vector2(walker.velocity.x, walker.velocity.z).length()
	var how := "strolling the path" if walker.auto else "walking where you like"
	if speed < 0.05:
		how = "standing" + (" on the path" if walker.auto else "")
	elif speed > 4.0:
		how = "running" if not walker.auto else "hurrying along the path"
	_show_row("Moving", "%s  · %.1f m/s" % [how, speed])
	var to: String = world.destination
	var left: float = world.route_left_m(walker)
	_show_row("Heading for", "nowhere in particular" if to == "" else (to.capitalize() + (": here" if world.arrived else
			  "  · %s to go" % (("%.1f km" % (left / 1000.0)) if left >= 1000.0 else "%d m" % roundi(left)))))
	_show_row("Walked", ("%.2f km" % (_walked_m / 1000.0)) if _walked_m >= 1000.0 else "%d m" % roundi(_walked_m))
	_show_row("Seen", "%d of %d sections" % [_seen.size(), world.descriptions.size()])
	_show_row("Frame rate", "%d fps" % roundi(Engine.get_frames_per_second()))


func _show_row(row: String, text: String) -> void:
	_values[row].text = text


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


static func _part(hour: float) -> String:
	var name := "night"
	for part in PARTS:
		if hour >= part[0]:
			name = part[1]
	return name


static func _compass(bearing: float) -> String:
	return COMPASS[int(round(fposmod(bearing, 360.0) / 22.5)) % 16]


static func _wind_word(w: float) -> String:
	if w < 0.25:
		return "still"
	if w < 0.7:
		return "light airs"
	if w < 1.15:
		return "a breeze"
	if w < 1.6:
		return "a fresh breeze"
	return "blustery"


## The ground: snow lying, frost, or how wet it is.
func _ground_word() -> String:
	var s: Dictionary = world.season_now
	var snow: float = s.get("snow_now", 0.0)
	if snow > 0.6:
		return "deep in snow"
	if snow > 0.15:
		return "a thin snow lying"
	if float(s.get("frost_now", 0.0)) > 0.3:
		return "white with frost"
	return _wet_word(world.wet)


## An hour as on a clock, e.g. "07:45".
static func _clock(h: float) -> String:
	var minutes := int(round(h * 60.0)) % 1440
	return "%02d:%02d" % [minutes / 60, minutes % 60]


static func _wet_word(wet: float) -> String:
	if wet < 0.05:
		return "dry"
	if wet < 0.35:
		return "damp"
	if wet < 0.75:
		return "wet"
	return "soaked, with puddles"


static func _slope_word(deg: float) -> String:
	if deg < 4.0:
		return "level"
	if deg < 12.0:
		return "gently sloping"
	if deg < 22.0:
		return "sloping"
	return "steep"


## Whereabouts in the 48 m tile (x, z local): "the middle", "the north-east corner", "near the west edge"...
static func _where_in_tile(x: float, z: float) -> String:
	var ns := "north" if z < -8.0 else ("south" if z > 8.0 else "")
	var ew := "west" if x < -8.0 else ("east" if x > 8.0 else "")
	if ns == "" and ew == "":
		return "the middle"
	if ns != "" and ew != "":
		return "the %s-%s" % [ns, ew]
	var edge := absf(z) > 18.0 or absf(x) > 18.0
	return ("near the %s edge" if edge else "the %s side") % (ns + ew)


## The slope of the ground at (x, z) in the section, in degrees.
static func _slope(sec: Node3D, x: float, z: float) -> float:
	var d := 0.5
	var gx: float = (sec.height_at(x + d, z) - sec.height_at(x - d, z)) / (2.0 * d)
	var gz: float = (sec.height_at(x, z + d) - sec.height_at(x, z - d)) / (2.0 * d)
	return rad_to_deg(atan(Vector2(gx, gz).length()))


## The lake you are standing in (its name), or "".
func _lake_at(p: Vector3) -> String:
	for lake in world.lakes:
		var r: Array = lake["rect"]
		if p.x >= r[0] and p.x <= r[2] and p.z >= r[1] and p.z <= r[3] and p.y < float(lake["level"]) - 0.05:
			return lake["name"]
	return ""


## What you can hear now: the wildlife for the time of day as the weather lets it (daylight.gd sound, weather.gd
## birds and crickets), and the rain.
func _hearing(hour: float, w: Dictionary, sec: Node3D) -> String:
	var s := DAYLIGHT.sound(hour)
	var heard: Array[String] = []
	var birds: float = maxf(s["birds"], s["chorus"]) * w["birds"]
	if s["chorus"] * w["birds"] > 0.5:
		heard.append("the dawn chorus")
	elif birds > 0.25:
		var woods := sec != null and String(sec.theme).contains("woods")
		heard.append("woodland birds" if woods else "birdsong")
	if s["crickets"] * w["crickets"] > 0.3:
		heard.append("crickets")
	if s["owls"] * w["crickets"] > 0.4:
		heard.append("owls")
	if world.snowing() > 0.5:
		pass  # snow falls silently
	elif w["rain"] > 0.6:
		heard.append("heavy rain")
	elif w["rain"] > 0.05:
		heard.append("rain")
	if w["wind"] > 1.5 and heard.size() < 3:
		heard.append("the wind")
	return ", ".join(heard) if not heard.is_empty() else "quiet"


static func _upper_first(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)
