extends CanvasLayer
## Finds (world.gd adds it when walking): things in the sections worth a closer look, in sets to collect:
## runestones, wayside shrines, wells, ancient stones, statues, sundials, hoards and garden gnomes. A set counts
## once per section that has any of its props (a ring of runestones is one find), so the sets grow with the world.
##
## Come within REACH_M of one and look at it (within LOOK_DEG of the middle of the view), and a prompt comes up:
## Q looks closer. A card then shows the set, how many of it you have found, the section, and a line about the
## find, and it counts as found. Each find has its own line, from its set's LINES (the sections having the set,
## in a shuffled order fixed by the set, take the lines in turn, so none repeats until the set has more finds
## than lines); the line read is kept with the find, so it stays the same if the world changes. K shows the list:
## each set, how many found, where, and a hint of where to look for the rest.
##
## The story threads (stories.gd) are looked closer at the same way: each a chain of clues across neighbouring
## sections, at props already there. Only the next clue of each thread can be found (a clue comes before a find
## on the same prop); its card says where to go next. Tab shows the journal: one thread at a time (Left and Right
## turn to the others), the clues read so far, and where to look next, or where to begin. After the stories come
## a page of errands (errands.gd), a page of happenings (events.gd), the year (year.gd: where it is now, what
## each season brought and what you saw in it) and, last, your progress and titles (progress.gd; Left from the
## first page).
##
## The small things to do (interactions.gd: benches, signposts, bells, pumps, wells, lanterns, sheep and cows)
## share the prompt and Q, after a clue or a find not looked at yet, and before looking at a find again.
##
## What has been found and read is kept in user://finds.json, so it carries on from one walk to the next.

const STORIES := preload("res://world/stories.gd")
const INTERACTIONS := preload("res://world/interactions.gd")
const SAVE := "user://finds.json"
const SCAN_S := 0.1
const REACH_M := 4.5
const LOOK_DEG := 30.0
const CARD_S := 9.0
const CLUE_CARD_S := 18.0  # a clue's card has more to read
const NEAR_SECTION_M := 60.0  # a clue's section is searched when its middle is this near
const FADE_S := 0.18
const WIDTH := 430.0
const BG := Color(0.05, 0.07, 0.06, 0.80)
const EDGE := Color(1.0, 1.0, 1.0, 0.10)
const TITLE := Color(0.97, 0.94, 0.86)
const SUBTLE := Color(0.72, 0.74, 0.70)
const GOLD := Color(0.86, 0.74, 0.48)
const DIM := Color(0.6, 0.62, 0.58)
const HEAD := Color(0.55, 0.70, 0.58)

## The sets: id, name, the asset ids that make one (with how to name one in the prompt), and the hint.
const SETS := [
	["runestones", "Runestones", {"runestone": "the runestone"},
		"Standing alone or in rings, in the wild and mystic places."],
	["shrines", "Wayside shrines", {"wayside_shrine": "the shrine"},
		"By the roads and crossings, where travellers stop."],
	["wells", "Wells", {"well_stone": "the well", "well_stone_gabled": "the well", "well_moon": "the moon well"},
		"In villages and farmyards, and in quiet places in the woods."],
	["stones", "Ancient stones", {"dolmen": "the dolmen", "obelisk": "the obelisk", "god_monument": "the monument",
			"pedestal_orb": "the orb on its pedestal"},
		"Dolmens, obelisks and stranger things, on hills and in hollows."],
	["statues", "Statues", {"statue_robed_plinth": "the statue", "statue_robed": "the statue",
			"statue_lion": "the stone lion", "statue_stag": "the stone stag"},
		"In gardens, at gates and in the squares."],
	["sundials", "Sundials", {"sundial": "the sundial"},
		"In gardens and churchyards, wherever the sun falls."],
	["hoards", "Hoards", {"chest_treasure": "the chest"},
		"Hidden by outlaws and thieves, well away from the paths."],
	["gnomes", "Garden gnomes", {"gnome": "the gnome"},
		"Small and easily missed. Look in gardens."],
]

const LINES := {
	"runestones": [
		"The runes are worn almost smooth. You can still make out a ship, and a name nobody says any more.",
		"Someone has left a ring of pebbles at its foot, each painted with a single rune.",
		"Lichen fills the carving, so the runes stand out gold on the grey: they tell of a bridge built for a dead son.",
		"You lay a hand on it and the stone is warm, though the sun has not reached it all day.",
		"The carving shows a serpent biting its own tail, and inside the ring, very small, a hare.",
		"Half the runes are old; the rest were cut later by a less careful hand, and spell out a joke.",
		"A line of runes spirals up the stone and stops, unfinished, halfway round.",
		"Scratched under the old runes, in letters you can read: \"I was here, and so were the bees.\"",
		"The stone leans as if listening. Its runes count the winters of a hard reign: forty-one.",
		"Moss grows all over it except on the runes, as if it does not dare.",
		"On the north face a wolf, on the south a stag; between them, the runes for peace.",
		"Rainwater stands in the deepest rune. It tastes of iron.",
	],
	"shrines": [
		"A posy of dried meadowsweet, and a coin worn too thin to read.",
		"The little saint inside has lost her nose to the weather, but kept her smile.",
		"A candle stub, still soft. Someone was here this morning.",
		"Carved on the lintel: \"Rest, traveller; the hill is longer than it looks.\"",
		"A wren has built her nest behind the offering bowl.",
		"Ribbons tied to the post, all faded to the same pale grey, one for every wish.",
		"A clay cup of milk, and beside it a child's drawing of a cat, weighted with a stone.",
		"The thatch is new; the stone under it is older than the village.",
		"A ring of acorns laid round the step, carefully, one by one.",
		"Scratched inside: \"For safe roads home.\" Under it, many tally marks.",
	],
	"wells": [
		"You drop a pebble and count. It is a long time before the splash.",
		"The water is so clear you can see coins on the bottom, and something that might be a ring.",
		"A tin cup hangs on a chain, polished bright by many hands.",
		"You lean over and your voice comes back a moment late, and not quite in your words.",
		"Ferns grow down the inside of the shaft, into the dark.",
		"Carved on the rim: \"Draw gently.\" The rope is new.",
		"The water tastes sweet and very cold, even on the warmest day.",
		"Someone has tied a sprig of rowan to the winch.",
		"They say the moon can be seen in it at night, even when the sky is clouded over.",
		"A frog sits on the edge of the bucket and does not move for you.",
	],
	"stones": [
		"The stone is covered in cup marks, small round hollows, each holding a little rain.",
		"You lay a hand flat on it and feel it hum, very faintly, like a far-off bell.",
		"Its shadow points at the gap in the hills where the sun rises at midsummer.",
		"Old marks of chisels, and older ones nothing like chisels.",
		"The sheep will not graze near it. The grass there grows long and silver.",
		"A spiral is carved low down, worn deep, as though many fingers have traced it.",
		"Wild flowers have been left on it, in every season, by someone nobody ever sees.",
		"It is a different rock from anything else for miles around.",
		"You press an ear to it: nothing. You step away, and could swear something sighed.",
		"No two people agree how old it is. It does not seem to mind.",
	],
	"statues": [
		"One hand is raised as if to wave, and someone has put a daisy in it.",
		"Weathered to a soft blur, the face looks kindly in one light and stern in another.",
		"On the plinth, a name and a date, and below them, smaller: \"She planted the oaks.\"",
		"A blackbird has made a home in the folds of the stone.",
		"A paw rests on a ball, worn shiny where children touch it for luck.",
		"Ivy has climbed it to the shoulders and stopped, as if politely.",
		"Down by the base, a tiny snail, carved with great care.",
		"One eye is chipped, which gives it a wink.",
		"It is stained green down one side, where it has faced the rain for two hundred years.",
		"Someone has tucked a folded note under it. It says only \"Sorry\".",
	],
	"sundials": [
		"The motto round the edge: \"I count only the sunny hours.\"",
		"The gnomon is bent a little, so this place is always ten minutes behind.",
		"Round the face: the hours, the months, and a tiny sun with a face of its own.",
		"\"Time and tide...\" The rest of the motto has worn away.",
		"A snail is crossing the face, from three o'clock towards four.",
		"The numbers are old ones, and run the wrong way round.",
		"Moss grows along the hour lines, as if the dial had grown them itself.",
		"Engraved on the plate: \"Light and shadow by turns.\"",
	],
	"hoards": [
		"The lid creaks up on silver coins, a broken brooch and one perfect blue bead.",
		"Inside, under old sacking: candlesticks, still with the church's mark on them.",
		"A purse of copper, a knife with an antler handle, and a love letter never sent.",
		"Gold, a little of it, and a great deal of brass that someone was fooled by.",
		"A crown of plaited straw, and a single gold ring.",
		"A tally of shares is scratched inside the lid. One name has been struck out, hard.",
		"Empty, but for a note: \"Too late. Better luck next time.\"",
	],
	"gnomes": [
		"He has a fishing rod and a look of great patience.",
		"Someone has repainted his hat, badly, in a brighter red.",
		"He holds a tiny lantern. It is not lit. Probably.",
		"Moss has given him a fine green beard over his white one.",
		"He seems to have moved since you last looked.",
		"A ladybird sits on the tip of his nose, and he is too polite to mind.",
		"He is pointing. You follow his finger and see only a blackbird.",
		"Under his boot, scratched into the base: \"Back soon.\"",
	],
}

var world: Node3D  # world.gd: set before adding to the tree
var walker: CharacterBody3D  # walker.gd

var _set_of := {}  # asset id -> set id
var _noun := {}  # asset id -> how the prompt names one
var _sets := {}  # set id -> [name, hint]
var _found := {}  # set id -> {section name -> {"text", "day", "time"}}
var _props := {}  # section name -> [the section node's instance id, [[set id, asset id, prop node]...]]
var _have := {}  # set id -> sorted section names that have it (in the world loaded)
var _near := []  # the find the prompt is for now: [section name, set id, asset id], or empty
var _clue := []  # the clue the prompt is for now (before a find): [thread index, clue index], or empty
var _act := []  # what Q would do (interactions.gd nearest): [kind, prop node], or empty
var _actions: Node  # interactions.gd
var _prog: Node  # progress.gd (world.gd adds it)
var _story := {}  # thread id -> how many of its clues have been read
var _wait := 0.0
var _prompt: Label
var _card: PanelContainer
var _card_head: Label
var _card_title: Label
var _card_text: Label
var _card_tween: Tween
var _card_next: Label
var _card_left := 0.0
var _card_for := ""  # what the card shows (_key)
var _panel: PanelContainer
var _count: Label
var _rows := {}  # set id -> [name Label, count Label, text Label]
var _shown := false
var _tween: Tween
var _journal: PanelContainer
var _j_title: Label
var _j_count: Label
var _j_body: VBoxContainer
var _j_at := 0  # the thread shown
var _j_shown := false
var _j_tween: Tween


func _ready() -> void:
	layer = 11
	for s in SETS:
		_sets[s[0]] = [s[1], s[3]]
		_found[s[0]] = {}
		for id in s[2]:
			_set_of[id] = s[0]
			_noun[id] = s[2][id]
	for t in STORIES.THREADS:
		_story[t["id"]] = 0
	_load()
	_build()
	_actions = INTERACTIONS.new()
	_actions.world = world
	_actions.walker = walker
	add_child(_actions)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or world.picking:
		return
	if event.physical_keycode == KEY_Q and not _clue.is_empty():
		_read_clue()
	elif event.physical_keycode == KEY_Q and _new_find():
		_look_closer()
	elif event.physical_keycode == KEY_Q and not _act.is_empty():
		_do()
	elif event.physical_keycode == KEY_Q and not _near.is_empty():
		_look_closer()
	elif event.physical_keycode == KEY_K:
		toggle()
	elif event.physical_keycode == KEY_TAB:
		toggle_journal()


func _input(event: InputEvent) -> void:
	if not _j_shown or not (event is InputEventKey) or not event.pressed:
		return
	if event.physical_keycode in [KEY_LEFT, KEY_RIGHT]:
		get_viewport().set_input_as_handled()
		var n := STORIES.THREADS.size() + 5  # the stories, the errands, the catch, the happenings, the year, progress
		_j_at = (_j_at + (1 if event.physical_keycode == KEY_RIGHT else -1) + n) % n
		_refresh_journal()


## Show the journal of the story threads, or hide it if it is showing.
func toggle_journal() -> void:
	_j_shown = not _j_shown
	if _j_tween != null:
		_j_tween.kill()
	_j_tween = create_tween()
	if _j_shown:
		_refresh_journal()
		_journal.visible = true
		_j_tween.tween_property(_journal, "modulate:a", 1.0, FADE_S)
	else:
		_j_tween.tween_property(_journal, "modulate:a", 0.0, FADE_S)
		_j_tween.tween_callback(func() -> void: _journal.visible = false)


## Show the list of finds, or hide it if it is showing.
func toggle() -> void:
	_shown = not _shown
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if _shown:
		_refresh()
		_panel.visible = true
		_panel.reset_size()
		var view := get_viewport().get_visible_rect().size
		_panel.position = Vector2(maxf(20.0, view.x - _panel.size.x - 20.0), 20.0)
		_tween.tween_property(_panel, "modulate:a", 1.0, FADE_S)
	else:
		_tween.tween_property(_panel, "modulate:a", 0.0, FADE_S)
		_tween.tween_callback(func() -> void: _panel.visible = false)


func _process(delta: float) -> void:
	if _card_left > 0.0:
		_card_left -= delta
		if _card_left <= 0.0:
			_hide_card()
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = SCAN_S
	_refresh_props()
	var camera := get_viewport().get_camera_3d()
	var off: bool = camera == null or world.picking or _epilogue() or (walker != null and walker.flying)
	_clue = [] if off else _nearest_clue(camera)
	_near = [] if off else _nearest(camera)
	_act = [] if off or walker == null else _actions.nearest(camera)
	var key := _key()
	var showing_it := _card.visible and _card_left > 0.0 and _card_for == key
	_prompt.visible = key != "" and not showing_it
	if _prompt.visible:
		if not _clue.is_empty():
			_prompt.text = "Q  Look closer at %s" % STORIES.THREADS[_clue[0]]["clues"][_clue[1]]["look"]
		elif not _new_find() and not _act.is_empty():
			_prompt.text = _actions.prompt(_act)
		else:
			var found: bool = _found[_near[1]].has(_near[0])
			_prompt.text = ("Q  Look at %s again" if found else "Q  Look closer at %s") % _noun[_near[2]]
		var view := get_viewport().get_visible_rect().size
		_prompt.reset_size()
		var y := view.y * 0.6
		if _card.visible:  # something else in reach while a card is up: the prompt goes above it
			y = _card.position.y - _prompt.size.y - 8.0
		_prompt.position = Vector2((view.x - _prompt.size.x) / 2.0, y)
	if _card.visible and _card_left > 0.0 and _card_for != "" and key == "":
		_card_left = minf(_card_left, 4.0)  # walked away: it goes soon


## What the prompt is for now, as a key ("" for nothing): the clue if there is one, else a find not looked at
## yet, else something to do, else a find to look at again.
func _key() -> String:
	if not _clue.is_empty():
		return "clue:%d:%d" % _clue
	if not _new_find() and not _act.is_empty():
		if _act[0] == "fishing":  # each step of it its own, so the strike's prompt shows over the cast's card
			return "act:fishing:" + _actions.fishing.state
		return "act:%s:%d" % [_act[0], _act[1].get_instance_id() if _act[1] != null else 0]
	if not _near.is_empty():
		return "find:%s:%s" % [_near[0], _near[1]]
	return ""


## The next clue of a thread being looked at now: its prop within reach, near the middle of the view.
func _nearest_clue(camera: Camera3D) -> Array:
	var eye := camera.global_position
	var fwd := -camera.global_basis.z
	var best := []
	var best_dot := cos(deg_to_rad(LOOK_DEG))
	for ti in STORIES.THREADS.size():
		var t: Dictionary = STORIES.THREADS[ti]
		var step: int = _story[t["id"]]
		if step >= t["clues"].size():
			continue
		var clue: Dictionary = t["clues"][step]
		var sec: Node3D = world._by_name.get(clue["section"])
		if sec == null or Vector2(sec.position.x - eye.x, sec.position.z - eye.z).length() > NEAR_SECTION_M:
			continue
		var holder: Node = sec.get_node_or_null("Props")
		if holder == null:
			continue
		var reach: float = clue.get("reach", REACH_M)
		for prop in holder.get_children():
			if not (prop is Node3D) or prop.scene_file_path.get_file().get_basename() != clue["prop"]:
				continue
			var base: Vector3 = prop.global_position
			if Vector2(base.x - eye.x, base.z - eye.z).length() > reach:
				continue
			var dot := fwd.dot((base + Vector3.UP * 0.6 * prop.global_basis.get_scale().y - eye).normalized())
			if dot > best_dot:
				best_dot = dot
				best = [ti, step]
	return best


func _read_clue() -> void:
	var t: Dictionary = STORIES.THREADS[_clue[0]]
	var clue: Dictionary = t["clues"][_clue[1]]
	var key := _key()
	_story[t["id"]] = _clue[1] + 1
	_save()
	print("finds: %s, clue %d of %d" % [t["title"], _clue[1] + 1, t["clues"].size()])
	var last: bool = _clue[1] + 1 >= t["clues"].size()
	_card_head.text = ("%s  · %d of %d" % [t["title"], _clue[1] + 1, t["clues"].size()]).to_upper()
	_card_title.text = clue["title"]
	_card_text.text = clue["text"]
	_card_next.text = "The story is complete." if last else clue["next"]
	_card_next.visible = true
	_card_for = key
	_show_card(CLUE_CARD_S)
	_j_at = _clue[0]
	_clue = []
	if _j_shown:
		_refresh_journal()


## The find looked at now: within REACH_M, nearest the middle of the view within LOOK_DEG.
func _nearest(camera: Camera3D) -> Array:
	var eye := camera.global_position
	var fwd := -camera.global_basis.z
	var cos_look := cos(deg_to_rad(LOOK_DEG))
	var best := []
	var best_dot := cos_look
	for name in _props_near(eye):
		for p in _props[name][1]:
			var node: Node3D = p[2]
			if not is_instance_valid(node):
				continue
			var base := node.global_position
			if Vector2(base.x - eye.x, base.z - eye.z).length() > REACH_M:
				continue
			var to := base + Vector3.UP * 0.6 * node.global_basis.get_scale().y - eye
			var dot := fwd.dot(to.normalized())
			if dot > best_dot:
				best_dot = dot
				best = [name, p[0], p[1]]
	return best


## The sections round `at` (its own and the eight about it), whose props could be within reach.
func _props_near(at: Vector3) -> Array:
	var out := []
	var g := Vector2i(roundi(at.x / 48.0), -roundi(at.z / 48.0))
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var sec: Node3D = world._sections.get(g + Vector2i(dx, dy))
			if sec != null and _props.has(sec.section_name):
				out.append(sec.section_name)
	return out


## Finds the find props of every section (again for a section swapped in after an edit) and which sections
## have each set.
func _refresh_props() -> void:
	var changed := false
	for sec in world._sections.values():
		var name: String = sec.section_name
		if _props.has(name) and _props[name][0] == sec.get_instance_id():
			continue
		var list := []
		var holder: Node = sec.get_node_or_null("Props")
		if holder != null:
			for prop in holder.get_children():
				if prop is Node3D and prop.scene_file_path != "":
					var id: String = prop.scene_file_path.get_file().get_basename()
					if _set_of.has(id):
						list.append([_set_of[id], id, prop])
		_props[name] = [sec.get_instance_id(), list]
		changed = true
	if not changed:
		return
	_have = {}
	for s in _sets:
		_have[s] = []
	for name in _props:
		for p in _props[name][1]:
			if not _have[p[0]].has(name):
				_have[p[0]].append(name)
	for s in _have:
		_have[s].sort()
	if _shown:
		_refresh()


## This find's line: the set's sections take its lines in turn, in an order shuffled by the set's name.
func _line_for(set_id: String, section: String) -> String:
	var names: Array = _have[set_id].duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(set_id)
	for i in range(names.size() - 1, 0, -1):  # Fisher-Yates, the same every time
		var j := rng.randi_range(0, i)
		var t = names[i]
		names[i] = names[j]
		names[j] = t
	var lines: Array = LINES[set_id]
	return lines[maxi(names.find(section), 0) % lines.size()]


## The find in reach has not been looked at yet.
func _new_find() -> bool:
	return not _near.is_empty() and not _found[_near[1]].has(_near[0])


## Does what the prompt says (interactions.gd), and shows its card if it has one.
func _do() -> void:
	var key := _key()
	var card: Dictionary = _actions.act(_act)
	if not card.is_empty():
		show_card(card, key)


## Shows a card {"head", "title", "text", "seconds"?, "low"?} for what the prompt key `key` is for ("": nothing in
## reach, as fishing.gd's when a fish gets away).
func show_card(card: Dictionary, key := "") -> void:
	_card_head.text = card["head"]
	_card_title.text = card["title"]
	_card_text.text = card["text"]
	_card_next.visible = false
	_card_for = key
	_show_card(card.get("seconds", CARD_S), card.get("low", false))


func _look_closer() -> void:
	var section: String = _near[0]
	var set_id: String = _near[1]
	var first: bool = not _found[set_id].has(section)
	if first:
		_found[set_id][section] = {"text": _line_for(set_id, section), "day": world.day, "time": world.clock()}
		_save()
		print("finds: %s at %s (%d of %d)" % [_sets[set_id][0], section, _found[set_id].size(), _have[set_id].size()])
	_card_head.text = ("%s  · %d of %d%s" % [_sets[set_id][0], _found_here(set_id), _have[set_id].size(),
			"  · new" if first else ""]).to_upper()
	_card_title.text = section.capitalize()
	_card_text.text = _found[set_id][section]["text"]
	_card_next.visible = false
	_card_for = _key()
	_show_card(CARD_S)
	if _shown:
		_refresh()


## How many of a set are found among the sections in the world now.
func _found_here(set_id: String) -> int:
	var n := 0
	for name in _found[set_id]:
		if _have[set_id].has(name):
			n += 1
	return n


# -- the card, the prompt and the list ---------------------------------------------------------------------------

## Shows the card for `seconds`; `low` puts it at the bottom of the view (below a villager talking to you).
func _show_card(seconds: float, low := false) -> void:
	_card.visible = true
	_card.reset_size()
	var view := get_viewport().get_visible_rect().size
	var y := view.y - _card.size.y - 28.0 if low else view.y * 0.6 - 20.0
	_card.position = Vector2((view.x - _card.size.x) / 2.0, y)
	_card_left = seconds
	if _card_tween != null:
		_card_tween.kill()
	_card_tween = create_tween()
	_card_tween.tween_property(_card, "modulate:a", 1.0, 0.3)


func _hide_card() -> void:
	if _card_tween != null:
		_card_tween.kill()
	_card_tween = create_tween()
	_card_tween.tween_property(_card, "modulate:a", 0.0, 0.6)
	_card_tween.tween_callback(func() -> void: _card.visible = false)
	_card_for = ""


func _refresh() -> void:
	var found := 0
	var total := 0
	for s in _sets:
		var n := _found_here(s)
		found += n
		total += _have.get(s, []).size()
		var row: Array = _rows[s]
		row[0].add_theme_color_override("font_color", GOLD if n > 0 else DIM)
		row[1].text = "%d of %d" % [n, _have.get(s, []).size()]
		if n == 0:
			row[2].text = _sets[s][1]
		else:
			var where := []
			for name in _have[s]:
				if _found[s].has(name):
					where.append(String(name).capitalize())
			row[2].text = "Found at " + ", ".join(where) + "."
	_count.text = "%d of %d found" % [found, total]


func _build() -> void:
	_prompt = _label(15, TITLE)
	var pill := _style()
	pill.set_corner_radius_all(14)
	pill.content_margin_left = 14
	pill.content_margin_right = 14
	pill.content_margin_top = 5
	pill.content_margin_bottom = 6
	pill.shadow_size = 4
	_prompt.add_theme_stylebox_override("normal", pill)
	_prompt.visible = false
	add_child(_prompt)

	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", _style())
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	var cb := VBoxContainer.new()
	cb.add_theme_constant_override("separation", 4)
	_card.add_child(cb)
	_card_head = _label(12, HEAD)
	cb.add_child(_card_head)
	_card_title = _label(22, TITLE)
	cb.add_child(_card_title)
	_card_text = _label(15, Color(0.90, 0.90, 0.86))
	_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_text.custom_minimum_size.x = WIDTH
	cb.add_child(_card_text)
	_card_next = _label(13, GOLD)
	_card_next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_next.custom_minimum_size.x = WIDTH
	cb.add_child(_card_next)
	_card.modulate.a = 0.0
	_card.visible = false

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _style())
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_panel.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	var title := _label(24, TITLE)
	title.text = "Finds"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_count = _label(14, SUBTLE)
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_count)
	box.add_child(_gap(4))
	for s in SETS:
		var line := HBoxContainer.new()
		box.add_child(line)
		var name := _label(16, DIM)
		name.text = s[1]
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(name)
		var n := _label(13, SUBTLE)
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(n)
		var text := _label(12, Color(SUBTLE, 0.85))
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = WIDTH
		box.add_child(text)
		box.add_child(_gap(2))
		_rows[s[0]] = [name, n, text]
	var foot := _label(12, Color(SUBTLE, 0.7))
	foot.text = "Q looks closer at a find in front of you  · K to hide"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(foot)
	_panel.modulate.a = 0.0
	_panel.visible = false

	_journal = PanelContainer.new()
	_journal.add_theme_stylebox_override("panel", _style())
	_journal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_journal.position = Vector2(20, 20)
	add_child(_journal)
	var jb := VBoxContainer.new()
	jb.add_theme_constant_override("separation", 6)
	_journal.add_child(jb)
	var jtop := HBoxContainer.new()
	jb.add_child(jtop)
	var jt := _label(24, TITLE)
	jt.text = "Journal"
	jt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jtop.add_child(jt)
	_j_count = _label(14, SUBTLE)
	_j_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	jtop.add_child(_j_count)
	_j_title = _label(18, GOLD)
	jb.add_child(_j_title)
	_j_body = VBoxContainer.new()
	_j_body.add_theme_constant_override("separation", 8)
	jb.add_child(_j_body)
	var jfoot := _label(12, Color(SUBTLE, 0.7))
	jfoot.text = "Left and Right for the other stories, the errands, the happenings and your progress  · Tab to hide"
	jfoot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	jb.add_child(jfoot)
	_journal.modulate.a = 0.0
	_journal.visible = false


func _refresh_journal() -> void:
	var done := 0
	for t in STORIES.THREADS:
		if _story[t["id"]] >= t["clues"].size():
			done += 1
	_j_count.text = "%d of %d stories complete" % [done, STORIES.THREADS.size()]
	for c in _j_body.get_children():
		_j_body.remove_child(c)
		c.queue_free()
	if _j_at == STORIES.THREADS.size():
		_rows_page(_actions.errands.journal())
		return
	if _j_at == STORIES.THREADS.size() + 1:
		_rows_page(_actions.fishing.journal())
		return
	if _j_at == STORIES.THREADS.size() + 2:
		_happenings()
		return
	if _j_at == STORIES.THREADS.size() + 3:
		_year_page()
		return
	if _j_at > STORIES.THREADS.size() + 3:
		_progress_page()
		return
	var t: Dictionary = STORIES.THREADS[_j_at]
	var read: int = _story[t["id"]]
	_j_title.text = "%s   %d of %d" % [t["title"], read, t["clues"].size()]
	for i in read:
		var clue: Dictionary = t["clues"][i]
		var head := _label(13, HEAD)
		head.text = "%d. %s, %s" % [i + 1, clue["title"], String(clue["section"]).capitalize()]
		_j_body.add_child(head)
		var text := _label(14, Color(0.90, 0.90, 0.86))
		text.text = clue["text"]
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = WIDTH + 90.0
		_j_body.add_child(text)
	var next := _label(14, GOLD)
	next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next.custom_minimum_size.x = WIDTH + 90.0
	if read == 0:
		next.text = "To begin: " + t["begin"]
	elif read >= t["clues"].size():
		next.text = "The story is complete."
	else:
		next.text = "Next: " + t["clues"][read - 1]["next"]
	_j_body.add_child(next)
	_journal.reset_size()


## A journal page of rows, [title, [[head, text, gold?, dim?]...]]: the errands (errands.gd journal: the errand on
## now, and those done with their gifts) and the catch (fishing.gd journal).
func _rows_page(page: Array) -> void:
	_j_title.text = page[0]
	for r in page[1]:
		var head := _label(15, GOLD if r[2] else (DIM if r.size() > 3 and r[3] else Color(0.90, 0.90, 0.86)))
		head.text = r[0]
		_j_body.add_child(head)
		var text := _label(13, Color(SUBTLE, 0.9))
		text.text = r[1]
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = WIDTH + 90.0
		_j_body.add_child(text)
	_journal.reset_size()


## The journal's last page: the timed events (events.gd journal_lines), which seen and when to look.
func _happenings() -> void:
	var lines := []
	for n in world._life:
		if is_instance_valid(n) and n.has_method("journal_lines"):
			lines = n.journal_lines()
	var seen := lines.filter(func(l): return l[1]).size()
	_j_title.text = "Happenings   %d of %d seen" % [seen, lines.size()]
	var grid := GridContainer.new()  # two columns, so the page stays on the screen as the happenings grow
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 8)
	_j_body.add_child(grid)
	for l in lines:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 1)
		cell.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		grid.add_child(cell)
		var head := _label(15, GOLD if l[1] else DIM)
		head.text = l[0]
		cell.add_child(head)
		var text := _label(13, Color(SUBTLE, 0.9))
		text.text = l[2] + ("  " + l[3] if l[1] else "")
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = WIDTH
		cell.add_child(text)
	_journal.reset_size()


## The journal's year page (year.gd journal): where the year is, then each season, what it brings and what you
## saw in it.
func _year_page() -> void:
	var year: Node = null
	for n in world.get_children():
		if n.has_method("journal") and "_seasons" in n:
			year = n
	if year == null:
		_j_title.text = "The year"
		_journal.reset_size()
		return
	var page: Array = year.journal()
	_j_title.text = page[0]
	var now := _label(14, GOLD)
	now.text = page[1]
	now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	now.custom_minimum_size.x = WIDTH + 90.0
	_j_body.add_child(now)
	for r in page[2]:
		_j_body.add_child(_gap(4.0))
		var head := _label(15, GOLD if r[1] else Color(0.90, 0.90, 0.86))
		head.text = r[2]
		_j_body.add_child(head)
		var brings := _label(13, Color(SUBTLE, 0.9))
		brings.text = r[3]
		brings.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		brings.custom_minimum_size.x = WIDTH + 90.0
		_j_body.add_child(brings)
		if r[4] != "":
			var saw := _label(13, Color(0.86, 0.84, 0.78))
			saw.text = r[4]
			saw.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			saw.custom_minimum_size.x = WIDTH + 90.0
			_j_body.add_child(saw)
	_journal.reset_size()


## The journal's progress page (progress.gd journal): the counts, then the titles, earned and not.
func _progress_page() -> void:
	var prog := _progress()
	if prog == null:
		_j_title.text = "Progress"
		_journal.reset_size()
		return
	var page: Array = prog.journal()
	_j_title.text = page[0]
	for r in page[1]:
		var line := HBoxContainer.new()
		var name := _label(15, GOLD if r[2] else Color(0.90, 0.90, 0.86))
		name.text = r[0]
		name.custom_minimum_size.x = 130.0
		line.add_child(name)
		var text := _label(13, Color(SUBTLE, 0.9))
		text.text = r[1]
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = WIDTH - 40.0
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(text)
		_j_body.add_child(line)
	var got: int = page[2].filter(func(t): return t[2]).size()
	var head := _label(13, HEAD)
	head.text = "TITLES   %d of %d" % [got, page[2].size()]
	_j_body.add_child(_gap(2))
	_j_body.add_child(head)
	for t in page[2]:
		var line := HBoxContainer.new()
		var name := _label(14, GOLD if t[2] else DIM)
		name.text = t[0]
		name.custom_minimum_size.x = 170.0
		line.add_child(name)
		var text := _label(12, Color(SUBTLE, 0.9 if t[2] else 0.65))
		text.text = t[1] + ("  " + t[3] if t[3] != "" else "")
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(text)
		_j_body.add_child(line)
	_journal.reset_size()


func _progress() -> Node:
	if _prog == null or not is_instance_valid(_prog):
		_prog = null
		for n in world.get_children():
			if "earned" in n and n.has_method("journal"):
				_prog = n
	return _prog


## The epilogue is showing (gathering.gd): no prompts meanwhile.
func _epilogue() -> bool:
	var prog := _progress()
	return prog != null and prog.gathering != null and prog.gathering.playing


func _style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = BG
	style.border_color = EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(18)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 8
	return style


func _label(size: int, colour: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


# -- keeping it ------------------------------------------------------------------------------------------------

func _load() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not (data is Dictionary and data.get("found") is Dictionary):
		return
	for s in data["found"]:
		if _found.has(s) and data["found"][s] is Dictionary:
			for name in data["found"][s]:
				if data["found"][s][name] is Dictionary:
					_found[s][name] = data["found"][s][name]
	if data.get("story") is Dictionary:
		for id in data["story"]:
			if _story.has(id):
				_story[id] = int(data["story"][id])


func _save() -> void:
	if world != null and world.trial:  # a test run (--fly-shots) leaves the player's saves alone
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"found": _found, "story": _story}, "\t"))
