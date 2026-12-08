extends Node
## The signposts' words: arms that point to the places round about, and street signs that name the street.
##
## - A crossroads signpost (ARMS: the asset is a post and one blank arm, its parts kept apart by the build) loses
##   its arm and gets a copy of it for each neighbouring section a connector of its own section leads into,
##   turned to point at that connector (the nearest one, where two lead to the same place), the square end at
##   the post. The arms stack down the post in compass order. Each has the place's name lettered on both faces.
##   A signpost whose ways all lead off into unbuilt land keeps its one blank arm.
## - A street sign (BOARDS: one mesh, a board on a pole) has its own section's name on both faces of the board.
## - Names come from world.title_of (world.yaml's title, else the id capitalised). The lettering is shaded, so it
##   darkens with the light, and is only drawn within SEEN_M.
## - Each signpost keeps what its arms say as the meta "signs", [[compass word, name], ...] in compass order, for
##   the Q card (interactions.gd).
##
## Which way a board stands, which way is its length and which end is the arrow are read off the mesh: the axis
## that stands most upright in the prop is up, the longer of the other two is the length, and the arrow is the
## end whose outermost vertices span the least height.

## asset id -> [name ending of the post's mesh, name ending of the arm's]
const ARMS := {"signpost_crossroads": ["_post", "_arm"]}
const BOARDS := ["sign_street"]
const STEPS := {"north": Vector2i(0, 1), "east": Vector2i(1, 0), "south": Vector2i(0, -1), "west": Vector2i(-1, 0)}
const COMPASS := ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]
const INK := Color(0.11, 0.08, 0.06)
const FONT_PX := 64
const LETTER_H := 0.62  # the lettering's height, as a share of the board's
const LETTER_W := 0.76  # the most of the board's length the lettering may take
const ARROW_CLEAR := 0.07  # the lettering sits this share of an arm's length back from its middle, clear of the point
const ARM_GAP := 1.25  # each arm sits this many arm heights below the one above
const SEEN_M := 32.0

var world: Node3D  # world.gd: its sections and the titles

var _font: SystemFont
var _shapes := {}  # Mesh -> what _board_shape read off it


func _ready() -> void:
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Book Antiqua", "Times New Roman", "serif"])
	_font.font_weight = 700
	for grid in world._sections:
		var section: Node3D = world._sections[grid]
		var props := section.get_node_or_null("Props")
		if props == null:
			continue
		for prop in props.get_children():
			if not prop is Node3D:
				continue
			var id := prop.scene_file_path.get_file().get_basename()
			if ARMS.has(id):
				_arms(prop, id, section, grid)
			elif id in BOARDS:
				_street_sign(prop, section)


## Sets the arms of one crossroads signpost.
func _arms(prop: Node3D, id: String, section: Node3D, grid: Vector2i) -> void:
	for old in prop.get_children():  # made before, by a signposts node since freed
		if String(old.name).begins_with("SignArm"):
			old.free()
	var post := _mesh_ending(prop, ARMS[id][0])
	var arm := _mesh_ending(prop, ARMS[id][1])
	if post == null or arm == null:
		return
	arm.visible = true
	# the places this section leads to, by the connector nearest the post
	var at := Vector2(prop.global_position.x, prop.global_position.z)
	var ways := {}  # neighbour name -> [distance, direction (world xz)]
	for c in section.connectors():
		if not STEPS.has(c["edge"]):
			continue
		var beyond: Node3D = world._sections.get(grid + STEPS[c["edge"]])
		if beyond == null:
			continue
		var to: Vector2 = Vector2(c["global"].x, c["global"].z) - at
		var place := String(beyond.section_name)
		if to.length() > 0.5 and (not ways.has(place) or to.length() < ways[place][0]):
			ways[place] = [to.length(), to.normalized()]
	if ways.is_empty():
		prop.set_meta("signs", [])
		return
	var order := ways.keys()  # clockwise from north (north is -z)
	order.sort_custom(func(a, b): return _bearing(ways[a][1]) < _bearing(ways[b][1]))

	var shape := _board_shape(arm)
	var inv := prop.global_transform.affine_inverse()
	var arm_t: Transform3D = inv * arm.global_transform  # the arm's mesh -> the prop's frame
	var post_box: AABB = (inv * post.global_transform) * post.mesh.get_aabb()
	var post_mid := post_box.get_center()
	var post_r := minf(post_box.size.x, post_box.size.z) * 0.5
	var long_m: Vector3 = shape["long"]
	var up_m: Vector3 = shape["up"]
	var mid_m: Vector3 = shape["mid"]
	var half_len := (arm_t.basis * (long_m * float(shape["len"]) * 0.5)).length()
	var arm_h := (arm_t.basis * (up_m * float(shape["height"]))).length()
	var tip0 := arm_t.basis * long_m
	tip0 = Vector3(tip0.x, 0, tip0.z).normalized()
	var top_y := (arm_t * mid_m).y
	var signs := []
	for i in order.size():
		var place: String = order[i]
		var d2: Vector2 = ways[place][1]
		var d := inv.basis * Vector3(d2.x, 0, d2.y)  # the way, in the prop's frame
		d = Vector3(d.x, 0, d.z).normalized()
		var basis := Basis(Vector3.UP, tip0.signed_angle_to(d, Vector3.UP)) * arm_t.basis
		var mid := post_mid + d * (post_r + half_len)
		mid.y = top_y - i * ARM_GAP * arm_h
		var copy := arm.duplicate() as MeshInstance3D
		copy.name = "SignArm%d" % i
		for child in copy.get_children():
			child.free()
		copy.transform = Transform3D(basis, mid - basis * mid_m)
		prop.add_child(copy)
		var title: String = world.title_of(place)
		_letter(copy, shape, title, -ARROW_CLEAR)
		signs.append([COMPASS[int(round(_bearing(d2) / 45.0)) % 8], title])
	arm.visible = false
	prop.set_meta("signs", signs)


## A street sign: its section's name on both faces of the board.
func _street_sign(prop: Node3D, section: Node3D) -> void:
	var board := _mesh_ending(prop, "")
	if board == null:
		return
	for old in board.get_children():
		if String(old.name).begins_with("SignWords"):
			old.free()
	_letter(board, _board_shape(board, true), world.title_of(String(section.section_name)), 0.0)


## Letters `text` on both faces of the board of `mesh`, centred `shift` of its length towards the tip.
func _letter(mesh: MeshInstance3D, shape: Dictionary, text: String, shift: float) -> void:
	var g := mesh.global_transform
	var up_m: Vector3 = shape["up"]
	var long_m: Vector3 = shape["long"]
	var thin_m: Vector3 = shape["thin"]
	var height := (g.basis * (up_m * float(shape["height"]))).length()
	var length := (g.basis * (long_m * float(shape["len"]))).length()
	var size := LETTER_H * height / FONT_PX
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX).x
	if width * size > LETTER_W * length:
		size = LETTER_W * length / width
	var mid: Vector3 = shape["mid"] + long_m * float(shape["len"]) * shift
	for side: float in [1.0, -1.0]:
		var label := Label3D.new()
		label.name = "SignWords"
		label.text = text
		label.font = _font
		label.font_size = FONT_PX
		label.outline_size = 0
		label.modulate = INK
		label.pixel_size = size
		label.shaded = true
		label.double_sided = false
		label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		label.visibility_range_end = SEEN_M
		mesh.add_child(label)
		var face: Vector3 = mid + thin_m * side * (shape["thick"] * 0.5 + 0.004 / maxf(g.basis.get_scale().x, 0.001))
		var z := (g.basis * (thin_m * side)).normalized()
		var x := Vector3.UP.cross(z).normalized()
		label.global_transform = Transform3D(Basis(x, x.cross(z) * -1.0, z).orthonormalized(), g * face)


## What a board's mesh is like, in the mesh's own frame: "up", "long" (towards the arrow, for an arm) and "thin"
## unit axes, "height", "len" and "thick" along them, and the board's middle "mid". With `on_pole` the board is
## the upper part of a mesh that is a board on a pole.
func _board_shape(mesh: MeshInstance3D, on_pole := false) -> Dictionary:
	var key := [mesh.mesh, on_pole]
	if _shapes.has(key):
		return _shapes[key]
	var to_prop := mesh.global_transform.basis
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var up := 0
	for i in 3:
		if absf((to_prop * axes[i]).normalized().y) > absf((to_prop * axes[up]).normalized().y):
			up = i
	var verts := PackedVector3Array()
	for s in mesh.mesh.get_surface_count():
		verts.append_array(mesh.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
	if on_pole:  # keep the board: the top part, then without the pole (the middle of the length)
		var box := mesh.mesh.get_aabb()
		var top := box.position[up] + box.size[up] * 0.55
		var kept := PackedVector3Array()
		for v in verts:
			if v[up] >= top:
				kept.append(v)
		verts = kept
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for v in verts:
		lo = lo.min(v)
		hi = hi.max(v)
	var others := [0, 1, 2]
	others.erase(up)
	var long: int = others[0] if hi[others[0]] - lo[others[0]] >= hi[others[1]] - lo[others[1]] else others[1]
	var thin: int = others[1] if long == others[0] else others[0]
	var span: float = hi[long] - lo[long]
	if on_pole:  # the board's height: the rows away from the pole, which runs up the middle
		var c := (lo[long] + hi[long]) * 0.5
		var blo := INF
		for v in verts:
			if absf(v[long] - c) > span * 0.3:
				blo = minf(blo, v[up])
		if blo < INF:
			lo[up] = blo
	# the arrow: the end whose outermost vertices span the least height
	var band := span * 0.06
	var ends := [[INF, -INF], [INF, -INF]]  # low end, high end: [lowest, highest] up
	for v in verts:
		var e := 0 if v[long] <= lo[long] + band else (1 if v[long] >= hi[long] - band else -1)
		if e >= 0:
			ends[e][0] = minf(ends[e][0], v[up])
			ends[e][1] = maxf(ends[e][1], v[up])
	var tip_high: bool = ends[1][1] - ends[1][0] <= ends[0][1] - ends[0][0]
	var shape := {"up": axes[up], "long": axes[long] * (1.0 if tip_high else -1.0), "thin": axes[thin],
			"height": hi[up] - lo[up], "len": span, "thick": hi[thin] - lo[thin], "mid": (lo + hi) * 0.5}
	_shapes[key] = shape
	return shape


## The first mesh under `prop` whose name ends in `ending` (any mesh, with "").
func _mesh_ending(prop: Node, ending: String) -> MeshInstance3D:
	for child in prop.get_children():
		if child is MeshInstance3D and child.mesh != null and String(child.name).ends_with(ending):
			return child
		var deeper := _mesh_ending(child, ending)
		if deeper != null:
			return deeper
	return null


## Degrees clockwise from north of a world xz direction (north is -z).
static func _bearing(d: Vector2) -> float:
	return fposmod(rad_to_deg(atan2(d.x, -d.y)), 360.0)
