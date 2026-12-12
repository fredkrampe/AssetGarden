extends CharacterBody3D
## First-person walker for the world. Strolls along a Path3D on its own (auto mode) at a walking pace with a
## gentle head bob; the mouse looks around and the view drifts back ahead when you leave it. Pressing any of
## WASD takes over (manual mode, like the zoo player); P goes back to strolling from the nearest point on
## the nearest path. It walks the walk paths in pieces (section.gd walk_pieces); at the end of a piece it
## carries on along the next, into the connected section or, at a junction, the way it has walked least lately
## (asked of `world`, see world.gd continue_from); where the way really ends it turns round and walks back.
## It chooses the way on a few metres before the end (NEXT_AHEAD_M), so it looks on across the junction, and walks
## a curve through the corner (CORNER_M either side of it) instead of the pieces' sharp turn.
## Footsteps (footsteps.gd) fall at the bottom of each head bob, and a heavier one on landing.
##
## Steps: walking into something low (a stepping stone, a kerb, a doorstep) it steps up onto it, up to
## STEP_UP_M, in either mode, and the view rises smoothly instead of popping up. Strolling, the point it walks
## towards waits while it is held up, and if it is still stuck after STUCK_S it hops, as you would. If hopping
## does not get it past (GIVE_UP_HOPS: something solid across the way), it turns round and walks back.
##
## Getting unstuck: H puts it back on the nearest walk path, on its feet, and strolls on from there (in either
## mode; pressed again within 10 s, RESCUE_ON_M further on). Strolling, it does the same by itself when it has made no headway for RESCUE_AFTER_S (wedged, or
## turning round and round on the same spot), a little further along the way it was going, and prints where.
## Halting: strolling along `halt_path` past `halt_at` (world.gd sets them: `ag walk --stop` arriving), it stops
## there and stands, as if you had taken over; P strolls on. Talking to a villager (Q) stops it the same way. While the world's destination picker is open (F,
## world.gd `picking`) its keys are typed into that, not walked with.
## Flying (flight.gd sets `flying`): the walker is left alone, flight.gd moves it and its camera; P and H wait.
## Glow: L lights or puts out a warm, magical glow carried with you (glow.gd), to see the way ahead and to the
## sides at night.
## Physical key codes throughout, so the project needs no input map.

const FOOTSTEPS := preload("res://world/footsteps.gd")
const GLOW := preload("res://world/glow.gd")

const STROLL_SPEED := 1.1
const WALK_SPEED := 3.0
const RUN_SPEED := 7.0
const JUMP_SPEED := 4.5
const GRAVITY := 9.8
const MOUSE_SENSITIVITY := 0.0025
const EYE_HEIGHT := 1.7
const SIT_EYE := 1.1  # the eye on a bench
const LOOK_AHEAD_M := 3.0     # aim the body at the path this far ahead: smooths the corners
const CORNER_M := 2.0  # strolling onto the next piece: a curve from this far before the junction to this far after
const NEXT_AHEAD_M := LOOK_AHEAD_M + CORNER_M  # ...and the way on is chosen this far before the end
const TURN_RATE := 2.5        # how fast the body swings to the path direction (1/s)
const RECENTRE_AFTER_S := 2.5  # auto mode: idle mouse time before the view drifts back ahead
const END_PAUSE_S := 1.5
const LAND_AFTER_S := 0.3  # time off the ground before coming down sounds as a landing (not a bump)
const STEP_UP_M := 0.45  # the highest step it walks up onto
const STEP_REACH_M := 0.3  # how far onto the step it moves (so it stands on the top, not on its edge)
const SNAP_DOWN_M := 0.45  # stepping down this far it keeps its feet (no fall, no landing thump)
const LEAD_M := 1.0  # strolling: the point on the path stays within this far ahead of it
const STUCK_S := 0.6  # strolling: held up this long (on the ground), it hops
const HOP_SPEED := 3.6  # about 0.65 m up
const GIVE_UP_HOPS := 4  # hops in a row that get it nowhere before it turns round
const RESCUE_AFTER_S := 10.0  # strolling: no headway (never RESCUE_MOVE_M from where it was) for this long
const RESCUE_MOVE_M := 2.5    # and it is put back. A dead end costs at most about 7 s of this (2.5 m there,
                              # back, and away again at 1.1 m/s; the pause at the end does not count)
const RESCUE_ON_M := 3.0  # ...this far on along the way it was going, past whatever held it

var path: Path3D  # set before adding to the tree
var _gravity := GRAVITY
var _jump_speed := JUMP_SPEED
var world: Node   # optional: provides continue_from() and nearest_path() for walking across sections
var auto := true
var look_scale := 1.0  # the mouse turns the view this much slower or faster (photos.gd: slower when zoomed in)
var flying := false  # flight.gd is flying it somewhere: no walking, no physics
var seated := false  # on a bench (interactions.gd sit): WASD, Space, P, H or Q gets up
var halt_path: Path3D  # strolling along this piece past halt_at, it stops and stands (world.gd _arrive)
var halt_at := -1.0

var _camera: Camera3D
var _glow: Node3D
var _offset := 0.0    # distance along the path, metres
var _dir := 1.0       # +1 forward along the path, -1 walking it back
var _pause := 0.0
var _idle_look := 0.0
var _bob_t := 0.0
var _footsteps: Node
var _air_s := 0.0  # time since last on the ground
var _stuck_s := 0.0  # strolling: how long it has been held up
var _hops := 0  # strolling: hops in a row while held up
var _anchor := Vector3.ZERO  # strolling: where it was when the no-headway clock last started
var _no_headway_s := 0.0
var _last_h_ms := -100000  # when H was last pressed
var _next := {}  # the way on from the end it is walking towards, once chosen ({} there: turn round)
var _next_known := false
var _next_key := []  # [path, dir] it was chosen for
var _corner := {}  # walking out of a corner onto the next piece: {path, from, r, p0, p1, p2}


func _ready() -> void:
	if world != null and "environment" in world:  # world.yaml environment: (a low-gravity moon, a heavy planet)
		_gravity = float(world.environment.get("gravity", GRAVITY))
		_jump_speed = float(world.environment.get("jump_speed", JUMP_SPEED))
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.8
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)

	_camera = Camera3D.new()
	_camera.position.y = EYE_HEIGHT
	_camera.fov = 75
	add_child(_camera)
	_camera.make_current()
	_glow = GLOW.new()
	_camera.add_child(_glow)
	floor_snap_length = SNAP_DOWN_M
	if world != null:
		_footsteps = FOOTSTEPS.new()
		_footsteps.world = world
		_footsteps.walker = self
		add_child(_footsteps)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if path != null and path.curve != null and path.curve.point_count >= 2:
		global_position = _path_point(_offset)  # where it was set to start (world.gd _set_off), facing its way
		rotation.y = _yaw_towards(_path_point(_offset + _dir * LOOK_AHEAD_M))
	else:
		auto = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if auto:  # the body follows the path; the mouse turns the head
			_camera.rotation.y = clampf(_camera.rotation.y - event.relative.x * MOUSE_SENSITIVITY * look_scale, -2.2, 2.2)
			_idle_look = 0.0
		else:
			rotate_y(-event.relative.x * MOUSE_SENSITIVITY * look_scale)
		_camera.rotation.x = clampf(_camera.rotation.x - event.relative.y * MOUSE_SENSITIVITY * look_scale, -1.5, 1.5)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
					else Input.MOUSE_MODE_CAPTURED
		elif flying and event.physical_keycode in [KEY_P, KEY_H]:
			pass
		elif event.physical_keycode == KEY_P and path != null:
			if auto:
				_go_manual()
			else:
				_go_auto()
		elif event.physical_keycode == KEY_H and path != null:
			# pressed again soon after (the nearest bit of path was blocked too): on past it
			var now := Time.get_ticks_msec()
			put_on_path(RESCUE_ON_M if now - _last_h_ms < 10000 else 0.0)
			_last_h_ms = now
		elif event.physical_keycode == KEY_L and not (world != null and world.get("picking")):
			_glow.lit = not _glow.lit
			print("walker: the glow %s" % ("lit" if _glow.lit else "out"))
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if flying:
		return
	if auto and _wasd_pressed():
		_go_manual()
	if auto:
		_stroll(delta)
	else:
		_manual(delta)
	if is_on_floor():
		if _air_s > LAND_AFTER_S and _footsteps != null:
			_footsteps.land()
		_air_s = 0.0
	else:
		_air_s += delta


func _stroll(delta: float) -> void:
	var length := path.curve.get_baked_length()
	var speed := STROLL_SPEED * (2.5 if _key(KEY_SHIFT) else 1.0)
	if _pause > 0.0:
		_pause -= delta
		speed = 0.0
	var behind := _target(length) - global_position
	if Vector2(behind.x, behind.z).length() > LEAD_M:  # held up: the path waits
		speed = 0.0
	_offset += _dir * speed * delta
	if path == halt_path and halt_at >= 0.0 and (_offset - halt_at) * _dir >= 0.0:
		_offset = halt_at
		halt_path = null
		halt_at = -1.0
		_go_manual()
		print("walker: stopped here; P strolls on")
		return
	# reaching the end it is walking towards (not the one it just turned round at, while it pauses there)
	if (_dir > 0.0 and _offset >= length) or (_dir < 0.0 and _offset <= 0.0):
		var overshoot := (_offset - length) if _offset >= length else -_offset
		_offset = clampf(_offset, 0.0, length)
		var next := _upcoming(length, true)
		_forget_next()
		if next.is_empty():  # the road ends here: turn round
			_dir = -_dir
			_pause = END_PAUSE_S
		else:  # walk on: into the connected section, or the way it chose at a junction, round the corner
			var r := _corner_r(length, next)
			var p0 := _path_point(clampf(_offset - _dir * r, 0.0, length))
			var p1 := _path_point(_offset)
			path = next["path"]
			world.walked(path)
			_dir = next["dir"]
			length = path.curve.get_baked_length()
			var start: float = next["offset"]
			_offset = clampf(start + _dir * overshoot, 0.0, length)
			_corner = {"path": path, "from": start, "r": r, "p0": p0, "p1": p1,
					"p2": _path_point(clampf(start + _dir * r, 0.0, length))}

	var target := _target(length)
	var to_target := target - global_position
	to_target.y = 0.0
	velocity.x = to_target.x / delta
	velocity.z = to_target.z / delta
	var flat := Vector2(velocity.x, velocity.z).limit_length(RUN_SPEED * 2.0)  # catch up, never teleport
	velocity.x = flat.x
	velocity.z = flat.y
	if not is_on_floor():
		velocity.y -= _gravity * delta
	_move(delta)
	var left := target - global_position
	if is_on_floor() and Vector2(left.x, left.z).length() > 0.5:
		_stuck_s += delta
		if _stuck_s > STUCK_S:
			_stuck_s = 0.0
			_hops += 1
			if _hops > GIVE_UP_HOPS:  # blocked: go back the way it came
				_hops = 0
				_dir = -_dir
				_forget_next()
				_corner = {}
				_offset = clampf(path.curve.get_closest_offset(path.to_local(global_position)), 0.0, length)
				_pause = END_PAUSE_S
			else:
				velocity.y = HOP_SPEED
	else:
		_stuck_s = 0.0
		if is_on_floor():  # walking freely again (not just up in the air on a hop)
			_hops = 0

	# no headway for a long while (wedged, or turning round and round on one spot): put it back on the path
	# (a pause at a turn holds the clock rather than restarting it, or turning round on the spot would never count)
	var moved := global_position - _anchor
	if Vector2(moved.x, moved.z).length() > RESCUE_MOVE_M:
		_anchor = global_position
		_no_headway_s = 0.0
	elif _pause <= 0.0:
		_no_headway_s += delta
		if _no_headway_s > RESCUE_AFTER_S:
			var where := ""
			if world != null and world.has_method("section_at"):
				var sec: Node3D = world.section_at(global_position.x, global_position.z)
				if sec != null:
					var local := sec.to_local(global_position)
					where = " in %s at (%.1f, %.1f)" % [sec.section_name, local.x, local.z]
			print("walker: stuck%s (world %.1f, %.1f, %.1f); put back on the path" \
					% [where, global_position.x, global_position.y, global_position.z])
			put_on_path(RESCUE_ON_M)
			return
		length = path.curve.get_baked_length()

	var ahead := _ahead(length)
	if ahead.distance_to(global_position) > 0.2:
		rotation.y = lerp_angle(rotation.y, _yaw_towards(ahead), 1.0 - exp(-TURN_RATE * delta))

	_idle_look += delta
	if _idle_look > RECENTRE_AFTER_S:
		_camera.rotation.y = lerp_angle(_camera.rotation.y, 0.0, 1.0 - exp(-1.2 * delta))
		_camera.rotation.x = lerpf(_camera.rotation.x, 0.0, 1.0 - exp(-1.2 * delta))
	_bob(delta, speed)


func _manual(delta: float) -> void:
	if seated:
		if _wasd_pressed() or _key(KEY_SPACE):
			seated = false
		else:
			velocity = Vector3.ZERO
			_camera.position.y = lerpf(_camera.position.y, SIT_EYE, 1.0 - exp(-4.0 * delta))
			return
	var move := Vector3.ZERO
	if _key(KEY_W):
		move.z -= 1.0
	if _key(KEY_S):
		move.z += 1.0
	if _key(KEY_A):
		move.x -= 1.0
	if _key(KEY_D):
		move.x += 1.0
	move = global_transform.basis * move
	move.y = 0.0
	move = move.normalized()
	var speed := RUN_SPEED if _key(KEY_SHIFT) else WALK_SPEED
	velocity.x = move.x * speed
	velocity.z = move.z * speed
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif _key(KEY_SPACE):
		velocity.y = _jump_speed
	_move(delta)
	_bob(delta, speed if move != Vector3.ZERO else 0.0)


## move_and_slide, stepping up onto anything low it walks into.
func _move(delta: float) -> void:
	var on_floor := is_on_floor()
	var from := global_position
	var wanted := Vector3(velocity.x, 0.0, velocity.z) * delta
	move_and_slide()
	var moved := global_position - from
	moved.y = 0.0
	if on_floor and velocity.y <= 0.0 and is_on_wall() and wanted.length() > 0.001 			and moved.length() < wanted.length() * 0.5:
		_step_up(wanted - moved)


## Up onto a step ahead (the way of `motion`), if there is one no higher than STEP_UP_M with room above it
## and a floor on top; the view is lowered by the rise and eases back up (_bob).
func _step_up(motion: Vector3) -> bool:
	var start := global_transform
	var up := Vector3.UP * STEP_UP_M
	if test_move(start, up):
		return false
	var fwd := motion.normalized() * maxf(motion.length(), STEP_REACH_M)
	var raised := start.translated(up)
	if test_move(raised, fwd):
		return false
	var ahead := raised.translated(fwd)
	var hit := KinematicCollision3D.new()
	if not test_move(ahead, -up, hit) or hit.get_normal().angle_to(Vector3.UP) > floor_max_angle:
		return false
	var rise := STEP_UP_M - hit.get_travel().length()
	if rise <= 0.02:
		return false
	global_position = ahead.origin + hit.get_travel()
	velocity.y = 0.0
	_camera.position.y -= rise
	return true


## Back on its feet on the nearest walk path, `on` metres further along the way it was going, strolling.
func put_on_path(on: float) -> void:
	if world != null:
		path = world.nearest_path(global_position, path)
	var length := path.curve.get_baked_length()
	_offset = clampf(path.curve.get_closest_offset(path.to_local(global_position)) + _dir * on, 0.0, length)
	_forget_next()
	_corner = {}
	global_position = _path_point(_offset) + Vector3.UP * 0.2
	velocity = Vector3.ZERO
	seated = false
	rotation.y = _yaw_towards(_path_point(clampf(_offset + _dir * LOOK_AHEAD_M, 0.0, length)))
	_camera.rotation = Vector3.ZERO
	_camera.position.y = EYE_HEIGHT
	_hops = 0
	_stuck_s = 0.0
	_pause = 0.0
	_anchor = global_position
	_no_headway_s = 0.0
	auto = true
	_idle_look = 0.0
	if world != null and world.has_method("resumed"):
		world.resumed()


func _go_manual() -> void:
	auto = false
	rotation.y += _camera.rotation.y  # keep looking where the head was looking
	_camera.rotation.y = 0.0


## Stop strolling and stand, as if you had taken over (interactions.gd: talking to a villager); P strolls on.
## True if it was strolling.
func stop() -> bool:
	var was := auto
	if auto:
		_go_manual()
	velocity = Vector3.ZERO
	return was


## Sit down at `at` (the feet), facing `yaw` (interactions.gd: a bench). Moving gets up again.
func sit(at: Vector3, yaw: float) -> void:
	if auto:
		_go_manual()
	global_position = at
	rotation.y = yaw
	_camera.rotation = Vector3(-0.06, 0.0, 0.0)
	velocity = Vector3.ZERO
	seated = true


func _go_auto() -> void:
	seated = false
	if world != null:  # you may have walked into another section by hand
		path = world.nearest_path(global_position, path)
	var local := path.to_local(global_position)
	_offset = path.curve.get_closest_offset(local)
	_forget_next()
	_corner = {}
	auto = true
	_idle_look = 0.0
	if world != null and world.has_method("resumed"):
		world.resumed()  # walking somewhere: which way along this path that is from here


func _bob(delta: float, speed: float) -> void:
	if speed > 0.0 and is_on_floor():
		var before := _bob_t
		_bob_t += delta * speed * 1.4  # about two steps per metre-and-a-half
		# a foot comes down at the bottom of each bob (sin is lowest at 0.75 of a cycle)
		if _footsteps != null and floorf(before - 0.75) != floorf(_bob_t - 0.75):
			_footsteps.step(speed)
	var target := EYE_HEIGHT + (0.025 * sin(_bob_t * TAU) if speed > 0.0 else 0.0)
	_camera.position.y = lerpf(_camera.position.y, target, 1.0 - exp(-10.0 * delta))


## A key held down, unless it is being typed into the destination picker.
func _key(key: Key) -> bool:
	return Input.is_physical_key_pressed(key) and not (world != null and world.get("picking"))


func _wasd_pressed() -> bool:
	return _key(KEY_W) or _key(KEY_A) \
			or _key(KEY_S) or _key(KEY_D)


func _path_point(offset: float) -> Vector3:
	return path.to_global(path.curve.sample_baked(offset))


## The way on from the end it is walking towards (world.gd continue_from), chosen once it is within NEXT_AHEAD_M
## of it, or at the end itself (`now`); {} before then, or where it will turn round.
func _upcoming(length: float, now := false) -> Dictionary:
	if _next_known and _next_key == [path, _dir]:
		return _next
	var left := (length - _offset) if _dir > 0.0 else _offset
	if world == null or (left > NEXT_AHEAD_M and not now):
		return {}
	_next = world.continue_from(path, _path_point(length if _dir > 0.0 else 0.0))
	_next_known = true
	_next_key = [path, _dir]
	return _next


func _forget_next() -> void:
	_next = {}
	_next_known = false
	_next_key = []


## How far either side of the junction the corner's curve runs: CORNER_M, or less on a short piece.
func _corner_r(length: float, next: Dictionary) -> float:
	var other: Path3D = next["path"]
	return minf(CORNER_M, minf(length, other.curve.get_baked_length()) * 0.5)


func _next_point(next: Dictionary, along: float) -> Vector3:
	var other: Path3D = next["path"]
	var at := clampf(next["offset"] + next["dir"] * along, 0.0, other.curve.get_baked_length())
	return other.to_global(other.curve.sample_baked(at))


## Where strolling walks to now: the path, or the curve through a corner near a junction.
func _target(length: float) -> Vector3:
	if not _corner.is_empty():  # just round the corner, walking out of it
		var gone := (_offset - float(_corner["from"])) * _dir
		var r: float = _corner["r"]
		if _corner["path"] == path and gone >= 0.0 and gone < r:
			return _bezier(_corner["p0"], _corner["p1"], _corner["p2"], 0.5 + 0.5 * gone / r)
		_corner = {}
	var next := _upcoming(length)
	if not next.is_empty():  # coming up to the junction, walking into the corner
		var r := _corner_r(length, next)
		var end := length if _dir > 0.0 else 0.0
		var left := absf(end - _offset)
		if left < r:
			return _bezier(_path_point(end - _dir * r), _path_point(end), _next_point(next, r), 0.5 - 0.5 * left / r)
	return _path_point(_offset)


## The point LOOK_AHEAD_M on along the way, carrying on onto the next piece once it is chosen.
func _ahead(length: float) -> Vector3:
	var on := _offset + _dir * LOOK_AHEAD_M
	if on > length or on < 0.0:
		var next := _upcoming(length)
		if not next.is_empty():
			return _next_point(next, (on - length) if on > length else -on)
	return _path_point(clampf(on, 0.0, length))


func _bezier(p0: Vector3, p1: Vector3, p2: Vector3, f: float) -> Vector3:
	var g := 1.0 - f
	return p0 * (g * g) + p1 * (2.0 * g * f) + p2 * (f * f)


func _yaw_towards(point: Vector3) -> float:
	var d := point - global_position
	return atan2(-d.x, -d.z)
