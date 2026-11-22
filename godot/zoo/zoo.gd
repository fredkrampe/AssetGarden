extends Node3D
## Asset zoo: every imported asset in a row on a 1 m grid, with a first-person walker at 1.7 m eye
## height, to judge scale, collision and look under the one shared WorldEnvironment.
##
## Built in code from res://assets/manifest.json so new assets appear without editing a scene.
## Controls: WASD move, mouse look, Shift run, Space jump, N day/night, Esc release/capture mouse.
## Screenshot mode (no player):  godot --path godot -- --shots=<folder>
## Subset:  godot --path godot -- --ids=bench,crate   (normally passed by `ag zoo`)

const GAP_M := 1.5
const PLAYER := preload("res://zoo/player.gd")

var _shots_dir := ""
var _glow_ids: Array = []
var _glow_known := false  # false (no --glow= given): night shots for every asset
var _status := {}  # id -> pending | approved | rejected, from --status=id:state,... (labels only)
const STATUS_COLORS := {
	"approved": Color(0.55, 0.95, 0.55),
	"pending": Color(1.0, 0.88, 0.40),
	"rejected": Color(1.0, 0.45, 0.45),
	"rebuilt": Color(0.50, 0.80, 1.0),  # approved earlier, but rebuilt since: worth another look
}
var _night := false
var _env: Environment
var _sun: DirectionalLight3D


func _ready() -> void:
	var only_ids: Array = []  # --ids=a,b,c shows just those assets (in manifest order); default is all
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots_dir = arg.substr(8)
		elif arg.begins_with("--ids="):
			only_ids = Array(arg.substr(6).split(",", false))
		elif arg.begins_with("--status="):
			for pair in arg.substr(9).split(",", false):
				var kv := pair.split(":")
				if kv.size() == 2:
					_status[kv[0]] = kv[1]
		elif arg.begins_with("--glow="):  # ids that have emissive parts; only these get night shots
			_glow_ids = Array(arg.substr(7).split(",", false))
			_glow_known = true
	_build_environment()
	_build_ground()
	_add_height_reference(Vector3(-1.5, 0, 0))

	var manifest: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json"))
	var spots: Array = []
	var x := 0.0
	for entry in manifest:
		if not only_ids.is_empty() and not only_ids.has(entry["id"]):
			continue
		var packed := load("res://assets/%s.glb" % entry["id"]) as PackedScene
		if packed == null:
			push_error("zoo: %s is not imported" % entry["id"])
			continue
		var dims: Dictionary = entry["dims_m"]
		var width: float = dims["x"]
		var height: float = dims["z_up"]
		x += width / 2.0
		var asset := packed.instantiate() as Node3D
		asset.position = Vector3(x, 0, 0)
		add_child(asset)
		var state: String = _status.get(entry["id"], "")
		var text := "%s\n%.2f m" % [entry["id"], entry["size_m"]]
		if state != "":
			text += "\n[%s]" % state
		_add_label(text, Vector3(x, height + 0.35, 0), STATUS_COLORS.get(state, Color.WHITE))
		spots.append({"id": entry["id"], "pos": asset.position, "height": height,
				"size": maxf(width, maxf(height, float(dims["y"])))})
		x += width / 2.0 + GAP_M

	if _shots_dir == "":
		var player := CharacterBody3D.new()
		player.set_script(PLAYER)
		player.position = Vector3(x / 2.0, 0.05, 7.0)
		add_child(player)
	else:
		_take_shots(spots, x)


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
	env.glow_enabled = true  # for the emissive magic accents, once they exist
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	_env = env
	_sun = sun


func _build_ground() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)

	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
varying vec3 world_pos;
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// 1 m grid lines, to read sizes off the floor
	vec2 cell = abs(fract(world_pos.xz - 0.5) - 0.5) / fwidth(world_pos.xz);
	float line = 1.0 - min(min(cell.x, cell.y), 1.0);
	ALBEDO = mix(vec3(0.30), vec3(0.16), line);
	ROUGHNESS = 0.95;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	mesh.material_override = material
	body.add_child(mesh)
	add_child(body)


func _add_height_reference(at: Vector3) -> void:
	# A plain mannequin, 1.70 m to the top of the head, built from primitives.
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.85, 0.45, 0.2)
	material.roughness = 0.8
	var figure := Node3D.new()
	figure.position = at
	add_child(figure)

	var head := SphereMesh.new()
	head.radius = 0.105
	head.height = 0.23
	_add_part(figure, head, material, Vector3(0, 1.585, 0))
	var neck := CylinderMesh.new()
	neck.top_radius = 0.05
	neck.bottom_radius = 0.055
	neck.height = 0.09
	_add_part(figure, neck, material, Vector3(0, 1.44, 0))
	var chest := BoxMesh.new()
	chest.size = Vector3(0.40, 0.36, 0.21)
	_add_part(figure, chest, material, Vector3(0, 1.22, 0))
	var waist := BoxMesh.new()
	waist.size = Vector3(0.32, 0.16, 0.19)
	_add_part(figure, waist, material, Vector3(0, 0.97, 0))
	var hips := BoxMesh.new()
	hips.size = Vector3(0.36, 0.17, 0.21)
	_add_part(figure, hips, material, Vector3(0, 0.82, 0))
	for side in [-1.0, 1.0]:
		var leg := CapsuleMesh.new()
		leg.radius = 0.075
		leg.height = 0.80
		_add_part(figure, leg, material, Vector3(side * 0.10, 0.42, 0))
		var foot := BoxMesh.new()
		foot.size = Vector3(0.10, 0.06, 0.26)
		_add_part(figure, foot, material, Vector3(side * 0.10, 0.03, 0.05))
		var arm := CapsuleMesh.new()
		arm.radius = 0.05
		arm.height = 0.66
		_add_part(figure, arm, material, Vector3(side * 0.255, 1.06, 0), Vector3(0, 0, side * 4.0))
	_add_label("person\n1.70 m", at + Vector3(0, 2.05, 0))


func _add_part(parent: Node3D, mesh: Mesh, material: Material, at: Vector3, tilt_degrees := Vector3.ZERO) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	part.rotation_degrees = tilt_degrees
	parent.add_child(part)


func _add_label(text: String, at: Vector3, color := Color.WHITE) -> void:
	var label := Label3D.new()
	label.text = text
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.pixel_size = 0.004
	label.outline_size = 10
	label.position = at
	add_child(label)


func _wait_frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _save(camera_name: String) -> void:
	await RenderingServer.frame_post_draw
	var path := _shots_dir.path_join(camera_name + ".png")
	var err := get_viewport().get_texture().get_image().save_png(path)
	print("SHOT %s %s" % [path, "ok" if err == OK else "error %d" % err])


func _take_shots(spots: Array, row_length: float) -> void:
	DirAccess.make_dir_recursive_absolute(_shots_dir)
	var camera := Camera3D.new()
	camera.fov = 60
	add_child(camera)
	camera.make_current()
	await _wait_frames(90)  # let SDFGI settle

	camera.position = Vector3(row_length / 2.0, 3.2, row_length * 0.62 + 3.0)
	camera.look_at(Vector3(row_length / 2.0, 1.0, 0))
	await _wait_frames(40)
	await _save("00_overview")

	# One shot per asset from a standing viewer's eye height, by day; then by night, but only for
	# assets that glow (a night shot of anything else is just a darker copy). File numbers match the day shots.
	camera.fov = 70
	for suffix in ["", "_night"]:
		if suffix == "_night":
			if _glow_known and not spots.any(func(s): return _glow_ids.has(s["id"])):
				break  # nothing glows: skip the night pass altogether
			_set_night(true)
			await _wait_frames(90)
		var index := 0
		for spot in spots:
			index += 1
			if suffix == "_night" and _glow_known and not _glow_ids.has(spot["id"]):
				continue
			var distance: float = maxf(1.6, spot["size"] * 1.25)
			camera.position = spot["pos"] + Vector3(distance * 0.45, 1.7, distance)
			camera.look_at(spot["pos"] + Vector3(0, minf(spot["height"] * 0.5, 1.7), 0))
			await _wait_frames(30)
			await _save("%02d_%s%s" % [index, spot["id"], suffix])
	get_tree().quit()


func _set_night(night: bool) -> void:
	_night = night
	_sun.light_energy = 0.03 if night else 1.0
	_env.background_energy_multiplier = 0.04 if night else 1.0
	_env.ambient_light_energy = 0.3 if night else 1.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_N:
		_set_night(not _night)
