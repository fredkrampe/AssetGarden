extends Node
## The year as you have lived it (world.gd adds this when walking; the journal's Year page, finds.gd, shows it):
## where the year is now and how long till the next season, and for each season what it brings and what you
## saw in it: the wildlife you first saw then (field_guide.gd), the happenings (events.gd) and the photos
## (photos.gd), and how many days of it you have walked.
##
## Every EVERY_S it looks at what the field guide, the events and the album hold, and anything new is put down
## to the season it is now. What they held before there was a year to keep (the first time this runs) is not
## put down to any season. All of it is kept in user://year.json.

const SAVE := "user://year.json"
const SEASONS := preload("res://world/seasons.gd")
const EVERY_S := 2.0
## What each season brings, for the page.
const BRINGS := {
	"spring": "Lambs at the sheepfold, the swallows back, birdsong at its fullest, frogs in the ponds, hedgehogs and bats awake, daffodils and bluebells.",
	"summer": "Long days, swallows over the water, butterflies and bees, fireflies on warm nights, haymaking, and the harvest supper at its end.",
	"autumn": "The leaves turning and falling, skeins of geese going over, bonfire night, the swallows gone and the hedgehogs going to sleep.",
	"winter": "Short days and snow, tracks in it, robins and redwings, the ponds frozen, carol singers, and a frost fair if the ice holds.",
}

var world: Node3D  # world.gd: set before adding to the tree

var _seasons := {}  # season name -> {"days": [year:day...], "seen": [kind ids], "events": [ids], "photos": [ids]}
var _known := {}  # "seen:<id>", "events:<id>", "photos:<id>" -> true: already put down (or there before)
var _started := false  # the first look has been made (what was there then is not put down to a season)
var _wait := 0.5


func _ready() -> void:
	_load()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY_S
	if world.season_now.is_empty():
		return
	var season := SEASONS.season(world.season_now["p"])
	var s: Dictionary = _season(season)
	var changed := false
	var today := "%d:%d" % [year(), world.day]
	if _started and not s["days"].has(today):
		s["days"].append(today)
		changed = true
	for group in [["seen", _node("_kinds"), "_seen"], ["events", _events(), "_seen"], ["photos", _node("_got"), "_got"]]:
		var node: Node = group[1]
		if node == null:
			continue
		for id in node.get(group[2]):
			var key := "%s:%s" % [group[0], id]
			if _known.has(key):
				continue
			_known[key] = true
			changed = true
			if _started:
				s[group[0]].append(String(id))
	if not _started:
		_started = true
		changed = true
	if changed:
		_save()


## Which year of walking it is (1 the first): the year turns at the start of each spring.
func year() -> int:
	var p: float = SEASONS.START + (float(world.day - 1) + world.hour / 24.0) / SEASONS.SEASON_DAYS + world.season_offset
	return floori(p / 4.0) + 1


## The page: [title, where the year is now (a line), [[season, is now, its head, what it brings, what you saw]]].
func journal() -> Array:
	var p: float = world.season_now.get("p", SEASONS.MIDSUMMER)
	var now := SEASONS.season(p)
	var left: float = (floorf(p) + 1.0 - p) * SEASONS.SEASON_DAYS
	var next: String = SEASONS.NAMES[(int(p) + 1) % 4]
	var line := "%s, the year's day %d. %s begins %s. Sunrise %s, sunset %s." % [
		SEASONS.label(p).capitalize(), world.day, next.capitalize(),
		"tomorrow" if left < 1.5 else "in %d days" % roundi(left),
		_clock(SEASONS.sunrise(p)), _clock(SEASONS.sunset(p))]
	var rows := []
	for name: String in SEASONS.NAMES:
		var s: Dictionary = _season(name)
		var days: int = s["days"].size()
		var head := name.capitalize()
		if name == now:
			head += "   now"
		if days > 0:
			head += "   %d day%s walked" % [days, "" if days == 1 else "s"]
		rows.append([name, name == now, head, BRINGS[name], _saw(s)])
	return ["The year   %s" % ("year %d" % year()), line, rows]


## What you saw in season `s`, as a line ("" if nothing yet).
func _saw(s: Dictionary) -> String:
	var parts := []
	var guide := _node("_kinds")
	if guide != null and not s["seen"].is_empty():
		parts.append("Seen: " + ", ".join(s["seen"].map(func(id): return guide._kinds.get(id, [id])[0])))
	var ev := _events()
	if ev != null and not s["events"].is_empty():
		var names := {}
		for e in ev.EVENTS:
			names[e["id"]] = e["name"]
		parts.append("Witnessed: " + ", ".join(s["events"].map(func(id): return names.get(id, id))))
	var photos := _node("_got")
	if photos != null and not s["photos"].is_empty():
		var shots := {}
		for shot in photos.SHOTS:
			shots[shot[0]] = shot[2]
		parts.append("Photographed: " + ", ".join(s["photos"].map(func(id): return shots.get(id, id))))
	return ".  ".join(parts) + ("." if not parts.is_empty() else "")


func _season(name: String) -> Dictionary:
	if not _seasons.has(name):
		_seasons[name] = {"days": [], "seen": [], "events": [], "photos": []}
	return _seasons[name]


static func _clock(h: float) -> String:
	var m := roundi(h * 60.0)
	return "%d:%02d" % [m / 60, m % 60]


func _node(prop: String) -> Node:
	for n in world.get_children():
		if prop in n:
			return n
	return null


func _events() -> Node:
	for n in world._life:
		if is_instance_valid(n) and n.has_method("journal_lines"):
			return n
	return null


func _load() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not data is Dictionary:
		return
	if data.get("seasons") is Dictionary:
		for name in data["seasons"]:
			var s = data["seasons"][name]
			if s is Dictionary:
				var into := _season(name)
				for k in into:
					if s.get(k) is Array:
						into[k] = s[k]
	if data.get("known") is Array:
		for k in data["known"]:
			_known[String(k)] = true
	_started = bool(data.get("started", false))


func _save() -> void:
	if world != null and world.trial:  # a test run (--fly-shots) leaves the player's saves alone
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"started": _started, "seasons": _seasons, "known": _known.keys()}, "\t"))
