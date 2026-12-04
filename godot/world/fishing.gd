extends Node
## Fishing (interactions.gd makes this, and asks it what Q does): stand at the edge of a lake or a stream, on
## the bank or out on a jetty, look out over the water, and Q casts a line. The float lands out on the water
## and bobs there; a fish may nibble at it (small dips) and then take the bait, pulling the float under. Q
## then, while it is under (STRIKE_S), and you have it: a card says what it is and how heavy, and you slip it
## back. Strike at a nibble, or too late, and it is gone. Q while waiting reels in; so does walking off or
## turning your back on the float.
##
## What bites (FISH) goes by the water (a lake or a stream), the hour (a midsummer's, daylight.gd solar: dawn and
## dusk, day or night), the time of year and the weather; how soon something bites does too (dawn, dusk and a
## grey day best, a bright noon or the cold of winter slow). Still water frozen over (seasons.gd ice) cannot be
## fished; running water never freezes. Now and then the hook brings up rubbish (JUNK), and once in a long while
## a pike turns out to be the old pike every angler talks about (OLD_PIKE_CHANCE).
##
## The journal (Tab, finds.gd) has a page of the catch: each kind caught, the heaviest and where, and a hint for
## those not caught yet. What has been caught is kept in user://fishing.json.

const SOUNDS := preload("res://world/sounds.gd")
const SEASONS := preload("res://world/seasons.gd")
const DAYLIGHT := preload("res://world/daylight.gd")
const SAVE := "user://fishing.json"
const NEAR_M := 7.0  # the water must begin within this far ahead of you...
const FAR_M := 12.0  # ...and the float lands no further out than this
const OUT_M := 4.0  # ...and at most this far beyond the water's edge
const STEP_M := 0.5
const DEEP_M := 0.05  # a lake's water begins where it is this deep (the margins shelve gently)
const ICE_FROZEN := 0.5  # seasons.gd ice at which a lake cannot be fished
const CAST_S := 0.7
const CAST_UP_M := 2.0  # how high the float goes on its way out
const WAIT_S := Vector2(5.0, 22.0)  # before a bite, at an ordinary hour; shorter when they are biting
const NIBBLE_GAP_S := Vector2(0.9, 2.4)
const NIBBLE_S := 0.3
const STRIKE_S := 1.2  # the float is under this long: strike now
const LEAVE_M := 0.8  # walking this far from where you cast reels in
const AWAY_DEG := 100.0  # ...and so does turning this far from the float
const ROD_M := 2.2
const LINE_POINTS := 16
const OLD_PIKE_CHANCE := 0.04
const JUNK_CHANCE := 0.06

## Each kind: name, where (lake, stream or both), when it bites best (dawn_dusk, day, night or any), the seasons it
## bites in, its weight in pounds (smallest, largest), how common, what weather it likes, and the journal's hint.
const FISH := [
	{"id": "roach", "name": "Roach", "water": "lake", "when": "any", "seasons": ["spring", "summer", "autumn", "winter"],
		"lb": Vector2(0.2, 1.6), "common": 1.0, "likes": "", "hint": "In any still water, at any hour, all year."},
	{"id": "perch", "name": "Perch", "water": "both", "when": "day", "seasons": ["spring", "summer", "autumn", "winter"],
		"lb": Vector2(0.3, 3.0), "common": 0.8, "likes": "", "hint": "Lakes and streams, by day, all year."},
	{"id": "rudd", "name": "Rudd", "water": "lake", "when": "day", "seasons": ["summer"],
		"lb": Vector2(0.2, 1.8), "common": 0.6, "likes": "fair", "hint": "Near the surface of still water on warm summer days."},
	{"id": "tench", "name": "Tench", "water": "lake", "when": "dawn_dusk", "seasons": ["spring", "summer"],
		"lb": Vector2(1.5, 7.0), "common": 0.45, "likes": "overcast", "hint": "In lakes at dawn and dusk, in spring and summer."},
	{"id": "bream", "name": "Bream", "water": "lake", "when": "dawn_dusk", "seasons": ["summer", "autumn"],
		"lb": Vector2(1.5, 8.0), "common": 0.45, "likes": "overcast", "hint": "In lakes at dusk, best on a grey day."},
	{"id": "carp", "name": "Carp", "water": "lake", "when": "night", "seasons": ["summer", "autumn"],
		"lb": Vector2(3.0, 18.0), "common": 0.25, "likes": "fair", "hint": "In still water on warm nights, summer into autumn."},
	{"id": "pike", "name": "Pike", "water": "lake", "when": "day", "seasons": ["autumn", "winter", "spring"],
		"lb": Vector2(4.0, 20.0), "common": 0.25, "likes": "overcast", "hint": "In lakes by day, from autumn to spring."},
	{"id": "trout", "name": "Brown trout", "water": "stream", "when": "dawn_dusk", "seasons": ["spring", "summer", "autumn"],
		"lb": Vector2(0.4, 4.0), "common": 0.6, "likes": "rain", "hint": "In streams at dawn and dusk, spring to autumn; best after rain."},
	{"id": "grayling", "name": "Grayling", "water": "stream", "when": "day", "seasons": ["autumn", "winter"],
		"lb": Vector2(0.4, 2.5), "common": 0.5, "likes": "", "hint": "In streams by day, in autumn and winter."},
	{"id": "chub", "name": "Chub", "water": "stream", "when": "any", "seasons": ["spring", "summer", "autumn", "winter"],
		"lb": Vector2(0.5, 5.0), "common": 0.6, "likes": "", "hint": "In streams at any hour, all year."},
	{"id": "minnow", "name": "Minnow", "water": "stream", "when": "day", "seasons": ["spring", "summer", "autumn"],
		"lb": Vector2(0.01, 0.04), "common": 0.8, "likes": "fair", "hint": "In the shallows of streams on bright days."},
	{"id": "eel", "name": "Eel", "water": "both", "when": "night", "seasons": ["summer", "autumn"],
		"lb": Vector2(0.5, 4.0), "common": 0.35, "likes": "rain", "hint": "Anywhere, on dark nights in summer and autumn; best in rain."},
	{"id": "old_pike", "name": "The old pike", "water": "lake", "when": "", "seasons": [], "lb": Vector2(28.0, 31.0),
		"common": 0.0, "likes": "", "hint": "Every angler swears there is one. Keep fishing for pike."},
]
const JUNK := ["an old boot, full of weed", "a tangle of weed", "a rusty horseshoe", "a stick, very waterlogged",
	"a clay pipe, its stem snapped off"]
const CAUGHT_LINES := ["You slip it back into the water. It hangs there a moment, then is gone.",
	"You hold it a moment, cold and gleaming, then let it go.",
	"A fine fish. You ease the hook out and put it back.",
	"It thrashes, then lies still in your hands. Back it goes."]
const MISSED_LINES := ["The float bobs back up. Whatever it was has taken the bait and gone.",
	"Too slow: the line goes slack, and the bait is gone.",
	"It was there, and then it wasn't. The one that got away."]
const SOON_LINES := ["You strike at a nibble, and the fish is gone.", "Too soon: the float jumps, and the nibbling stops."]

var world: Node3D  # world.gd
var walker: CharacterBody3D  # walker.gd

var state := ""  # "" not fishing, "cast" the float flying out, "wait" on the water, "bite" pulled under
var caught := {}  # fish id -> {"n", "best" (lb), "where", "day"}
var _water := {}  # where the line is cast: water_ahead()
var _stand := Vector3.ZERO  # where you cast from
var _t := 0.0  # seconds into this state
var _bite_at := 0.0  # wait: when the bite comes
var _nibbles := []  # wait: when each nibble comes
var _nibbling := 0.0  # how long the float has been dipping (a nibble now)
var _told := false  # the first cast's card, once a walk
var _rod: MeshInstance3D
var _float: Node3D
var _line: MeshInstance3D
var _line_mesh: ImmediateMesh
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_load()


## What Q does here: ["fishing", null] while a line is out, ["fish", null] or ["ice", null] looking out over water
## you could fish (or frozen), else [].
func nearest(eye: Vector3, fwd: Vector3) -> Array:
	if state != "":
		return ["fishing", null]
	var w := water_ahead(eye, fwd)
	if w.is_empty():
		return []
	return ["ice", null] if w["frozen"] else ["fish", null]


func prompt(kind: String) -> String:
	if kind == "ice":
		return "Q  Look at the ice"
	if kind == "fish":
		return "Q  Cast a line"
	return "Q  Strike!" if state == "bite" else "Q  Reel in"


## Does it (Q): the card to show, or {}.
func act(kind: String, camera: Camera3D) -> Dictionary:
	if kind == "ice":
		return {"head": "FROZEN", "title": _place(water_ahead(camera.global_position, -camera.global_basis.z)),
			"text": "The water is frozen hard from bank to bank. No fishing here till the thaw; the streams still run, though."}
	if kind == "fish":
		return _cast(camera)
	match state:
		"bite":
			return _land()
		"wait":
			var soon := _nibbling > 0.0
			_stop()
			if soon:
				return {"head": "FISHING", "title": "Too soon", "text": _pick(SOON_LINES), "low": true}
	_stop()
	return {}


## The water you could fish ahead of you (the way `fwd` looks, flattened): {"at" (where the float would land, on
## the water), "kind" (lake or stream), "name" (the lake's, or the stream's section), "frozen"}, or {} if none.
func water_ahead(eye: Vector3, fwd: Vector3) -> Dictionary:
	if fwd.y > 0.2:
		return {}  # looking up at the sky
	var flat := Vector3(fwd.x, 0.0, fwd.z)
	if flat.length() < 0.2:
		return {}
	flat = flat.normalized()
	var streams := _streams_near(eye)
	var first := -1.0
	var best := {}
	var d := 1.0
	while d <= FAR_M:
		var p := eye + flat * d
		var w := _water_at(p.x, p.z, streams)
		if w.is_empty():
			if first >= 0.0:
				break  # the far bank
		else:
			if first < 0.0:
				if d > NEAR_M:
					return {}
				first = d
			if d - first > OUT_M:
				break
			if w["kind"] == "stream" and not best.is_empty() and best["kind"] == "stream" and w["off"] > best["off"]:
				break  # past the middle of the stream
			best = w
		d += STEP_M
	return best


## Water at (x, z): a lake's (deep enough) or a stream's; {} if none.
func _water_at(x: float, z: float, streams: Array) -> Dictionary:
	for lake in world.lakes:
		var r: Array = lake["rect"]
		if x <= r[0] or x >= r[2] or z <= r[1] or z >= r[3]:
			continue
		var level := float(lake["level"])
		var floor_y := _floor_y(x, z, level)
		if floor_y < level - DEEP_M:
			return {"at": Vector3(x, level, z), "kind": "lake", "name": String(lake["name"]), "off": 0.0,
				"frozen": float(world.season_now.get("ice", 0.0)) >= ICE_FROZEN}
	for s in streams:
		var node: Node3D = s
		var pts: PackedVector3Array = node.points
		var local := node.to_local(Vector3(x, 0.0, z))
		for i in pts.size() - 1:
			var a := Vector2(pts[i].x, pts[i].z)
			var b := Vector2(pts[i + 1].x, pts[i + 1].z)
			var q := Geometry2D.get_closest_point_to_segment(Vector2(local.x, local.z), a, b)
			var off := q.distance_to(Vector2(local.x, local.z))
			if off > node.half_width * 0.8:
				continue
			var k := 0.0 if a.distance_to(b) < 0.001 else q.distance_to(a) / a.distance_to(b)
			var y := lerpf(pts[i].y, pts[i + 1].y, k)
			var sec := node.get_parent().get_parent() as Node3D
			return {"at": node.to_global(Vector3(q.x, y, q.y)), "kind": "stream",
				"name": String(sec.get("section_name")) if sec != null else "", "off": off, "frozen": false}
	return {}


func _streams_near(at: Vector3) -> Array:
	var out := []
	var g := Vector2i(roundi(at.x / 48.0), -roundi(at.z / 48.0))
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var sec: Node3D = world._sections.get(g + Vector2i(dx, dy))
			if sec != null and sec.has_node("Streams"):
				out.append_array(sec.get_node("Streams").get_children())
	return out


func _floor_y(x: float, z: float, near_y: float) -> float:
	var space := world.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(Vector3(x, near_y + 20.0, z), Vector3(x, near_y - 40.0, z))
	var hit := space.intersect_ray(ray)
	while not hit.is_empty() and hit["collider"].name != "Floor":
		ray.exclude = ray.exclude + [hit["rid"]]
		hit = space.intersect_ray(ray)
	return hit["position"].y if not hit.is_empty() else INF


# -- the cast, the wait and the catch -----------------------------------------------------------------------

func _cast(camera: Camera3D) -> Dictionary:
	_water = water_ahead(camera.global_position, -camera.global_basis.z)
	if _water.is_empty() or _water["frozen"]:
		return {}
	walker.stop()
	_stand = walker.global_position
	_build(camera)
	state = "cast"
	_t = 0.0
	_play("reel", _float, 1.4)
	print("fishing: a line cast into %s" % _place(_water))
	if not _told:
		_told = true
		return {"head": "FISHING", "title": _place(_water), "text": "Watch the float. When it is pulled under, strike (Q). Q before then reels in.", "low": true}
	return {}


## How soon they bite now: 1 an ordinary hour; more at dawn and dusk and on a grey day, less at a bright noon,
## at night and in the cold.
func _activity() -> float:
	var h := DAYLIGHT.solar(world.hour)
	var a := 1.0
	match _part(h):
		"dawn_dusk":
			a = 1.6
		"night":
			a = 0.6
		"day":
			if h > 11.0 and h < 15.0 and world.weather == "fair":
				a = 0.7
	a *= {"overcast": 1.2, "rain": 1.3, "fog": 1.1}.get(world.weather, 1.0)
	if SEASONS.season(world.season_now.get("p", SEASONS.MIDSUMMER)) == "winter":
		a *= 0.6
	return a


static func _part(solar_h: float) -> String:
	if solar_h >= 4.0 and solar_h < 8.0 or solar_h >= 18.0 and solar_h < 22.0:
		return "dawn_dusk"
	if solar_h >= 8.0 and solar_h < 18.0:
		return "day"
	return "night"


func _start_wait() -> void:
	state = "wait"
	_t = 0.0
	_nibbling = 0.0
	_bite_at = _rng.randf_range(WAIT_S.x, WAIT_S.y) / _activity()
	_nibbles = []
	var at := _bite_at
	for i in _rng.randi_range(0, 3):
		at -= _rng.randf_range(NIBBLE_GAP_S.x, NIBBLE_GAP_S.y)
		if at > 1.0:
			_nibbles.push_front(at)
	_play("plop", _float, 0.0)


func _process(delta: float) -> void:
	if state == "":
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(_float):
		_stop()
		return
	_t += delta
	var gone := Vector2(walker.global_position.x - _stand.x, walker.global_position.z - _stand.z).length() > LEAVE_M
	var to_float: Vector3 = _water["at"] - camera.global_position
	var away := rad_to_deg((-camera.global_basis.z).signed_angle_to(to_float, Vector3.UP))
	if gone or walker.auto or walker.seated or absf(away) > AWAY_DEG:
		_stop()
		return
	var at: Vector3 = _water["at"]
	match state:
		"cast":
			var k := minf(_t / CAST_S, 1.0)
			var from := _tip()
			_float.global_position = from.lerp(at, k) + Vector3.UP * 4.0 * CAST_UP_M * k * (1.0 - k)
			if k >= 1.0:
				_start_wait()
		"wait":
			var dip := 0.0
			_nibbling = maxf(_nibbling - delta, 0.0)
			if not _nibbles.is_empty() and _t >= _nibbles[0]:
				_nibbles.pop_front()
				_nibbling = NIBBLE_S
			if _nibbling > 0.0:
				dip = 0.035 * sin(PI * _nibbling / NIBBLE_S)
			_float.global_position = at + Vector3.UP * (0.012 * sin(_t * 2.1) - dip)
			if _t >= _bite_at:
				state = "bite"
				_t = 0.0
				_play("plop", _float, 0.0, 0.8)
		"bite":
			_float.global_position = at + Vector3.UP * (-0.09 + 0.02 * sin(_t * 25.0))
			if _t >= STRIKE_S:
				_stop()
				get_parent().get_parent().show_card({"head": "FISHING", "title": "It got away", "text": _pick(MISSED_LINES), "low": true})
				return
	_draw_line()


## Struck in time: what was on the hook. The card, and it is noted.
func _land() -> Dictionary:
	var where := _place(_water)
	var kind: String = _water["kind"]
	_play("reel", _float, 0.0)
	_stop()
	if _rng.randf() < JUNK_CHANCE:
		return {"head": "FISHING", "title": "Not a fish", "text": "You reel in %s. You put it on the bank, out of everyone's way." % _pick(JUNK), "low": true}
	var f := _pick_fish(kind)
	if f.is_empty():
		return {"head": "FISHING", "title": "Nothing", "text": "You reel in an empty hook. Something had the bait off cleanly.", "low": true}
	if f["id"] == "pike" and _rng.randf() < OLD_PIKE_CHANCE:
		f = _fish("old_pike")
	var lb := _rng.randf_range(f["lb"].x, f["lb"].y)
	lb = lerpf(f["lb"].x, lb, _rng.randf())  # the small ones are commoner
	var was: Dictionary = caught.get(f["id"], {})
	var first := was.is_empty()
	var best := not first and lb > float(was["best"])
	caught[f["id"]] = {"n": int(was.get("n", 0)) + 1, "best": maxf(lb, float(was.get("best", 0.0))),
		"where": where if first or best else was["where"], "day": world.day if first or best else int(was["day"])}
	_save()
	print("fishing: %s, %s, at %s" % [f["name"], weight(lb), where])
	var note := ""
	if f["id"] == "old_pike":
		note = "\n\nThe old pike itself, scarred and enormous. Nobody will believe you. You let it go, and it sinks away like a log."
	elif first:
		note = "\n\nYour first %s. (%d of %d kinds.)" % [String(f["name"]).to_lower(), caught.size(), FISH.size()]
	elif best:
		note = "\n\nYour heaviest %s yet." % String(f["name"]).to_lower()
	return {"head": "A CATCH", "title": "%s, %s" % [f["name"], weight(lb)], "text": _pick(CAUGHT_LINES) + note, "low": true}


## Which fish takes the bait here and now: by water, hour, season and weather, weighted by how common.
func _pick_fish(kind: String) -> Dictionary:
	var part := _part(DAYLIGHT.solar(world.hour))
	var season := SEASONS.season(world.season_now.get("p", SEASONS.MIDSUMMER))
	var total := 0.0
	var weights := []
	for f in FISH:
		var w: float = f["common"]
		if w <= 0.0 or not (f["water"] == kind or f["water"] == "both") or not f["seasons"].has(season):
			weights.append(0.0)
			continue
		if f["when"] != "any" and f["when"] != part:
			w *= 0.0 if f["when"] == "night" else 0.15
		if f["likes"] != "" and f["likes"] == world.weather:
			w *= 2.0
		weights.append(w)
		total += w
	if total <= 0.0:
		return {}
	var r := _rng.randf() * total
	for i in FISH.size():
		r -= weights[i]
		if r < 0.0 and weights[i] > 0.0:
			return FISH[i].duplicate()
	return {}


func _fish(id: String) -> Dictionary:
	for f in FISH:
		if f["id"] == id:
			return f.duplicate()
	return {}


## "2 lb 6 oz", or "5 oz" under a pound.
static func weight(lb: float) -> String:
	var oz := roundi(lb * 16.0)
	if oz < 16:
		return "%d oz" % maxi(oz, 1)
	return "%d lb %d oz" % [oz / 16, oz % 16] if oz % 16 != 0 else "%d lb" % (oz / 16)


func _place(w: Dictionary) -> String:
	return String(w.get("name", "")).capitalize()


## Reel in: the rod, line and float go.
func _stop() -> void:
	state = ""
	_nibbling = 0.0
	for n in [_rod, _float, _line]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_rod = null
	_float = null
	_line = null


# -- the rod, the float and the line ------------------------------------------------------------------------

func _build(camera: Camera3D) -> void:
	_rod = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.005
	cyl.bottom_radius = 0.014
	cyl.height = ROD_M
	cyl.radial_segments = 6
	cyl.rings = 1
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.25, 0.15)
	wood.roughness = 0.6
	cyl.material = wood
	_rod.mesh = cyl
	_rod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(_rod)
	var dir := Vector3(-0.08, 0.5, -0.86).normalized()  # forward and up, a little in towards the middle
	_rod.basis = Basis(Quaternion(Vector3.UP, dir))
	_rod.position = Vector3(0.3, -0.42, -0.3) + dir * ROD_M / 2.0

	_float = Node3D.new()
	_float.top_level = true
	add_child(_float)
	var top := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.035
	ball.height = 0.07
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.9, 0.15, 0.1)
	red.emission_enabled = true
	red.emission = Color(0.5, 0.06, 0.03)  # still seen at dusk
	ball.material = red
	top.mesh = ball
	top.position.y = 0.03
	_float.add_child(top)
	var stem := MeshInstance3D.new()
	var stick := CylinderMesh.new()
	stick.top_radius = 0.006
	stick.bottom_radius = 0.012
	stick.height = 0.08
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.92, 0.9, 0.82)
	stick.material = white
	stem.mesh = stick
	stem.position.y = -0.02
	_float.add_child(stem)
	_float.global_position = _tip()

	_line = MeshInstance3D.new()
	_line.top_level = true
	_line_mesh = ImmediateMesh.new()
	_line.mesh = _line_mesh
	var thread := StandardMaterial3D.new()
	thread.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	thread.albedo_color = Color(0.85, 0.85, 0.8, 0.6)
	thread.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_line.material_override = thread
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line)
	_line.global_transform = Transform3D.IDENTITY


func _tip() -> Vector3:
	if _rod == null or not is_instance_valid(_rod):
		return walker.global_position + Vector3.UP * 1.5
	return _rod.global_transform * Vector3(0.0, ROD_M / 2.0, 0.0)


## The line from the rod's tip to the float, sagging a little while slack, taut when a fish has it.
func _draw_line() -> void:
	if _line_mesh == null:
		return
	var a := _tip()
	var b := _float.global_position + Vector3.UP * 0.06
	var sag := 0.0 if state == "bite" else 0.08 * a.distance_to(b)
	_line_mesh.clear_surfaces()
	_line_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in LINE_POINTS + 1:
		var k := float(i) / LINE_POINTS
		_line_mesh.surface_add_vertex(a.lerp(b, k) + Vector3.DOWN * sag * 4.0 * k * (1.0 - k))
	_line_mesh.surface_end()


func _play(id: String, at: Node3D, delay: float, pitch := 1.0) -> void:
	var stream := SOUNDS.stream(id)
	if stream == null or at == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.pitch_scale = pitch * _rng.randf_range(0.95, 1.05)
	p.unit_size = 4.0
	p.top_level = true
	add_child(p)
	p.global_position = at.global_position
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	if is_instance_valid(p):
		p.finished.connect(p.queue_free)
		p.play()


func _pick(lines: Array) -> String:
	return lines[_rng.randi() % lines.size()]


# -- the journal and the save ---------------------------------------------------------------------------------

## The journal page (finds.gd): [title, [[head, text, gold?, dim?]...]].
func journal() -> Array:
	var rows := []
	for f in FISH:
		var c: Dictionary = caught.get(f["id"], {})
		if c.is_empty():
			rows.append([f["name"], f["hint"], false, true])
		else:
			rows.append([f["name"], "Heaviest %s, at %s on day %d. Caught %d time%s." % [weight(float(c["best"])),
				c["where"], int(c["day"]), int(c["n"]), "" if int(c["n"]) == 1 else "s"], f["id"] == "old_pike", false])
	return ["Fishing   %d of %d kinds caught" % [caught.size(), FISH.size()], rows]


func _load() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if data is Dictionary and data.get("caught") is Dictionary:
		caught = data["caught"]


func _save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"caught": caught}, "\t"))
