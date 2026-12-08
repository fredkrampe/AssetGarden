extends CanvasLayer
## E: edit the section you are standing in. It starts `ag edit NAME` (assetgarden/editor.py) with the Python
## that `ag world` / `ag walk` ran with (--edit-with), and the editor opens in the browser with "you are here"
## marked where you stand, facing the way you look. The walker stops strolling (P strolls on) and full screen
## drops to a window, so the browser can be seen beside it.
##
## Pressed again in the same section while its editor is still running, it moves "you are here" there
## (POST /api/here) instead of starting another, and opens the page again if it has been closed. Each section
## gets its own editor (on the next free port). An editor stops by itself when the game closes (--parent-pid).
##
## Saving in the editor rewrites the section's .tscn, and world.gd swaps it in where you are (reload_sections);
## `note` shows a line at the top of the screen for a few seconds, for that too.

const NOTE_S := 4.0

var world: Node3D
var walker: Node3D
var python := ""  # --edit-with: the Python with assetgarden installed ("" when started some other way)
var _editors := {}  # section name -> {pid, url_file}
var _note: Label
var _note_left := 0.0
var _http: HTTPRequest
var _asked_url := ""  # the editor page the last POST /api/here went to


func _ready() -> void:
	layer = 20
	_note = Label.new()
	_note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_note.position.y = 24
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_note.add_theme_font_size_override("font_size", 22)
	_note.add_theme_constant_override("outline_size", 6)
	_note.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_note.visible = false
	add_child(_note)
	_http = HTTPRequest.new()
	_http.timeout = 3.0
	add_child(_http)
	_http.request_completed.connect(_on_moved)


func _process(delta: float) -> void:
	if _note_left > 0.0:
		_note_left -= delta
		_note.modulate.a = clampf(_note_left / 0.6, 0.0, 1.0)
		if _note_left <= 0.0:
			_note.visible = false


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.physical_keycode != KEY_E or world.picking:
		return
	get_viewport().set_input_as_handled()
	edit_here()


## A line at the top of the screen for NOTE_S seconds (also printed).
func note(text: String) -> void:
	print("world: %s" % text)
	_note.text = text
	_note.visible = true
	_note.modulate.a = 1.0
	_note_left = NOTE_S


func edit_here() -> void:
	var p := walker.global_position
	var sec: Node3D = world.section_at(p.x, p.z)
	if sec == null:
		note("Not in a section here")
		return
	if python == "":
		note("E works in a world started with `ag world` or `ag walk`")
		return
	var name := String(sec.section_name)
	var local := sec.to_local(p)
	var ahead: Vector3 = -walker._camera.global_basis.z
	var yaw := rad_to_deg(atan2(ahead.x, ahead.z))  # as a prop's turn: 0 faces south (+z), 90 east
	if walker.auto:
		walker._go_manual()  # stand here while editing; P strolls on
	var window_keys := get_node_or_null("/root/WindowKeys")  # the autoload (window_keys.gd)
	if window_keys != null and window_keys.is_fullscreen():
		window_keys.toggle_fullscreen()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var running: Dictionary = _editors.get(name, {})
	if not running.is_empty() and OS.is_process_running(running["pid"]):
		var url := FileAccess.get_file_as_string(running["url_file"]).strip_edges()
		if url != "":
			_asked_url = url
			_http.cancel_request()
			_http.request(url + "api/here", ["Content-Type: application/json"], HTTPClient.METHOD_POST,
					JSON.stringify({"x": local.x, "z": local.z, "yaw": yaw}))
			note("Editing %s: \"you are here\" moved" % world.title_of(name))
			return
	var url_file := OS.get_user_data_dir().path_join("edit_%s.url" % name)
	if FileAccess.file_exists(url_file):
		DirAccess.remove_absolute(url_file)
	var args := PackedStringArray(["-m", "assetgarden", "edit", name,
			"--at=%.2f,%.2f,%.0f" % [local.x, local.z, yaw], "--url-file=%s" % url_file,
			"--parent-pid=%d" % OS.get_process_id(), "--from-game"])
	var pid := OS.create_process(python, args)
	if pid <= 0:
		note("Could not start the editor (%s -m assetgarden edit)" % python)
		return
	_editors[name] = {"pid": pid, "url_file": url_file}
	note("Opening %s in the editor, in the browser. Save there and it changes here." % world.title_of(name))


## The editor answered POST /api/here: if its page is not open any more, open it again.
func _on_moved(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var answer: Variant = JSON.parse_string(body.get_string_from_utf8()) if code == 200 else null
	if result != HTTPRequest.RESULT_SUCCESS or not answer is Dictionary or not answer.get("page_open", false):
		OS.shell_open(_asked_url)
