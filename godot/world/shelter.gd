extends Node3D
## Shelter and the weather's sound (world.gd makes this with the ambience, on walks): where you stand, and what
## the wind and the rain sound like there.
##
## - Under a roof: close in under a house's eaves (within EAVES_M of its walls: the houses' collision is their
##   walls, so the eaves are worked out from their size, house_placeholder.gd), or under anything else solid
##   overhead within ROOF_M, felt for with rays straight up from your eyes and round them (roof, 0-1; a tree's
##   hull counts as its leaves, not a roof; the props' hulls are solid from the ground up, so few have room
##   under them). The rain stops at it: a collision box under the roof, the size of the roof above you (or the
##   house and its eaves), takes the falling drops (and flakes) away, so you stand in the dry. You hear the rain
##   drumming on the roof over you (sounds rain_roof), and the downpour beyond dulled.
## - Under a tree: within the canopy of a tree (TREES: how far it spreads, how high its lowest leaves are and how
##   much rain it keeps off, times its scale; broadleaves keep off less as they go bare, seasons.gd "bare"),
##   the rain patters on the leaves overhead (rain_leaves) and less reaches you; the drops are kept off under
##   it as under a roof. After rain, while the ground is still wet, drops go on falling from the trees (drips).
## - The wind gusts: a slow swell and ease (GUST), heard and seen in the plants (world.gd wind_gust); it blows
##   harder up on a rise than down in a hollow (how far the ground here stands above the ground round about,
##   EXPOSED_M), and is quieter under a roof.
##
## In rain, under a roof or a tree, Q offers to wait it out (interactions.gd): you sit, and the clock hurries
## on till the rain has passed (world.gd wait_out_rain).

const ROOF_M := 10.0  # a roof higher than this over you is no shelter
const ROOF_OFF_M := 0.7  # the rays round the middle one, this far out
const ROOF_REACH_M := 4.0  # how far out the roof is felt for, for the box that keeps the rain off
const SCAN_S := 0.25
const AROUND_S := 1.0  # how often the ground round about is looked at (for exposure)
const EXPOSED_M := 12.0  # standing this far above the ground round about, the wind is at its fullest
const EXPOSED_GAIN := 0.6  # ...this much more of it
const AROUND_M := 30.0
const ROOF_WIND := 0.55  # under a roof the wind is this much quieter
const EAVES_M := 0.75  # standing this near a house's wall, you are under its eaves...
const EAVES_ROOF := 0.7  # ...this much of a roof
const GUST := 0.4  # how far the wind swells and eases round its level
const GUST_HZ := 0.09
const SMOOTH := 3.0
## Tree id -> [canopy radius m, height of its lowest leaves m, how much rain it keeps off, evergreen], times scale.
const TREES := {
	"tree_oak_01": [3.6, 2.6, 0.9, false], "tree_oak_02": [2.3, 2.0, 0.75, false],
	"tree_oak_ancient": [4.6, 2.6, 0.95, false], "tree_birch_01": [2.0, 3.0, 0.55, false],
	"tree_birch_02": [2.1, 2.6, 0.55, false], "tree_fir_01": [2.4, 1.8, 0.95, true],
	"tree_fir_02": [1.8, 1.1, 0.9, true],
}

var world: Node3D  # world.gd

var roof := 0.0  # how much of a roof is over you, 0-1
var leaves := 0.0  # how much a tree's canopy covers you (after its leaves have gone in winter), 0-1
var exposure := 0.0  # how high and open the ground here is, 0-1
var gust := 1.0  # the wind's swell now (round 1)
var _roof_s := 0.0  # smoothed, for the sound
var _leaves_s := 0.0
var _box: GPUParticlesCollisionBox3D
var _trees := {}  # section instance id -> [[prop, radius, low, keeps off, evergreen]...]
var _noise := FastNoiseLite.new()
var _t := 0.0
var _wait := 0.0
var _around := 0.0


func _ready() -> void:
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.seed = randi()
	_noise.frequency = 1.0
	_box = GPUParticlesCollisionBox3D.new()
	_box.top_level = true
	_box.visible = false
	add_child(_box)


## Whether you are sheltered enough to wait out the rain here.
func sheltered() -> bool:
	return roof >= 0.5 or leaves >= 0.5


## What keeps the rain off: "roof", "tree" or "".
func cover() -> String:
	if roof >= 0.5:
		return "roof" if roof > EAVES_ROOF else "eaves"
	return "tree" if leaves >= 0.5 else ""


## How loud the wind is here, times its level (ambience.gd).
func wind_factor() -> float:
	return gust * (1.0 + EXPOSED_GAIN * exposure) * (1.0 - ROOF_WIND * _roof_s)


## How the beds of weather sound here (ambience.gd): {"rain" open rain's share, "roof", "leaves", "drips",
## "muffle" how dulled the open rain is}, each 0-1.
func rain_mix() -> Dictionary:
	var rain: float = world.weather_now()["rain"] * (1.0 - world.snowing())
	var drip := clampf(float(world.wet) * 1.4 - 0.2, 0.0, 1.0) * _leaves_s * clampf(1.0 - rain / 0.3, 0.0, 1.0)
	return {"rain": 1.0 - 0.65 * _roof_s - 0.35 * _leaves_s, "roof": rain * _roof_s, "leaves": rain * _leaves_s,
		"drips": drip * (1.0 - world.snowing()), "muffle": maxf(_roof_s, 0.5 * _leaves_s)}


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_t += delta
	var n := _noise.get_noise_1d(_t * GUST_HZ * 10.0) * 0.7 + _noise.get_noise_1d(_t * GUST_HZ * 37.0) * 0.3
	gust = 1.0 + GUST * n
	world.wind_gust = 1.0 + 0.6 * GUST * n  # the plants sway with it, a little less
	var k := clampf(SMOOTH * delta, 0.0, 1.0)
	_roof_s = lerpf(_roof_s, roof, k)
	_leaves_s = lerpf(_leaves_s, leaves, k)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = SCAN_S
	var eye := camera.global_position
	var top := _roof_over(eye)
	var house := _eaves_over(eye)
	if not house.is_empty() and EAVES_ROOF > roof:
		roof = EAVES_ROOF
	var tree := _canopy_over(eye)
	_around -= SCAN_S
	if _around <= 0.0:
		_around = AROUND_S
		exposure = _exposure(eye)
	if house.is_empty():
		_keep_rain_off(eye, top, tree)
	else:
		_keep_rain_off_house(house)


## How much of a roof is over `eye` (roof), and where its underside is: [height, hits].
func _roof_over(eye: Vector3) -> float:
	var hits := 0
	var low := INF
	for off in [Vector3.ZERO, Vector3(ROOF_OFF_M, 0, 0), Vector3(-ROOF_OFF_M, 0, 0), Vector3(0, 0, ROOF_OFF_M),
			Vector3(0, 0, -ROOF_OFF_M)]:
		var y := _up_hit(eye + off)
		if y != INF:
			hits += 1
			low = minf(low, y)
	roof = hits / 5.0
	return low


## The underside of whatever is straight over `p` within ROOF_M (not the walker, not a tree), or INF.
func _up_hit(p: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(p, p + Vector3.UP * ROOF_M)
	var walker: Node = world.get("_walker")
	if walker != null:
		ray.exclude = [walker.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit["collider"].name == "Floor" or _is_tree(hit["collider"]):
		return INF
	return hit["position"].y


static func _is_tree(body: Node) -> bool:
	var n := body
	while n != null and not (n is Node3D and n.scene_file_path != ""):
		n = n.get_parent()
	return n != null and TREES.has(n.scene_file_path.get_file().get_basename())


## The house whose eaves `eye` stands under (outside its walls, within EAVES_M of them), or null: [house, size].
func _eaves_over(eye: Vector3) -> Array:
	for sec in _sections_near(eye):
		var houses: Node = sec.get_node_or_null("Buildings")
		if houses == null:
			continue
		for h in houses.get_children():
			if not (h is Node3D and "size" in h):
				continue
			var size: Vector3 = h.size
			var local: Vector3 = h.to_local(eye)
			if local.y > size.y:
				continue
			var out_x := absf(local.x) - size.x / 2.0
			var out_z := absf(local.z) - size.z / 2.0
			if maxf(out_x, out_z) > 0.0 and out_x < EAVES_M and out_z < EAVES_M:
				return [h, size]
	return []


## The rain kept off over a house and its eaves (you stand close in under them).
func _keep_rain_off_house(house: Array) -> void:
	var h: Node3D = house[0]
	var size: Vector3 = house[1]
	_box.visible = world.weather_now()["rain"] > 0.01
	_box.global_transform = Transform3D(h.global_basis.orthonormalized(), h.to_global(Vector3(0.0, size.y + 0.1, 0.0)))
	_box.size = Vector3(size.x + 2.0 * EAVES_M + 0.4, 0.4, size.z + 2.0 * EAVES_M + 0.4)


## The tree whose canopy covers `eye` most (leaves, 0-1): [the tree, radius, lowest leaves' height], or [].
func _canopy_over(eye: Vector3) -> Array:
	var bare: float = world.season_now.get("bare", 0.0)
	var best := []
	var most := 0.0
	for sec in _sections_near(eye):
		for t in _trees_of(sec):
			var prop: Node3D = t[0]
			if not is_instance_valid(prop):
				continue
			var at := prop.global_position
			var d := Vector2(at.x - eye.x, at.z - eye.z).length()
			if d >= t[1] or eye.y > at.y + t[2] + 1.5:
				continue
			var keeps: float = t[3] * (1.0 if t[4] else 1.0 - 0.85 * bare)
			var c: float = keeps * clampf(1.6 * (1.0 - d / t[1]), 0.0, 1.0)
			if c > most:
				most = c
				best = [prop, t[1], at.y + t[2]]
	leaves = most
	return best


## A box that takes the falling rain away, under the roof or the canopy over you (none if neither, or no rain).
func _keep_rain_off(eye: Vector3, roof_y: float, tree: Array) -> void:
	var raining: bool = world.weather_now()["rain"] > 0.01
	_box.visible = false
	if not raining:
		return
	if roof >= 0.4 and roof_y != INF:
		var ext := {}
		for dir in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			var reach := 0.0
			var r := 0.5
			while r <= ROOF_REACH_M:
				if _up_hit(eye + dir * r) == INF:
					break
				reach = r
				r += 0.5
			ext[dir] = reach + 0.25
		var x0: float = eye.x - ext[Vector3.LEFT]
		var x1: float = eye.x + ext[Vector3.RIGHT]
		var z0: float = eye.z - ext[Vector3.FORWARD]
		var z1: float = eye.z + ext[Vector3.BACK]
		_box.size = Vector3(x1 - x0, 0.4, z1 - z0)
		_box.global_transform = Transform3D(Basis(), Vector3((x0 + x1) / 2.0, roof_y + 0.2, (z0 + z1) / 2.0))
		_box.visible = true
	elif not tree.is_empty() and leaves >= 0.3:
		var r: float = tree[1] * 0.85
		_box.size = Vector3(r * 2.0, 0.6, r * 2.0)
		var at: Vector3 = tree[0].global_position
		_box.global_transform = Transform3D(Basis(), Vector3(at.x, tree[2] + 0.5, at.z))
		_box.visible = true


## How far the ground at `eye` stands above the ground round about, as 0-1 of EXPOSED_M.
func _exposure(eye: Vector3) -> float:
	var here := _floor_y(eye)
	if here == INF:
		return exposure
	var sum := 0.0
	var count := 0
	for i in 8:
		var a := TAU * i / 8.0
		var y := _floor_y(eye + Vector3(cos(a), 0.0, sin(a)) * AROUND_M)
		if y != INF:
			sum += y
			count += 1
	if count == 0:
		return exposure
	return clampf((here - sum / count) / EXPOSED_M, 0.0, 1.0)


func _floor_y(p: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 60.0, p.z), Vector3(p.x, p.y - 80.0, p.z))
	var hit := space.intersect_ray(ray)
	while not hit.is_empty() and hit["collider"].name != "Floor":
		ray.exclude = ray.exclude + [hit["rid"]]
		hit = space.intersect_ray(ray)
	return hit["position"].y if not hit.is_empty() else INF


func _sections_near(at: Vector3) -> Array:
	var out := []
	var g := Vector2i(roundi(at.x / 48.0), -roundi(at.z / 48.0))
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var sec: Node3D = world._sections.get(g + Vector2i(dx, dy))
			if sec != null:
				out.append(sec)
	return out


## The trees of a section (found again for a section swapped in after an edit).
func _trees_of(sec: Node3D) -> Array:
	var key := sec.get_instance_id()
	if _trees.has(key):
		return _trees[key]
	var list := []
	var holder := sec.get_node_or_null("Props")
	if holder != null:
		for prop in holder.get_children():
			if not prop is Node3D or prop.scene_file_path == "":
				continue
			var id: String = prop.scene_file_path.get_file().get_basename()
			if TREES.has(id):
				var s: float = prop.global_basis.get_scale().y
				var t: Array = TREES[id]
				list.append([prop, t[0] * s, t[1] * s, t[2], t[3]])
	_trees[key] = list
	return list
