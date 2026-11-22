extends Node3D
## The walkable world: places the sections listed in res://world/world.json (written by `ag world` from
## world.yaml) on a grid of 48 m tiles, checks that neighbouring connectors line up, and starts the
## first-person walker on a section's walk path.
##
## Args (after `--`):  --section=NAME  only that section (and the walker starts on it)
##                     --shots=DIR     render screenshots along the walk path and quit
## Keys: walker keys (see walker.gd), N day/night.

const WALKER := preload("res://world/walker.gd")
const PATCH := preload("res://world/surface_patch.gd")
const TILE_M := 48.0
const OPPOSITE := {"north": "south", "south": "north", "east": "west", "west": "east"}
const STEP := {"north": Vector2i(0, 1), "south": Vector2i(0, -1), "east": Vector2i(1, 0), "west": Vector2i(-1, 0)}

var _env: Environment
var _sun: DirectionalLight3D
var _night := false
var _sections := {}  # Vector2i grid -> section node


func _ready() -> void:
	var only := ""
	var shots_dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--section="):
			only = arg.substr(10)
		elif arg.begins_with("--shots="):
			shots_dir = arg.substr(8)

	_build_environment()
	_build_surroundings()

	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/world.json"))
	var start: Node3D = null
	for entry in world["sections"]:
		if only != "" and entry["name"] != only:
			continue
		var packed := load("res://world/sections/%s.tscn" % entry["name"]) as PackedScene
		if packed == null:
			push_error("world: section %s not found" % entry["name"])
			continue
		var grid := Vector2i(int(entry["grid"][0]), int(entry["grid"][1]))
		var section := packed.instantiate() as Node3D
		section.position = Vector3(grid.x * TILE_M, 0, -grid.y * TILE_M)  # rows run north, which is -z
		add_child(section)
		_sections[grid] = section
		if start == null:
			start = section
	if start == null:
		push_error("world: no sections to show")
		get_tree().quit(1)
		return
	_check_connections()

	if shots_dir != "":
		_take_shots(start, shots_dir)
		return
	var walker := CharacterBody3D.new()
	walker.set_script(WALKER)
	walker.path = start.walk_path()
	add_child(walker)
	print("world: %d section(s); walking %s" % [_sections.size(), start.section_name])


## Every connector must meet a matching one (same offset and width, opposite edge) when a neighbour
## sits on that side. A connector facing an empty tile is fine: the world simply ends there for now.
func _check_connections() -> void:
	var problems := 0
	for grid in _sections:
		var section: Node3D = _sections[grid]
		for c in section.connectors():
			if c["edge"] == "":
				continue  # section.check() already reported it
			var neighbour: Node3D = _sections.get(grid + STEP[c["edge"]])
			if neighbour == null:
				continue
			var match_found := false
			for d in neighbour.connectors():
				if d["edge"] == OPPOSITE[c["edge"]] and absf(d["offset"] - c["offset"]) < 0.1 \
						and absf(d["width"] - c["width"]) < 0.1:
					match_found = true
			if not match_found:
				problems += 1
				push_warning("world: %s connector %s (%s edge, offset %.1f m, %.1f m wide) has no matching connector in %s"
						% [section.section_name, c["name"], c["edge"], c["offset"], c["width"], neighbour.section_name])
	print("world: connections %s" % ("ok" if problems == 0 else "%d problem(s)" % problems))


func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.sdfgi_enabled = true
	env.ssao_enabled = true
	env.glow_enabled = true
	env.fog_enabled = true  # light haze so the edge of the built world fades instead of stopping
	env.fog_light_color = Color(0.75, 0.80, 0.88)
	env.fog_density = 0.003
	env.fog_aerial_perspective = 0.5
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	_env = env
	_sun = sun


func _build_surroundings() -> void:
	# Grass beyond the built tiles (just below them), and a floor you cannot fall through anywhere.
	var far := Node3D.new()
	far.set_script(PATCH)
	far.size = Vector2(800, 800)
	far.kind = 0
	far.layer = 0
	far.position.y = -0.03
	add_child(far)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	add_child(body)


func _take_shots(section: Node3D, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var camera := Camera3D.new()
	camera.fov = 75
	add_child(camera)
	camera.make_current()
	var path: Path3D = section.walk_path()
	var length := path.curve.get_baked_length()
	camera.position = section.global_position + Vector3(30, 38, 34)
	camera.look_at(section.global_position)
	await _frames(120)  # let SDFGI settle
	await _save(dir, "00_overview")
	var stops := [0.02, 0.2, 0.35, 0.5, 0.65, 0.8, 0.97]
	for i in stops.size():
		var at := path.to_global(path.curve.sample_baked(length * stops[i]))
		var ahead := path.to_global(path.curve.sample_baked(minf(length, length * stops[i] + 4.0)))
		camera.position = at + Vector3(0, 1.7, 0)
		camera.look_at(ahead + Vector3(0, 1.5, 0))
		await _frames(40)
		await _save(dir, "%02d_walk_%d" % [i + 1, int(stops[i] * 100)])
	get_tree().quit()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _save(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var file := dir.path_join(name + ".png")
	var err := get_viewport().get_texture().get_image().save_png(file)
	print("SHOT %s %s" % [file, "ok" if err == OK else "error %d" % err])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_N:
		_night = not _night
		_sun.light_energy = 0.03 if _night else 1.0
		_env.background_energy_multiplier = 0.04 if _night else 1.0
		_env.ambient_light_energy = 0.3 if _night else 1.0
