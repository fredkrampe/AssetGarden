extends Node
## Window keys in every scene (an autoload): F11 switches between full screen and a window, F10 moves the
## window, full screen or not, on to the next monitor. `ag zoo`, `ag world`, `ag walk` and the editor's Walk it
## open full screen (`--fullscreen`), which Windows will not let you drag to another monitor.

const WINDOWED_SHARE := 0.75  # a window takes this share of its monitor's width and height


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_F11:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_F10:
		next_monitor()
		get_viewport().set_input_as_handled()


func is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func toggle_fullscreen() -> void:
	if is_fullscreen():
		var screen := DisplayServer.window_get_current_screen()
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		_fit_window(screen)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func next_monitor() -> void:
	var count := DisplayServer.get_screen_count()
	if count < 2:
		return
	var screen := (DisplayServer.window_get_current_screen() + 1) % count
	if is_fullscreen():
		# Windows keeps a full-screen window on its monitor: drop to a window, move it, and fill the new one.
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_current_screen(screen)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		_fit_window(screen)


func _fit_window(screen: int) -> void:
	## A window centred on `screen`, WINDOWED_SHARE of its usable area.
	var area := DisplayServer.screen_get_usable_rect(screen)
	var size := Vector2i(int(area.size.x * WINDOWED_SHARE), int(area.size.y * WINDOWED_SHARE))
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(area.position + (area.size - size) / 2)
