extends Node3D
## The seasons where they need the sections (seasons.gd; made with the sections' other life, world.gd _add_life,
## so it is made again when one is swapped in):
## - Snow on props and buildings (snow_pass.gdshader): while snow lies, the opaque materials of everything in the
##   sections' Props, Buildings and Boundaries (but the moving, rigged ones and the wildlife, NO_SNOW) draw it as
##   their next pass. They are gathered the first time snow lies (one prop of each kind is enough: its copies share
##   its materials, and so do the moving critters and beasts made from the same model, which is why the wildlife
##   placed as props must be left out).
## - A map of the broadleaf trees and bushes (LITTER): where fallen leaves drift on the grass under them in autumn
##   and winter (the leaf_litter shader globals, ground.gdshader), and how many leaves come down round you
##   (world.gd _leaves: only near trees, more in a wood).
## - Your breath, on a cold day: a puff of mist in front of you every few seconds (BREATH_S).

const SNOW_PASS := preload("res://world/snow_pass.gdshader")
## Broadleaves that drop leaves: how much litter each leaves (times its scale) and over how far (metres).
const LITTER := {"tree_oak_01": [1.0, 6.0], "tree_oak_02": [1.0, 6.0], "tree_oak_ancient": [1.3, 9.0],
		"tree_birch_01": [0.7, 4.5], "tree_birch_02": [0.7, 4.5], "bush_01": [0.4, 2.0], "bush_02": [0.4, 2.0],
		"shrub_01": [0.35, 1.8]}
const LITTER_M := 2.0  # metres per pixel of the litter map
const NEAR_TREES_M := 12.0  # leaves come down if there are trees this near...
const FULL_FALL := 2.5  # ...all of them at this much litter on average round you (a wood)
## Wildlife models: never snowed on. They are unrigged, so the skin check misses them, and the creatures that run
## about (critters.gd, beasts.gd) share their materials. A new animal model goes here too.
const NO_SNOW := ["rabbit_01", "squirrel_01", "deer_01", "fox_01", "owl_01", "duck_01", "frog_01"]
const SNOW_ON := 0.02  # snow_cover at which the props' snow goes on (and off below)
const BREATH_COLD := 0.3  # how cold (seasons.gd cold, or the frost now) before your breath shows
const BREATH_S := Vector2(3.0, 4.5)  # seconds between breaths
const EVERY_S := 0.4

var world: Node3D  # world.gd: set before adding to the tree

var _mats := {}  # materials that take the snow pass -> true
var _gathered := false
var _snow_on := false
var _snow_mat: ShaderMaterial
var _litter := PackedFloat32Array()
var _litter_size := Vector2i.ZERO
var _litter_rect := Vector4()  # x, z of the map's north-west corner, its width and depth (metres)
var _breath: GPUParticles3D
var _breath_wait := 1.0
var _wait := 0.0


func _ready() -> void:
	_snow_mat = ShaderMaterial.new()
	_snow_mat.shader = SNOW_PASS
	_build_litter()
	_build_breath()


func _exit_tree() -> void:
	_set_snow(false)  # a fresh one takes over when the sections are swapped


func _process(delta: float) -> void:
	_breathe(delta)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY_S
	var s: Dictionary = world.season_now
	if s.is_empty():
		return
	_set_snow(float(s.get("snow_now", 0.0)) > SNOW_ON)
	var leaves: GPUParticles3D = world._leaves
	var cam := get_viewport().get_camera_3d()
	var near := 0.0
	if cam != null and world.leaf_fall > 0.01:
		near = clampf(_litter_near(cam.global_position) / FULL_FALL, 0.0, 1.0)
	leaves.amount_ratio = world.leaf_fall * near
	leaves.emitting = leaves.amount_ratio > 0.01


## Puts the snow on the props and buildings (`on`), or takes it off.
func _set_snow(on: bool) -> void:
	if on == _snow_on:
		return
	if on and not _gathered:
		_gather()
	_snow_on = on
	for m: BaseMaterial3D in _mats:
		if on and m.next_pass == null:
			m.next_pass = _snow_mat
		elif not on and m.next_pass == _snow_mat:
			m.next_pass = null


func _gather() -> void:
	_gathered = true
	var seen := {}
	for grid in world._sections:
		var section: Node3D = world._sections[grid]
		for group in ["Props", "Buildings", "Boundaries"]:
			if not section.has_node(group):
				continue
			for node in section.get_node(group).get_children():
				var key: Variant = node.scene_file_path if node.scene_file_path != "" else node.get_instance_id()
				if seen.has(key):
					continue
				seen[key] = true
				if node.scene_file_path.get_file().get_basename() in NO_SNOW:
					continue
				_gather_from(node)


func _gather_from(node: Node) -> void:
	var meshes := node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for mi: MeshInstance3D in meshes:
		if mi.skin != null or mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		if String(mi.name).ends_with("_foliage"):
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as BaseMaterial3D
			if m != null and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
					and m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
				_mats[m] = true


## The litter map: for each broadleaf, a soft disc of fallen leaves round it, over the loaded tiles.
func _build_litter() -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var trees := []
	for grid in world._sections:
		var section: Node3D = world._sections[grid]
		var c := section.global_position
		lo = lo.min(Vector2(c.x - 24.0, c.z - 24.0))
		hi = hi.max(Vector2(c.x + 24.0, c.z + 24.0))
		if not section.has_node("Props"):
			continue
		for prop in section.get_node("Props").get_children():
			var id: String = prop.scene_file_path.get_file().get_basename()
			if LITTER.has(id):
				var p: Vector3 = (prop as Node3D).global_position
				var k := absf((prop as Node3D).scale.x)
				trees.append([p.x, p.z, LITTER[id][0] * k, LITTER[id][1] * k])
	if trees.is_empty() or lo.x == INF:
		RenderingServer.global_shader_parameter_set("leaf_litter_rect", Vector4(0, 0, 0, 0))
		return
	_litter_size = Vector2i(ceili((hi.x - lo.x) / LITTER_M), ceili((hi.y - lo.y) / LITTER_M))
	_litter_rect = Vector4(lo.x, lo.y, _litter_size.x * LITTER_M, _litter_size.y * LITTER_M)
	_litter.resize(_litter_size.x * _litter_size.y)
	_litter.fill(0.0)
	for t in trees:
		var r: float = t[3] / LITTER_M
		var cx: float = (t[0] - lo.x) / LITTER_M
		var cy: float = (t[1] - lo.y) / LITTER_M
		for y in range(maxi(0, floori(cy - r)), mini(_litter_size.y, ceili(cy + r) + 1)):
			for x in range(maxi(0, floori(cx - r)), mini(_litter_size.x, ceili(cx + r) + 1)):
				var d := Vector2(x + 0.5 - cx, y + 0.5 - cy).length() / r
				if d < 1.0:
					_litter[y * _litter_size.x + x] += t[2] * (1.0 - d * d)
	var img := Image.create_from_data(_litter_size.x, _litter_size.y, false, Image.FORMAT_RF, _litter.to_byte_array())
	RenderingServer.global_shader_parameter_set("leaf_litter", ImageTexture.create_from_image(img))
	RenderingServer.global_shader_parameter_set("leaf_litter_rect", _litter_rect)


## The litter on average within NEAR_TREES_M of `p` (how wooded it is round there).
func _litter_near(p: Vector3) -> float:
	if _litter_size == Vector2i.ZERO:
		return 0.0
	var cx := (p.x - _litter_rect.x) / LITTER_M
	var cy := (p.z - _litter_rect.y) / LITTER_M
	var r := NEAR_TREES_M / LITTER_M
	var sum := 0.0
	var n := 0
	for y in range(floori(cy - r), ceili(cy + r) + 1, 2):
		for x in range(floori(cx - r), ceili(cx + r) + 1, 2):
			n += 1
			if x >= 0 and y >= 0 and x < _litter_size.x and y < _litter_size.y:
				sum += _litter[y * _litter_size.x + x]
	return sum / maxf(n, 1)


func _build_breath() -> void:
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 0.03
	mat.direction = Vector3(0, 0.35, -1)
	mat.spread = 18.0
	mat.initial_velocity_min = 0.35
	mat.initial_velocity_max = 0.6
	mat.gravity = Vector3(0, 0.05, 0)
	mat.damping_min = 0.4
	mat.damping_max = 0.6
	mat.scale_min = 0.8
	mat.scale_max = 1.2
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.3))
	grow.add_point(Vector2(1.0, 1.6))
	var grow_tex := CurveTexture.new()
	grow_tex.curve = grow
	mat.scale_curve = grow_tex
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	fade.add_point(0.15, Color(1, 1, 1, 1.0))
	var fade_tex := GradientTexture1D.new()
	fade_tex.gradient = fade
	mat.color_ramp = fade_tex
	var puff := QuadMesh.new()
	puff.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.92, 0.94, 0.97, 0.07)
	m.albedo_texture = world._soft_dot()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	puff.material = m
	_breath = GPUParticles3D.new()
	_breath.amount = 18
	_breath.lifetime = 1.6
	_breath.one_shot = true
	_breath.explosiveness = 0.4
	_breath.local_coords = false
	_breath.process_material = mat
	_breath.draw_pass_1 = puff
	_breath.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	_breath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_breath.emitting = false
	add_child(_breath)


## A breath out every few seconds when it is cold, in front of the camera (the walker's eyes).
func _breathe(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_breath.global_transform = cam.global_transform.translated_local(Vector3(0.0, -0.32, -0.4))  # from below the view
	_breath_wait -= delta
	if _breath_wait > 0.0:
		return
	var s: Dictionary = world.season_now
	var cold := maxf(float(s.get("cold", 0.0)), float(s.get("frost_now", 0.0)))
	if cold >= BREATH_COLD and world.clock_runs:
		_breath.restart()  # one breath: the puff is emitted over the start of its lifetime
		_breath.emitting = true
	_breath_wait = randf_range(BREATH_S.x, BREATH_S.y)
