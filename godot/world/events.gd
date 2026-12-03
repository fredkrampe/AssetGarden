extends Node3D
## Timed events (world.gd makes this with the birds and critters, in screenshots too): things that happen in
## particular places at particular hours, built here from fire, smoke, glowing motes and lights (EVENTS):
##
## - The bonfire on Bonfire Hill, after dusk every third night (the evening's day, counting from the first).
## - The beacons on the Watch Tower, Beacon Hill and the Hill Fort, lit from nine to eleven on dry nights, seen
##   from far off.
## - The bloomery at work by day: its two furnaces burning, sparks and smoke.
## - The fallen star at Starfall waking on clear nights round midnight: a slow cold pulse of light, motes rising.
## - The fairy dance at the Fairy Ring near midnight, when it is dry: lights circling the ring of toadstools.
## - The procession on the Corpse Road past midnight: pale lanterns moving slowly along the coffin way.
## - The dawn at the Stone Circle on a clear morning: the ring lit gold, motes of light rising from it.
##
## Each fades in and out over RAMP_H at the ends of its hours. Walking (a walker to look), an event counts as
## seen once it is under way and you look towards it (within LOOK_DEG of the middle of the view, within its
## `see` metres) for SEE_S: a note comes up, and the journal (finds.gd, Tab) lists the events, which you have
## seen and when to look for the rest. What has been seen is kept in user://events.json.

const SAVE := "user://events.json"
const UPDATE_S := 0.25
const RAMP_H := 0.3
const LOOK_DEG := 30.0
const SEE_S := 1.5
const NOTE_S := 5.0

## id, name, the places (section, x, z in its frame), its hours, the weather it needs ("" any, "dry" no rain,
## "clear" fair only), every how many nights (1 every night), what it looks like, how far off it can be seen,
## and the journal's hint.
const EVENTS := [
	{"id": "bonfire", "name": "The bonfire on Bonfire Hill", "at": [["bonfire_hill", -2.0, -5.0]],
		"hours": Vector2(20.8, 1.5), "weather": "dry", "every": 3, "kind": "fire", "size": 2.2, "see": 160.0,
		"hint": "Lit after dusk, every third night, if it is dry."},
	{"id": "beacons", "name": "The beacons lit", "at": [["watch_tower", 12.5, -11.0], ["beacon_hill", -3.0, 3.0],
			["hill_fort", 3.5, -5.0]],
		"hours": Vector2(21.0, 23.0), "weather": "dry", "every": 1, "kind": "fire", "size": 1.4, "see": 400.0,
		"hint": "Fires on the high places, from nine to eleven on dry nights."},
	{"id": "bloomery", "name": "The bloomery at work", "at": [["bloomery", -6.0, -9.0], ["bloomery", -1.0, -10.0]],
		"hours": Vector2(8.0, 17.0), "weather": "dry", "every": 1, "kind": "forge", "size": 0.7, "see": 50.0,
		"hint": "The ironworkers keep their furnaces going by day, but not in the rain."},
	{"id": "star", "name": "The star wakes", "at": [["starfall", 8.0, 0.0]],
		"hours": Vector2(22.0, 3.0), "weather": "clear", "every": 1, "kind": "pulse", "size": 1.0, "see": 90.0,
		"hint": "On clear nights, around midnight, where the star fell."},
	{"id": "fairy_dance", "name": "The fairy dance", "at": [["fairy_ring", -12.03, 6.98]],
		"hours": Vector2(23.0, 1.0), "weather": "dry", "every": 1, "kind": "dance", "size": 3.4, "see": 40.0,
		"hint": "In the ring of toadstools near midnight, when it is dry."},
	{"id": "procession", "name": "The procession on the Corpse Road", "at": [["corpse_road", 0.0, 0.0]],
		"hours": Vector2(0.0, 2.0), "weather": "", "every": 1, "kind": "procession", "size": 1.0, "see": 45.0,
		"path": [[-24, -6], [-14, -4], [-4, -1], [6, 4], [14, 8], [24, 12]],
		"hint": "Past midnight, along the old coffin way."},
	{"id": "dawn", "name": "Dawn at the Stone Circle", "at": [["stone_circle", -12.5, -6.0]],
		"hours": Vector2(5.0, 6.5), "weather": "clear", "every": 1, "kind": "dawn", "size": 6.5, "see": 60.0,
		"hint": "At sunrise, on a clear morning."},
]

const FIRE := Color(1.0, 0.55, 0.2)
const STAR := Color(0.55, 0.85, 1.0)
const GHOST := Color(0.75, 0.88, 1.0)
const GOLD := Color(1.0, 0.78, 0.42)
const FAIRY := [Color(1.0, 0.6, 0.85), Color(1.0, 0.85, 0.45), Color(0.7, 1.0, 0.8), Color(0.75, 0.7, 1.0)]

var world: Node3D  # world.gd: hour, day, weather, _by_name, _walker

var _glow_tex: GradientTexture2D
var _built := []  # per event: {"event", "places": [{"node", "at", "lights": [[OmniLight3D, energy]], "parts":
		# [GPUParticles3D], "sprites": [MeshInstance3D], "path": PackedVector3Array, "length"}], "f": strength}
var _seen := {}  # event id -> {"day", "time"}
var _look := {}  # event id -> how long it has been looked at
var _t := 0.0
var _wait := 0.0
var _note: PanelContainer
var _note_title: Label
var _note_text: Label
var _note_left := 0.0


func _ready() -> void:
	_glow_tex = _radial(Color(1, 1, 1, 1))
	_load()
	for e in EVENTS:
		var b := {"event": e, "places": [], "f": 0.0}
		for at in e["at"]:
			var sec: Node3D = world._by_name.get(at[0])
			if sec == null:
				continue
			b["places"].append(_build(e, sec, Vector2(at[1], at[2])))
		_built.append(b)
	if _walking():
		_build_note()
	_update()


func _walking() -> bool:
	return world.get("_walker") != null


func _process(delta: float) -> void:
	_t += delta
	for b in _built:
		if b["f"] > 0.0:
			_animate(b, delta)
	if _note_left > 0.0:
		_note_left -= delta
		_note.modulate.a = clampf(_note_left, 0.0, 1.0)
		_note.visible = _note_left > 0.0
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = UPDATE_S
	_update()
	if _walking():
		_watch()


## How far each event is under way (0-1), and its fires, lights and motes to match.
func _update() -> void:
	for b in _built:
		var f := _strength(b["event"])
		b["f"] = f
		for p in b["places"]:
			p["node"].visible = f > 0.0
			for part in p["parts"]:
				part.amount_ratio = f
				part.emitting = f > 0.02
			for l in p["lights"]:
				l[0].visible = f > 0.0


func _strength(e: Dictionary) -> float:
	var h: float = world.hour
	var f := _window(h, e["hours"])
	if f <= 0.0:
		return 0.0
	var w: String = world.weather
	if (e["weather"] == "dry" and w == "rain") or (e["weather"] == "clear" and w != "fair"):
		return 0.0
	var evening: int = world.day if h >= 12.0 else world.day - 1  # past midnight it is still the night before
	if e["every"] > 1 and posmod(evening - 1, e["every"]) != 0:
		return 0.0
	return f


static func _window(h: float, from_to: Vector2) -> float:
	var since := fposmod(h - from_to.x, 24.0)
	var length := fposmod(from_to.y - from_to.x, 24.0)
	if since >= length:
		return 0.0
	return minf(smoothstep(0.0, RAMP_H, since), smoothstep(0.0, RAMP_H, length - since))


# -- seeing them ---------------------------------------------------------------------------------------------

func _watch() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	var fwd := -camera.global_basis.z
	var cos_look := cos(deg_to_rad(LOOK_DEG))
	for b in _built:
		var e: Dictionary = b["event"]
		var looking := false
		if b["f"] > 0.5:
			for p in b["places"]:
				for target in _targets(p):
					var to: Vector3 = target - eye
					if to.length() < e["see"] and fwd.dot(to.normalized()) > cos_look:
						looking = true
		_look[e["id"]] = _look.get(e["id"], 0.0) + UPDATE_S if looking else 0.0
		if _look[e["id"]] >= SEE_S and not _seen.has(e["id"]):
			_seen[e["id"]] = {"day": world.day, "time": world.clock()}
			_save()
			print("events: %s (%d of %d)" % [e["name"], _seen.size(), EVENTS.size()])
			_show_note(e["name"])


## Where to look for an event at a place: its middle, or for the procession its lanterns.
func _targets(p: Dictionary) -> Array:
	if p["sprites"].is_empty() or p["path"].is_empty():
		return [p["at"] + Vector3.UP * 1.5]
	return p["sprites"].map(func(s): return s.global_position)


## What a photo can find here (photos.gd): ["event:<id>", where to look] for each event well under way.
func photo_subjects() -> Array:
	var out := []
	for b in _built:
		if b["f"] > 0.5:
			for p in b["places"]:
				for target in _targets(p):
					out.append(["event:" + b["event"]["id"], target])
	return out


## A fire burning steadily at `at` (in parent's frame), as the bonfires': for the gathering (gathering.gd). Returns
## its light, lit; the caller flickers it.
func campfire(parent: Node3D, at: Vector3, s: float) -> OmniLight3D:
	_flames(parent, at + Vector3.UP * 0.2, s)
	_sparks(parent, at + Vector3.UP * 0.4 * s, s, FIRE)
	_smoke(parent, at + Vector3.UP * (1.2 * s + 0.6), s)
	var l := _light(parent, at + Vector3.UP * (0.8 * s + 0.4), FIRE, 8.0 * s + 4.0)
	l.light_energy = 1.6 + s
	return l


## For the journal (finds.gd): each event's name, whether seen, the hint, and when first seen.
func journal_lines() -> Array:
	var out := []
	for e in EVENTS:
		var s: Dictionary = _seen.get(e["id"], {})
		var when := "" if s.is_empty() else "First seen on day %d at %s." % [int(s["day"]), s["time"]]
		out.append([e["name"], not s.is_empty(), e["hint"], when])
	return out


# -- building them -------------------------------------------------------------------------------------------

func _build(e: Dictionary, sec: Node3D, local: Vector2) -> Dictionary:
	var node := Node3D.new()
	add_child(node)
	var at: Vector3 = sec.to_global(Vector3(local.x, sec.height_at(local.x, local.y), local.y))
	var p := {"node": node, "at": at, "lights": [], "parts": [], "sprites": [], "path": PackedVector3Array(), "length": 0.0}
	var s: float = e["size"]
	match e["kind"]:
		"fire", "forge":
			p["parts"].append(_flames(node, at + Vector3.UP * 0.2, s))
			p["parts"].append(_sparks(node, at + Vector3.UP * 0.4 * s, s, FIRE))
			p["parts"].append(_smoke(node, at + Vector3.UP * (1.2 * s + 0.6), s * (1.6 if e["kind"] == "forge" else 1.0)))
			p["lights"].append([_light(node, at + Vector3.UP * (0.8 * s + 0.4), FIRE, 8.0 * s + 4.0), 1.6 + s])
		"pulse":
			p["lights"].append([_light(node, at + Vector3.UP * 2.0, STAR, 28.0), 6.0])
			p["parts"].append(_motes(node, at + Vector3.UP * 0.8, 2.5, STAR, 80, 1.0))
		"dance":
			for i in 12:
				var c: Color = FAIRY[i % FAIRY.size()]
				p["sprites"].append(_sprite(node, c, 0.55))
			p["lights"].append([_light(node, at + Vector3.UP * 1.2, Color(0.7, 1.0, 0.8), 10.0), 1.8])
		"procession":
			for q in e["path"]:
				p["path"].append(sec.to_global(Vector3(q[0], sec.height_at(q[0], q[1]) + 1.15, q[1])))
			for i in p["path"].size() - 1:
				p["length"] += p["path"][i].distance_to(p["path"][i + 1])
			for i in 7:  # each lantern lights the way round it a little
				var lantern := _sprite(node, GHOST, 0.7)
				p["sprites"].append(lantern)
				var l := _light(lantern, Vector3.ZERO, GHOST, 6.0)
				p["lights"].append([l, 0.8])
		"dawn":
			p["lights"].append([_light(node, at + Vector3.UP * 2.5, GOLD, 22.0), 3.0])
			p["parts"].append(_motes(node, at + Vector3.UP * 0.3, s, GOLD, 130, 0.9))
	return p


## Each frame, while under way: flickering fires, the pulsing star, the dancers and the procession moving.
func _animate(b: Dictionary, _delta: float) -> void:
	var e: Dictionary = b["event"]
	var f: float = b["f"]
	for p in b["places"]:
		match e["kind"]:
			"fire", "forge":
				var l: Array = p["lights"][0]
				l[0].light_energy = l[1] * f * (0.8 + 0.2 * sin(_t * 13.0 + p["at"].x) + 0.12 * sin(_t * 23.7))
			"pulse":
				var l: Array = p["lights"][0]
				l[0].light_energy = l[1] * f * (0.35 + 0.65 * pow(0.5 + 0.5 * sin(_t * 0.9), 2.0))
			"dance":
				var r: float = e["size"]
				var n: int = p["sprites"].size()
				for i in n:
					var a := _t * 0.7 + TAU * i / n
					var rr := r * (0.9 + 0.12 * sin(_t * 1.7 + i))
					var y := 1.0 + 0.35 * sin(_t * 2.3 + i * 1.3) + 0.3 * (i % 2)
					var s: MeshInstance3D = p["sprites"][i]
					s.global_position = p["at"] + Vector3(cos(a) * rr, y, sin(a) * rr)
					s.transparency = 1.0 - f * (0.85 + 0.15 * sin(_t * 5.0 + i * 2.1))
				p["lights"][0][0].light_energy = p["lights"][0][1] * f
			"procession":
				var n: int = p["sprites"].size()
				for i in n:
					var d: float = fposmod(_t * 0.9 - i * 3.2, p["length"] + 30.0) - 15.0  # each walks the way, then again
					var s: MeshInstance3D = p["sprites"][i]
					var inside: bool = d >= 0.0 and d <= p["length"]
					s.visible = inside
					if inside:
						s.global_position = _along(p["path"], d) + Vector3.UP * 0.05 * sin(_t * 2.0 + i)
						s.transparency = 1.0 - f * (0.8 + 0.15 * sin(_t * 3.1 + i))
				for l in p["lights"]:
					l[0].light_energy = l[1] * f * (0.85 + 0.15 * sin(_t * 4.0 + l[0].get_instance_id() % 7))
			"dawn":
				p["lights"][0][0].light_energy = p["lights"][0][1] * f


static func _along(path: PackedVector3Array, d: float) -> Vector3:
	for i in path.size() - 1:
		var seg := path[i].distance_to(path[i + 1])
		if d <= seg:
			return path[i].lerp(path[i + 1], d / seg)
		d -= seg
	return path[path.size() - 1]


func _light(parent: Node3D, at: Vector3, colour: Color, range_m: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = colour
	l.omni_range = range_m
	l.omni_attenuation = 1.4
	l.light_energy = 0.0
	l.shadow_enabled = false
	l.position = at
	parent.add_child(l)
	return l


func _sprite(parent: Node3D, colour: Color, size_m: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size_m, size_m)
	q.material = _glow_material(colour)
	var m := MeshInstance3D.new()
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func _glow_material(colour: Color, billboard := BaseMaterial3D.BILLBOARD_ENABLED) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = billboard
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = colour
	mat.albedo_texture = _glow_tex
	mat.disable_receive_shadows = true
	mat.no_depth_test = false
	return mat


func _particles(parent: Node3D, at: Vector3, amount: int, life: float, pm: ParticleProcessMaterial,
		mesh: Mesh) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.randomness = 0.4
	p.local_coords = false
	p.process_material = pm
	p.draw_pass_1 = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 30, 40))
	p.position = at
	parent.add_child(p)
	return p


func _quad(size_m: float, mat: Material) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size_m, size_m)
	q.material = mat
	return q


func _flames(parent: Node3D, at: Vector3, s: float) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.35 * s
	pm.direction = Vector3.UP
	pm.spread = 10.0
	pm.initial_velocity_min = 0.8 * s
	pm.initial_velocity_max = 1.6 * s
	pm.gravity = Vector3(0, 0.6, 0)
	pm.scale_min = 0.7
	pm.scale_max = 1.1
	pm.scale_curve = _curve([Vector2(0.0, 0.5), Vector2(0.25, 1.0), Vector2(1.0, 0.15)])
	pm.color_ramp = _ramp([0.0, 0.2, 0.6, 1.0], [Color(1.0, 0.9, 0.55, 0.0), Color(1.0, 0.75, 0.3, 0.9),
			Color(1.0, 0.35, 0.08, 0.6), Color(0.5, 0.1, 0.05, 0.0)])
	var mat := _glow_material(Color(1, 1, 1), BaseMaterial3D.BILLBOARD_PARTICLES)
	return _particles(parent, at, int(40 * s) + 10, 0.9, pm, _quad(0.9 * s, mat))


func _sparks(parent: Node3D, at: Vector3, s: float, colour: Color) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.3 * s
	pm.direction = Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = 1.5 * s + 1.0
	pm.initial_velocity_max = 3.0 * s + 1.5
	pm.gravity = Vector3(0, -0.4, 0)
	pm.damping_min = 0.3
	pm.damping_max = 0.8
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.5
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.15
	pm.color_ramp = _ramp([0.0, 0.7, 1.0], [Color(1.0, 0.8, 0.4, 1.0), Color(1.0, 0.45, 0.1, 0.8), Color(0.8, 0.2, 0.05, 0.0)])
	var mat := _glow_material(colour.lightened(0.3), BaseMaterial3D.BILLBOARD_PARTICLES)
	return _particles(parent, at, int(18 * s) + 6, 2.2, pm, _quad(0.09, mat))


func _smoke(parent: Node3D, at: Vector3, s: float) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.3 * s
	pm.direction = Vector3.UP
	pm.spread = 10.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.4
	var wind: Vector2 = world.WIND_DIR
	pm.gravity = Vector3(wind.x * 0.15, 0.05, wind.y * 0.15)
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.scale_curve = _curve([Vector2(0.0, 0.2), Vector2(0.4, 0.7), Vector2(1.0, 1.0)])
	pm.color_ramp = _ramp([0.0, 0.1, 0.5, 1.0], [Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.15),
			Color(1, 1, 1, 0.0)])
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_influence_min = 0.03
	pm.turbulence_influence_max = 0.08
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.32, 0.31, 0.3)
	mat.albedo_texture = _radial(Color(1, 1, 1, 0.9))
	mat.disable_receive_shadows = true
	return _particles(parent, at, int(16 * s) + 8, 9.0, pm, _quad(2.0 * s + 0.8, mat))


func _motes(parent: Node3D, at: Vector3, radius: float, colour: Color, amount: int, size_m: float) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.direction = Vector3.UP
	pm.spread = 15.0
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.6
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.8
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.12
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	pm.color_ramp = _ramp([0.0, 0.2, 0.8, 1.0], [Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.6),
			Color(1, 1, 1, 0.0)])
	var mat := _glow_material(colour, BaseMaterial3D.BILLBOARD_PARTICLES)
	return _particles(parent, at, amount, 6.0, pm, _quad(size_m * 0.3, mat))


static func _curve(points: Array) -> CurveTexture:
	var c := Curve.new()
	for q in points:
		c.add_point(q)
	var t := CurveTexture.new()
	t.curve = c
	return t


static func _ramp(offsets: Array, colours: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offsets)
	g.colors = PackedColorArray(colours)
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


static func _radial(centre: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	g.colors = PackedColorArray([centre, Color(1, 1, 1, 0.55 * centre.a), Color(1, 1, 1, 0.12 * centre.a), Color(1, 1, 1, 0)])
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	return tex


# -- the note, and keeping it --------------------------------------------------------------------------------

func _build_note() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 11
	add_child(layer)
	_note = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.06, 0.74)
	style.border_color = Color(1, 1, 1, 0.10)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(18)
	_note.add_theme_stylebox_override("panel", style)
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_note)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	_note.add_child(box)
	var head := Label.new()
	head.text = "YOU WITNESSED"
	head.add_theme_font_size_override("font_size", 12)
	head.add_theme_color_override("font_color", Color(0.55, 0.70, 0.58))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	_note_title = Label.new()
	_note_title.add_theme_font_size_override("font_size", 22)
	_note_title.add_theme_color_override("font_color", Color(0.97, 0.94, 0.86))
	_note_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_note_title)
	_note_text = Label.new()
	_note_text.add_theme_font_size_override("font_size", 13)
	_note_text.add_theme_color_override("font_color", Color(0.72, 0.74, 0.70))
	_note_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_note_text)
	_note.visible = false


func _show_note(title: String) -> void:
	if _note == null:
		return
	_note_title.text = title
	_note_text.text = "%d of %d events seen  · Tab for the journal" % [_seen.size(), EVENTS.size()]
	_note.visible = true
	_note.modulate.a = 1.0
	_note.reset_size()
	var view := get_viewport().get_visible_rect().size
	_note.position = Vector2((view.x - _note.size.x) / 2.0, 90.0)
	_note_left = NOTE_S


func _load() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if data is Dictionary and data.get("seen") is Dictionary:
		for id in data["seen"]:
			if data["seen"][id] is Dictionary:
				_seen[id] = data["seen"][id]


func _save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"seen": _seen}, "\t"))
