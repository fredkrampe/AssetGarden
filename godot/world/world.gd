extends Node3D
## The walkable world: places the sections listed in res://world/world.json (written by `ag world` from
## world.yaml) on a grid of 48 m tiles, checks that neighbouring connectors line up, and starts the
## first-person walker on a section's walk path.
##
## Args (after `--`):  --section=NAME  only that section (and the walker starts on it)
##                     --shots=DIR     render screenshots along the walk path and quit (the sections within
##                                     SHOTS_TILES of --section only, at most SHOTS_FPS frames a second)
##                     --scene=NAME    show only res://world/sections/NAME.tscn, even if not in world.json
##                     --bench=FILE    fly a camera along the walk path, write render numbers to FILE, quit
##                                     (with --scene that section alone, otherwise the whole world, starting
##                                     on --section's path)
##                     --hour=H        the time of day to start at (0-24, default START_H); screenshots and
##                                     benches keep the clock stopped there
##                     --weather=NAME  fix the weather (weather.gd ORDER: fair, overcast, rain, fog); without it
##                                     it starts fair and drifts
##                     --season=NAME   the time of year (seasons.gd: spring, summer, autumn, winter, or the year's
##                                     position 0-4); without it a walk goes on from the last walk's day
##                                     (user://calendar.json) and screenshots are taken at midsummer
##                     --day=N         start on day N of the walk (default 1): an event that comes every few nights
##                                     shows on the days it is due (events.gd)
##                     --look=X,Z      with --shots: two more pictures looking at (X, Z) in the section's frame,
##                                     one from eye height by the nearest walk path, one from higher up
##                     --from=NAME     the whole world, the walker starting on that section's walk path
##                     --to=NAME,...   the walker walks to that section by the shortest way along the walk paths
##                                     (plan_route), then to the next one listed, and then strolls on as it likes;
##                                     taken over with WASD and given back with P or H, it finds the way again from
##                                     wherever it is
##                     --stop          ...and stops at each one it reaches (near the middle of the section; P goes on)
##                     --scenic        ...preferring sections it has not been in yet (SCENIC_SEEN)
##                     --edit-with=PY  the Python that runs `ag edit` when E is pressed (editor_link.gd; `ag world`
##                                     and `ag walk` pass their own)
## Keys: walker keys (see walker.gd), F picks a section to walk, fly or jump to (destination_picker.gd, flight.gd), N on to the next part of the day (sunrise, morning, afternoon, sunset,
## night), T stops or starts the clock, L the walker's glow (glow.gd), G the wind (a breeze, blustery, still, then back to the weather's), R the weather (fair,
## overcast, rain, fog: it changes over weather.gd BLEND_S), Y on to the next season (seasons.gd), I shows or hides the info panel (info_panel.gd: where
## you are, the time, the weather and more), J the field guide (field_guide.gd: the wildlife you have seen), M the
## map of the sections explored (map.gd), Q looks closer at a find or a clue, or uses a bench, signpost, bell,
## pump, lantern or animal (interactions.gd), K lists the finds and Tab shows the journal of the stories (finds.gd,
## stories.gd), E edits the section you are in (editor_link.gd).
##
## Walking, a section whose .tscn changes (saved in `ag edit`, or rebuilt by `ag world --check`) is swapped in
## where it is, and the walker stays where it stands (_watch_sections, reload_sections).
##
## The time of day (daylight.gd) runs on its own, an hour a minute (twice as fast through the night), and
## so does the weather (weather.gd NEXT), unless --weather fixes it; R turns it on to the next all the same.
## The seasons (seasons.gd) turn with the days: the leaves, the grass and the ground change through the
## "season_*", "snow_cover" and "frost" shader globals (_set_season), the days shorten towards winter, rain
## falls as snow in the cold, and leaves come down in autumn (_leaves).

const WALKER := preload("res://world/walker.gd")
const AMBIENCE := preload("res://world/ambience.gd")
const DAYLIGHT := preload("res://world/daylight.gd")
const WEATHER := preload("res://world/weather.gd")
const SEASONS := preload("res://world/seasons.gd")
const SEASON_LIFE := preload("res://world/season_life.gd")  # snow on the props, the leaf litter map, your breath
const TRACKS := preload("res://world/tracks.gd")  # prints in the snow
const NIGHT_LIGHTS := preload("res://world/night_lights.gd")
const SIGNPOSTS := preload("res://world/signposts.gd")
const BIRDS := preload("res://world/birds.gd")
const CRITTERS := preload("res://world/beasts.gd")  # critters.gd and the second lot of wildlife on top
const FOLK := preload("res://world/folk.gd")  # villagers on the paths and the livestock grazing
const SMOKE := preload("res://world/smoke.gd")
const STORM := preload("res://world/storm.gd")
const LOCAL_SOUNDS := preload("res://world/local_sounds.gd")
const SHELTER := preload("res://world/shelter.gd")
const INFO_PANEL := preload("res://world/info_panel.gd")
const FIELD_GUIDE := preload("res://world/field_guide.gd")
const MAP := preload("res://world/map.gd")
const FINDS := preload("res://world/finds.gd")
const PHOTOS := preload("res://world/photos.gd")  # C raises the camera, V the photo album
const PROGRESS := preload("res://world/progress.gd")  # titles, and the gathering once the stories are told
const YEAR := preload("res://world/year.gd")  # the journal's Year page: what each season brought
const EVENTS := preload("res://world/events.gd")
const GLOW := preload("res://world/glow.gd")
const PICKER := preload("res://world/destination_picker.gd")
const FLIGHT := preload("res://world/flight.gd")  # fly there as a bird (the picker's Shift+Enter)
const PATCH := preload("res://world/surface_patch.gd")
const SECTION := preload("res://world/section.gd")
const WATER := preload("res://world/water.gdshader")
const SKY := preload("res://world/sky.gdshader")
const MIST := preload("res://world/mist.gdshader")
const WOODS_HAZE := preload("res://world/woods_haze.gdshader")
const GRADING := preload("res://world/grading.gd")
const EDITOR_LINK := preload("res://world/editor_link.gd")
const TILE_M := 48.0
const SHOTS_FPS := 30  # screenshots draw at most this many frames a second: the frame counts they wait stay
# the same, and an uncapped GPU at full tilt has crashed the PC (driver resets, a VIDEO_TDR_FAILURE)
const SHOTS_TILES := 3  # screenshots load the sections within this many tiles of theirs (7 x 7), not the world
const FOG_HEIGHT_M := 0.0  # mist thickens below this height (the pond lies at -1)
const WINDS := [-1.0, 1.0, 2.0, 0.0]  # G steps through these wind_strength values (wind.gdshaderinc): -1 is the
# wind the weather and the time of day bring (wind_now), then a breeze, blustery, still
const JOIN_M := 1.5  # walk paths whose ends are this close (at a shared connector) are walked as one
const SCENIC_SEEN := 3.0  # --scenic: a metre of path in a section already walked in counts as this many
const HALT_IN_M := 3.0  # --stop: it stops at least this far into the section it walks to
const OPPOSITE := {"north": "south", "south": "north", "east": "west", "west": "east"}
const STEP := {"north": Vector2i(0, 1), "south": Vector2i(0, -1), "east": Vector2i(1, 0), "west": Vector2i(-1, 0)}
const START_H := 14.67  # early afternoon: the sun 38 degrees up in the south-west
const HOUR_S := 60.0  # real seconds per hour of the day
const NIGHT_PACE := 2.0  # the night (moonlit hours) passes this much faster
const PARTS_H := [5.4, 9.0, 14.67, 19.8, 22.5]  # where N stops: sunrise, morning, afternoon, sunset, night
const HURRY_H := 1.5  # hours per second while N hurries on
const WAIT_MAX_H := 4.0  # waiting out a rain that will not pass (the weather fixed): it clears after this long
const WAIT_BLEND := 6.0  # rain that passed while you waited clears this much faster than weather.gd BLEND_S
const RAIN_DROPS := 9000  # raindrops falling round the camera at once, in a downpour
const RAIN_BOX_M := 16.0  # ...within this far of it, either way
const LEAVES := 260  # leaves coming down round the camera at once, at the height of the fall
const LEAF_BOX_M := 14.0  # ...within this far of it, either way
const FROST_THAW := 0.65  # how much of the frost the sun takes off by day (all of it in a mild spell, less in deep
                          # winter: see _set_season)
const CALENDAR := "user://calendar.json"  # the day a walk goes on from (seasons.gd)
const MIST_STEP_M := 2.0  # the mist's ground map (_build_mist): a height every this far...
const MIST_MARGIN_M := 120.0  # ...out to this far beyond the loaded tiles
const MIST_BOX := Vector3(150.0, 16.0, 150.0)  # the box the mist is drawn in, round the camera
const HAZE_BOX := Vector3(120.0, 40.0, 120.0)  # the woods' haze (_build_haze), round the camera
const HAZE_AMBIENT := 0.1  # how much the sky lights the woods' haze (the mist: 0.7)
const HAZE_SUN := 1.15  # the sun's energy at which the woods' haze is full (daylight.gd DAY)
const WIND_DIR := Vector2(0.8, 0.6)  # the way the wind blows (x, z): the wind_direction shader global's
const CLOUD_SPEED := 0.006  # cloud-noise units a second the clouds drift, in a breeze (about 6 m/s)
const CLOUD_EVERY_S := 0.05
const DRY_H := 2.0  # hours of the day soaked ground takes to dry
const WIND_EASE := 0.4  # wind_strength changes at most this much a second
const MIST_WIND := 0.35  # each 1 of wind_strength blows this share of the mist away
const RELIGHT_H := 0.02  # the light is updated when the time has moved this far (the sky re-renders then)
const WATCH_EVERY_S := 1.0  # how often the section files are looked at for changes (_watch_sections)

var _env: Environment
var _walked := {}  # walk piece (Path3D) -> when the walker last set off along it (walked)
var _walked_n := 0
var destination := ""  # --to or F: the section the walker is walking to ("" none: it strolls where it likes)
var arrived := false  # ...and it has got there (and to every stop after it)
var stops: Array = []  # --to=a,b,c: the sections to walk to after destination, in turn
var halt_on_arrival := false  # --stop
var scenic := false  # --scenic
var picking := false  # the destination picker is open: the walker leaves its keys alone
var flight: Node3D  # flight.gd
var trial := false  # a test run (--fly-shots): the calendar, year, map, finds and field guide do not save
var _walker: Node
var _route: Array = []  # the ways still to set off along to get there, in order ({path, offset, dir})
var _ends := {}  # walk piece -> [its start, its end (global), its length, its section's name] (_piece_ends)
var _end_cells := {}  # Vector2i (a JOIN_M square) -> [[walk piece, 0 its start or 1 its end], ...] (_ways_from)
var _visited := {}  # section names the walker has set off along a piece in
var _by_name := {}  # section name -> section node
var _sun: DirectionalLight3D
var _moon: DirectionalLight3D
var _sky_mat: ShaderMaterial
var hour := START_H  # the time of day, 0-24 (ambience.gd listens)
var day := 1  # which day of the walk it is (a new one each midnight; walks go on from the last one's)
var season_offset := 0.0  # seasons the year has been moved on by (Y, --season), as seasons.gd position takes it
var _season_fixed := false  # --season, or screenshots: the calendar is not read or saved
var season_now := {}  # seasons.gd at() for now, with "p" the year's position
var _snow_mode := false  # the rain particles are falling as snow
var _leaves: GPUParticles3D
var leaf_fall := 0.0  # how many leaves come down now, 0-1, before season_life.gd thins them away from the trees
var clock_runs := true
var _hurry_to := -1.0  # N: the hour being hurried on to, or -1
var _lit_h := -100.0  # the hour the light was last set for
var _wind := 0  # index into WINDS
var _wind_to := -1.0  # the wind_strength it is easing to (set with the light)...
var _wind_now := 1.0  # ...and what it is now
var wind_gust := 1.0  # the wind's swell and ease now, times _wind_now in the plants (shelter.gd sets it)
var _wind_shown := -1.0  # wind_strength as last set
var _wait_dry := false  # waiting out the rain under shelter (wait_out_rain): the clock hurries on till it passes
var _wait_dry_h := 0.0  # ...how many hours it has waited
var _fast_blend := false  # the weather turning while you waited turns quickly
var _cloud_drift := Vector2.ZERO  # how far the clouds have drifted (sky.gdshader)
var _cloud_wait := 0.0
var weather := "fair"  # the weather it is turning to (weather.gd ORDER)
var weather_was := "fair"  # ...and the one it is turning from
var _wx_from: Dictionary = WEATHER.STATES["fair"]  # the weather it is turning from...
var _wx_t := 1.0  # ...and how far it has turned (0-1)
var _wx_lit := 1.0  # _wx_t when the light was last set
var weather_drifts := true  # the weather changes on its own (weather.gd NEXT); not with --weather, shots, benches
var _wx_left_h := 0.0  # hours of the day before it changes again
var _wx_rng := RandomNumberGenerator.new()
var wet := 0.0  # how wet the ground is (0 dry, 1 soaked; the "wetness" shader global, footsteps.gd): it wets as
                # the weather does but dries only slowly (DRY_H)
var _wet_set := -1.0  # what the global was last set to
var _rain: GPUParticles3D
var _rain_mat: StandardMaterial3D
var _mist: FogVolume
var _mist_mat: ShaderMaterial
var _mist_on := false
var _haze: FogVolume
var _haze_mat: ShaderMaterial
var _haze_amount := 0.0
var _woods_img: Image  # a pixel per tile: 1 where the section is a wood (_build_haze)
var _woods_rect := Vector4()
var _sections := {}  # Vector2i grid -> section node
var descriptions := {}  # section name -> its description in world.yaml (the info panel shows it)
static var titles := {}  # section name -> its name as written, where world.yaml gives one ("God's Acre")
var lakes := []  # world.json's lakes (rect, level, name)
var shots_glow := false  # --glow: screenshots with the walker's glow lit (glow.gd)
var shots_look := Vector2.INF  # --look: a spot in the section's frame the screenshots also look at
var _far := {}  # world.json's far_terrain (critters.gd wanders out into it)
var _life := []  # the nodes that read the sections when made (_add_life): made again when one is swapped in
var tracks: Node3D  # tracks.gd: prints in the snow (the wildlife and your footsteps lay them)
var _link: Node  # editor_link.gd: E, and notes on the screen
var _watch := {}  # section name -> [modified time loaded, modified time last seen] (_watch_sections)
var _watch_wait := WATCH_EVERY_S
## world.yaml `systems:` (via world.json): the optional systems this world runs (has_system); all without one.
var systems: Array = OPTIONAL_SYSTEMS.duplicate()
const OPTIONAL_SYSTEMS := ["night_lights", "signposts", "birds", "critters", "folk", "smoke", "tracks", "season_life",
		"storm", "shelter", "field_guide", "progress", "year", "flight"]
## world.yaml `environment:` (via world.json): tints and scales on the daylight, and the walker's gravity
## (assetgarden/world.py Environment). Empty = AssetGarden's own look.
var environment := {}


func _ready() -> void:
	var t0 := Time.get_ticks_usec()
	_read_world_settings()
	var only := ""
	var shots_dir := ""
	var scene := ""
	var bench_file := ""
	var from := ""
	var edit_with := ""
	var fly := ""
	var fly_shots := ""
	var fly_way := ""
	for arg in OS.get_cmdline_user_args():  # the day first: --season counts from it
		if arg.begins_with("--day="):
			day = maxi(1, arg.substr(6).to_int())
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--section="):
			only = arg.substr(10)
		elif arg.begins_with("--from="):
			from = arg.substr(7)
		elif arg.begins_with("--to="):
			stops = Array(arg.substr(5).split(",", false))
			destination = stops.pop_front() if not stops.is_empty() else ""
		elif arg == "--stop":
			halt_on_arrival = true
		elif arg == "--scenic":
			scenic = true
		elif arg == "--glow":
			shots_glow = true
		elif arg.begins_with("--shots="):
			shots_dir = arg.substr(8)
		elif arg.begins_with("--look="):
			var xz := arg.substr(7).split(",")
			if xz.size() == 2:
				shots_look = Vector2(xz[0].to_float(), xz[1].to_float())
		elif arg.begins_with("--scene="):
			scene = arg.substr(8)
		elif arg.begins_with("--bench="):
			bench_file = arg.substr(8)
		elif arg.begins_with("--edit-with="):
			edit_with = arg.substr(12)
		elif arg.begins_with("--fly="):
			fly = arg.substr(6)
		elif arg.begins_with("--fly-way="):
			fly_way = arg.substr(10)
		elif arg.begins_with("--fly-shots="):
			fly_shots = arg.substr(12)
			trial = true
		elif arg.begins_with("--hour="):
			hour = fposmod(arg.substr(7).to_float(), 24.0)
		elif arg.begins_with("--season="):
			var p := SEASONS.parse(arg.substr(9))
			if p < 0.0:
				push_error("world: no season %s (%s, or 0-4)" % [arg.substr(9), ", ".join(SEASONS.NAMES)])
			else:
				season_offset = p - SEASONS.position(day, hour)
				_season_fixed = true
		elif arg.begins_with("--weather="):
			weather = arg.substr(10)
			if not WEATHER.STATES.has(weather):
				push_error("world: no weather %s (%s)" % [weather, ", ".join(WEATHER.ORDER)])
				weather = "fair"
			_wx_from = WEATHER.STATES[weather]
			weather_was = weather
			weather_drifts = false
	clock_runs = shots_dir == "" and bench_file == ""
	if shots_dir != "" or fly_shots != "":
		Engine.max_fps = SHOTS_FPS
	weather_drifts = weather_drifts and clock_runs
	_wx_rng.randomize()
	_wx_left_h = WEATHER.spell_h(weather, hour, _wx_rng)
	if not _season_fixed and not clock_runs:  # screenshots and benches: midsummer, as they always were
		season_offset = SEASONS.MIDSUMMER - SEASONS.position(day, hour)
		_season_fixed = true
	elif not _season_fixed:
		_load_calendar()

	var times := ["engine %d" % (t0 / 1000)]  # what starting took, ms (printed once the world is up)
	var lap := [t0]
	var mark := func(what: String) -> void:
		var now := Time.get_ticks_usec()
		times.append("%s %d" % [what, (now - lap[0]) / 1000])
		lap[0] = now
	_build_environment()
	_build_rain()
	_build_leaves()
	_set_light()
	_build_surroundings()
	mark.call("sky")

	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/world.json"))
	if scene != "":
		world = {"sections": [{"name": scene, "grid": [0, 0]}]}
	var start: Node3D = null
	var split := [0, 0, 0]  # loading, instancing and adding the sections, usec
	lakes = world.get("lakes", []) if scene == "" else []
	# benches load the whole world and start at the section asked for; screenshots load the sections within
	# SHOTS_TILES of it (neighbours, seams and the near view show; the far terrain fills in beyond). The scenes
	# (and the assets they place) load on worker threads, all asked for at once.
	var near := _shots_area(world["sections"], only) if shots_dir != "" else {}
	var loading := {}  # section name -> the path being loaded on a thread
	for entry in world["sections"]:
		if only != "" and entry["name"] != only and shots_dir == "" and bench_file == "":
			continue
		if not near.is_empty() and not near.has(entry["name"]):
			continue
		var path := _section_source(entry["name"])
		if ResourceLoader.load_threaded_request(path, "PackedScene", true) == OK:
			loading[entry["name"]] = path
	for entry in world["sections"]:
		descriptions[entry["name"]] = entry.get("description", "")
		if entry.get("title", "") != "":
			titles[entry["name"]] = entry["title"]
		if only != "" and entry["name"] != only and shots_dir == "" and bench_file == "":
			continue
		if not near.is_empty() and not near.has(entry["name"]):
			continue
		var t_load := Time.get_ticks_usec()
		var packed: PackedScene = null
		if loading.has(entry["name"]):
			packed = ResourceLoader.load_threaded_get(loading[entry["name"]]) as PackedScene
			if packed != null and String(loading[entry["name"]]).ends_with(".tscn"):
				_save_section_bin(entry["name"], packed)
		if packed == null:
			packed = _load_section(entry["name"])
		split[0] += Time.get_ticks_usec() - t_load
		if packed == null:
			push_error("world: section %s not found" % entry["name"])
			continue
		var grid := Vector2i(int(entry["grid"][0]), int(entry["grid"][1]))
		var t_inst := Time.get_ticks_usec()
		var section := packed.instantiate() as Node3D
		section.position = Vector3(grid.x * TILE_M, 0, -grid.y * TILE_M)  # rows run north, which is -z
		var t_add := Time.get_ticks_usec()
		add_child(section)
		split[1] += t_add - t_inst
		split[2] += Time.get_ticks_usec() - t_add
		_sections[grid] = section
		_by_name[entry["name"]] = section
		if start == null or entry["name"] == only or entry["name"] == from:
			start = section
	if start == null:
		push_error("world: no sections to show")
		get_tree().quit(1)
		return
	mark.call("%d sections" % _sections.size())
	times[-1] += " (load %d, instance %d, add %d)" % [split[0] / 1000, split[1] / 1000, split[2] / 1000]
	_check_connections()
	mark.call("connections")
	if scene == "":
		_build_far_terrain(world.get("far_terrain", {}), world.get("lakes", []))
		_build_lakes(world.get("lakes", []))
	_build_mist(world.get("far_terrain", {}) if scene == "" else {}, world.get("lakes", []) if scene == "" else [])
	_set_light()
	_far = world.get("far_terrain", {}) if scene == "" else {}
	mark.call("far terrain, lakes, mist")
	_add_life(false)
	mark.call("life")
	print("world: started in %d ms (%s)" % [(Time.get_ticks_usec()) / 1000, ", ".join(times)])

	if shots_dir != "":
		_take_shots(start, shots_dir)
		return
	if bench_file != "":
		_bench(start, bench_file, (Time.get_ticks_usec() - t0) / 1000.0)
		return
	var walker := CharacterBody3D.new()
	walker.set_script(WALKER)
	walker.path = start.walk_pieces()[0]
	_walker = walker
	if destination != "":
		_set_off(walker, start)
	walked(walker.path)
	walker.world = self
	add_child(walker)
	_add_life(true, true)
	if has_system("storm"):
		var storm := Node3D.new()  # lightning and thunder in heavy rain (never in screenshots: it flashes at random)
		storm.set_script(STORM)
		storm.world = self
		add_child(storm)
	var info := CanvasLayer.new()  # I: where you are, the time, the weather...
	info.set_script(INFO_PANEL)
	info.world = self
	info.walker = walker
	add_child(info)
	if has_system("field_guide"):
		var guide := CanvasLayer.new()  # J: the wildlife you have seen
		guide.set_script(FIELD_GUIDE)
		guide.world = self
		guide.walker = walker
		add_child(guide)
	var map := CanvasLayer.new()  # M: the sections you have explored
	map.set_script(MAP)
	map.world = self
	map.walker = walker
	add_child(map)
	var finds := CanvasLayer.new()  # Q: look closer at a find, K: the list of them
	finds.set_script(FINDS)
	finds.world = self
	finds.walker = walker
	add_child(finds)
	var photos := CanvasLayer.new()  # C: photo mode, V: the photo album
	photos.set_script(PHOTOS)
	photos.world = self
	photos.walker = walker
	add_child(photos)
	if has_system("progress"):
		var progress := CanvasLayer.new()  # the journal's last page; the gathering on Fair Green (gathering.gd)
		progress.set_script(PROGRESS)
		progress.world = self
		progress.walker = walker
		add_child(progress)
	if has_system("year"):
		var year := Node.new()  # the journal's Year page: what each season brought and what you saw in it
		year.set_script(YEAR)
		year.world = self
		add_child(year)
	var picker := CanvasLayer.new()  # F: walk, fly or jump to a section
	picker.set_script(PICKER)
	picker.world = self
	add_child(picker)
	if has_system("flight"):
		flight = Node3D.new()
		flight.set_script(FLIGHT)
		flight.world = self
		flight.walker = walker
		flight.shots_dir = fly_shots
		if fly_way in FLIGHT.WAYS:  # --fly-way: bird or carpet
			flight.way = fly_way
		add_child(flight)
	if fly != "":  # --fly: take off for it once the world has settled
		_fly_soon.call_deferred(fly)
	_link = CanvasLayer.new()  # E: edit the section you are in
	_link.set_script(EDITOR_LINK)
	_link.world = self
	_link.walker = walker
	_link.python = edit_with
	add_child(_link)
	for name in _by_name:
		var t := FileAccess.get_modified_time(_section_file(name))
		_watch[name] = [t, t]
	print("world: %d section(s); walking %s" % [_sections.size(), start.section_name]
		  + (" to %s" % ", ".join([destination] + stops) if destination != "" else ""))


## --to: plans the way from `start`'s walk paths to the destination and puts the walker on the first piece of
## it, facing the right way.
func _set_off(walker: Node, start: Node3D) -> void:
	for to in [destination] + stops:
		if not _by_name.has(to):
			push_error("world: no section %s to walk to" % to)
			destination = ""
			stops = []
			return
	if start.section_name == destination:
		_arrive()  # on to the next stop, if there is one
	if destination == "" or arrived:
		return
	var starts := []  # set off from either end of any of the section's own walk pieces
	for piece in start.walk_pieces():
		starts.append({"path": piece, "offset": 0.0, "dir": 1.0})
		starts.append({"path": piece, "offset": _piece_ends(piece)[2], "dir": -1.0})
	_route = _search(starts, destination)["route"]
	if _route.is_empty():
		push_error("world: no way along the walk paths from %s to %s" % [start.section_name, destination])
		destination = ""
		stops = []
		return
	print("walker: walking to %s, %s" % [destination, _route_words(_route)])
	var first: Dictionary = _route.pop_front()
	walker.path = first["path"]
	walker._offset = first["offset"]
	walker._dir = first["dir"]
	if _route.is_empty():
		_arrive(first)


## F, Enter: walk from where the walker is to the section `name` (instead of any --to stops). Returns the
## line it printed.
func walk_to(to: String) -> String:
	stops = []
	destination = to
	arrived = false
	_walker.halt_path = null
	if not _walker.auto:
		_walker._go_auto()  # back on the nearest path
	var here := section_at(_walker.global_position.x, _walker.global_position.z)
	if here != null and here.section_name == to:
		_arrive()
		return "Here already: %s" % title_of(to)
	_route = _search(_walker_starts(), to)["route"]
	if _route.is_empty():
		destination = ""
		print("walker: no way along the walk paths to %s" % to)
		return "No way there along the paths"
	var words := _route_words(_route)
	print("walker: walking to %s, %s" % [to, words])
	var first: Dictionary = _route.pop_front()  # the piece it is on, one way or the other
	_walker._dir = first["dir"]
	if _route.is_empty():
		_arrive(first)
	return "Walking to %s, %s" % [title_of(to), words.split(":")[0]]


## F, Shift+Enter (or Shift+click on the map): fly there as a bird (flight.gd). Returns what to say.
func fly_to(to: String) -> String:
	return flight.fly_to(to) if flight != null else ""


func _fly_soon(to: String) -> void:
	for i in 30:
		await get_tree().process_frame
	print(fly_to(to))


## The ground's height at (x, z): a loaded tile's, else the far terrain's.
func ground_at(x: float, z: float) -> float:
	var sec := _section_at(x, z)
	if sec != null:
		return sec.position.y + sec.height_at(x - sec.position.x, z - sec.position.z)
	return _far_height(_far, x, z)


## F, Ctrl+Enter: put the walker straight into the section `name`, on its walk path near the middle, strolling.
func jump_to(to: String) -> void:
	var sec: Node3D = _by_name[to]
	destination = ""
	stops = []
	_route = []
	_walker.halt_path = null
	_walker.global_position = _middle_of(sec)
	_walker.put_on_path(0.0)
	walked(_walker.path)
	print("walker: jumped to %s" % to)


## The point on `sec`'s walk paths closest to the middle of the tile.
func _middle_of(sec: Node3D) -> Vector3:
	var best := Vector3.INF
	for piece: Path3D in sec.walk_pieces():
		var centre := piece.to_local(sec.global_position)
		var e: Array = _piece_ends(piece)
		centre.y = piece.to_local((e[0] + e[1]) / 2.0).y
		var p := piece.to_global(piece.curve.get_closest_point(centre))
		if best == Vector3.INF or Vector2(p.x - sec.global_position.x, p.z - sec.global_position.z).length() \
				< Vector2(best.x - sec.global_position.x, best.z - sec.global_position.z).length():
			best = p
	return best


## How far it is along the walk paths from the walker to each section it can get to (section name -> metres;
## 0 for the one it is in). For the destination picker.
func distances() -> Dictionary:
	var reach: Dictionary = _search(_walker_starts(), "")["reach"]
	var here := section_at(_walker.global_position.x, _walker.global_position.z)
	if here != null:
		reach[here.section_name] = 0.0
	return reach


## The walker's own piece, walked on from where it is either way.
func _walker_starts() -> Array:
	return [{"path": _walker.path, "offset": _walker._offset, "dir": 1.0},
			{"path": _walker.path, "offset": _walker._offset, "dir": -1.0}]


## "1.2 km by the paths: a > b > c" for a route: how far, and the sections it goes through.
func _route_words(route: Array) -> String:
	var m := 0.0
	var through := []
	for i in route.size():
		var e: Array = _piece_ends(route[i]["path"])
		if i < route.size() - 1:
			m += e[2]
		if i == 0:  # set off part way along it
			m -= route[0]["offset"] if route[0]["dir"] > 0.0 else e[2] - route[0]["offset"]
		if through.is_empty() or through[-1] != e[3]:
			through.append(e[3])
	return "%s by the paths: %s" % [_metres(m), " > ".join(through)]


static func _metres(m: float) -> String:
	return ("%.1f km" % (m / 1000.0)) if m >= 1000.0 else "%d m" % roundi(m)


## The walker has reached the destination, setting off along `way` (none when it started there): it stops
## there with --stop, and walks on to the next stop if there is one.
func _arrive(way: Dictionary = {}) -> void:
	print("walker: reached %s" % destination)
	if halt_on_arrival and not way.is_empty() and _walker != null:
		_walker.halt_path = way["path"]
		_walker.halt_at = _halt_offset(way)
	_route = []
	if stops.is_empty():
		arrived = true
	else:
		destination = stops.pop_front()
		print("walker: on to %s" % destination)


## Where along `way`'s piece to stop: nearest the middle of its section, but at least HALT_IN_M into it.
func _halt_offset(way: Dictionary) -> float:
	var piece: Path3D = way["path"]
	var e: Array = _piece_ends(piece)
	var mid := piece.to_global(piece.curve.get_closest_point(piece.to_local(_middle_of(_by_name[e[3]]))))
	var at := piece.curve.get_closest_offset(piece.to_local(mid))
	var least := minf(HALT_IN_M, e[2])
	return maxf(at, least) if way["dir"] > 0.0 else minf(at, e[2] - least)


## Just reached a stop setting off along `way`, with another to go to: the way on there, which may be straight
## back out (rather than walking the piece to its end first). With --stop it stands first (walker.gd halt_at),
## and plans when it strolls on (resumed).
func _on_to_next(way: Dictionary) -> Dictionary:
	if arrived or destination == "" or halt_on_arrival:
		return way
	var back := {"path": way["path"], "offset": way["offset"], "dir": -way["dir"]}
	var r: Array = _search([way, back], destination)["route"]
	if r.is_empty():
		return way
	_route = r
	print("walker: walking to %s, %s" % [destination, _route_words(_route)])
	var first: Dictionary = _route.pop_front()
	if _route.is_empty():
		_arrive(first)
	return first


## The walker strolls again (P, H, or put back by itself): walking somewhere, it plans the way from where it is
## now, either way along the piece it is on, rather than carry on the way it was going.
func resumed() -> void:
	if destination == "" or arrived or _walker == null:
		return
	var r: Array = _search(_walker_starts(), destination)["route"]
	if r.is_empty():
		return  # continue_from tries again at the end of the piece
	_route = r
	print("walker: walking to %s, %s" % [destination, _route_words(_route)])
	var first: Dictionary = _route.pop_front()
	_walker._dir = first["dir"]
	if _route.is_empty():
		_arrive(first)


## How far the walker still has to go along the walk paths to reach the destination (0 once there, or with
## none).
func route_left_m(walker: Node) -> float:
	if destination == "" or arrived:
		return 0.0
	if _route.is_empty():  # standing at a stop (--stop): the way on is planned when it strolls on
		return _search(_walker_starts(), destination)["reach"].get(destination, 0.0)
	var length: float = walker.path.curve.get_baked_length()
	var m: float = (length - walker._offset) if walker._dir > 0.0 else walker._offset
	for i in _route.size() - 1:  # the last piece is in the destination: the walk ends where it starts
		m += _piece_ends(_route[i]["path"])[2]
	return m


## Where to walk on from the end of `path` at `point`: another walk piece that starts or ends there (at a
## junction in a section, or at the connector two sections share). Walking to a destination, the next piece of
## the way there (planned again from here if it has gone off it). Otherwise, where there are several ways on, the
## one walked least lately (one never walked first), so a long stroll goes everywhere in time; never straight
## back. Returns {path, offset, dir}, walking away from the meeting point, or {} when the way ends here.
func continue_from(path: Path3D, point: Vector3) -> Dictionary:
	var ways := _ways_from(point, path)
	if destination != "" and not arrived:
		if not _route.is_empty():
			for w in ways:
				if w["path"] == _route[0]["path"] and w["dir"] == _route[0]["dir"]:
					_route.pop_front()
					if _route.is_empty():
						_arrive(w)
						return _on_to_next(w)
					return w
		# off the planned way (walked somewhere by hand, put back on the path, or on to the next stop): find it
		# again from here
		_route = plan_route(point, path, destination)
		if not _route.is_empty():
			print("walker: walking to %s from %s, %s" % [destination, _piece_ends(path)[3], _route_words(_route)])
			var w: Dictionary = _route.pop_front()
			if _route.is_empty():
				_arrive(w)
				return _on_to_next(w)
			return w
		# no way on from here but back: turn round, and plan again at the other end
		return {}
	if ways.is_empty():
		return {}
	ways.shuffle()  # ties go either way
	var best: Dictionary = ways[0]
	for w in ways:
		if _walked.get(w["path"], -1) < _walked.get(best["path"], -1):
			best = w
	return best


## The ways on from `point`: every walk piece but `path` that starts or ends within JOIN_M of it, as
## {path, offset, dir} walking away from it. The piece ends are kept in JOIN_M squares, so only the nine
## round `point` are looked in.
func _ways_from(point: Vector3, path: Path3D) -> Array:
	if _end_cells.is_empty():
		for grid in _sections:
			for piece in _sections[grid].walk_pieces():
				var e: Array = _piece_ends(piece)
				for which in 2:
					var c := _end_cell(e[which])
					if not _end_cells.has(c):
						_end_cells[c] = []
					_end_cells[c].append([piece, which])
	var ways := []
	var c := _end_cell(point)
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for entry in _end_cells.get(c + Vector2i(dx, dz), []):
				var piece: Path3D = entry[0]
				if piece == path:
					continue
				var e: Array = _piece_ends(piece)
				if e[entry[1]].distance_to(point) < JOIN_M:
					ways.append({"path": piece, "offset": 0.0 if entry[1] == 0 else e[2],
								 "dir": 1.0 if entry[1] == 0 else -1.0})
	return ways


static func _end_cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / JOIN_M), floori(p.z / JOIN_M))


## [start, end (global), length, section name] of a walk piece (they never move, so worked out once).
func _piece_ends(path: Path3D) -> Array:
	if not _ends.has(path):
		var length: float = path.curve.get_baked_length()
		var sec := path.get_parent()
		while sec != null and not "section_name" in sec:
			sec = sec.get_parent()
		_ends[path] = [path.to_global(path.curve.sample_baked(0.0)), path.to_global(path.curve.sample_baked(length)),
					   length, String(sec.section_name) if sec != null else ""]
	return _ends[path]


## The shortest way along the walk paths from `point` (not back along `path`, which may be null) into the
## section named `to`: the ways to set off along in turn ({path, offset, dir}, as continue_from returns them),
## the last one the first piece walked in that section; [] when there is no way there.
func plan_route(point: Vector3, path: Path3D, to: String) -> Array:
	return _search(_ways_from(point, path), to)["route"]


## Dijkstra over (walk piece, which way it is walked), from any of the ways `starts` ({path, offset, dir}; one
## part way along its piece counts only the rest of it). Each piece costs its length, SCENIC_SEEN times that in
## a section already walked in with --scenic. Returns {route (as plan_route), reach: section name -> metres
## along the paths to where it is first entered}; with `to` "" it looks everywhere and the route is [].
func _search(starts: Array, to: String) -> Dictionary:
	var best := {}  # state key -> {cost, m (metres), way, prev key}
	var open := {}  # state keys not yet settled
	var reach := {}
	for w in starts:
		var k := _state_key(w)
		var length: float = _piece_ends(w["path"])[2]
		var done: float = w["offset"] if w["dir"] > 0.0 else length - w["offset"]  # already behind it
		best[k] = {"cost": -done, "m": -done, "way": w, "prev": ""}
		open[k] = true
	while not open.is_empty():
		var k := ""
		for o in open:
			if k == "" or best[o]["cost"] < best[k]["cost"]:
				k = o
		open.erase(k)
		var way: Dictionary = best[k]["way"]
		var e: Array = _piece_ends(way["path"])
		if not reach.has(e[3]):
			reach[e[3]] = maxf(best[k]["m"], 0.0)
		if e[3] == to:
			var route := []
			while k != "":
				route.push_front(best[k]["way"])
				k = best[k]["prev"]
			return {"route": route, "reach": reach}
		var weight := SCENIC_SEEN if scenic and _visited.has(e[3]) else 1.0
		var cost: float = best[k]["cost"] + e[2] * weight
		var m: float = best[k]["m"] + e[2]
		for w in _ways_from(e[1] if way["dir"] > 0.0 else e[0], way["path"]):
			var n := _state_key(w)
			if not best.has(n) or cost < best[n]["cost"]:
				best[n] = {"cost": cost, "m": m, "way": w, "prev": k}
				open[n] = true
	return {"route": [], "reach": reach}


static func _state_key(way: Dictionary) -> String:
	return "%d%s" % [way["path"].get_instance_id(), "+" if way["dir"] > 0.0 else "-"]


## The walker has set off along `path` (continue_from prefers the ways walked least lately).
func walked(path: Path3D) -> void:
	_walked_n += 1
	_walked[path] = _walked_n
	_visited[_piece_ends(path)[3]] = true


## The walk path closest to `point` (for resuming the stroll after walking somewhere by hand).
func nearest_path(point: Vector3, fallback: Path3D) -> Path3D:
	var best := fallback
	var best_d := INF
	for grid in _sections:
		for p in _sections[grid].walk_pieces():
			var d: float = p.to_global(p.curve.get_closest_point(p.to_local(point))).distance_to(point)
			if d < best_d:
				best_d = d
				best = p
	return best


## Makes the things that read the sections when they are made: lit windows and lamps, birds, critters and
## smoke (in screenshots too), and with `sounds` the ambience and the local sounds (walking only). With
## `sounds_only` just those. reload_sections frees them and makes them again.
func _add_life(sounds: bool, sounds_only := false) -> void:
	var made := []
	if not sounds_only:
		var lights := Node.new()  # lit windows and lamps
		lights.set_script(NIGHT_LIGHTS)
		lights.world = self
		if has_system("night_lights"):
			made.append(lights)
		else:
			lights.free()
		var signs := Node.new()  # the signposts' arms, pointing to the places round about, and street signs
		signs.set_script(SIGNPOSTS)
		signs.world = self
		if has_system("signposts"):
			made.append(signs)
		else:
			signs.free()
		var birds := Node3D.new()  # the birds and bats you see
		birds.set_script(BIRDS)
		birds.world = self
		birds.lakes = lakes
		if has_system("birds"):
			made.append(birds)
		else:
			birds.free()
		var critters := Node3D.new()  # small wildlife, critters.gd and beasts.gd
		critters.set_script(CRITTERS)
		critters.world = self
		critters.lakes = lakes
		critters.far = _far
		if has_system("critters"):
			made.append(critters)
		else:
			critters.free()
		var folk := Node3D.new()  # villagers walking the paths, sheep grazing
		folk.set_script(FOLK)
		folk.world = self
		folk.lakes = lakes
		if has_system("folk"):
			made.append(folk)
		else:
			folk.free()
		var smoke := Node3D.new()  # chimney smoke
		smoke.set_script(SMOKE)
		smoke.world = self
		if has_system("smoke"):
			made.append(smoke)
		else:
			smoke.free()
		tracks = Node3D.new()  # prints in the snow (made before the wildlife, which lays them)
		tracks.set_script(TRACKS)
		tracks.world = self
		if has_system("tracks"):
			made.push_front(tracks)
		else:
			tracks.free()
			tracks = null
		var season_life := Node3D.new()  # the seasons in the sections: snow on props, leaf litter, breath
		season_life.set_script(SEASON_LIFE)
		season_life.world = self
		if has_system("season_life"):
			made.append(season_life)
		else:
			season_life.free()
		var events := Node3D.new()  # timed events: the bonfire, the beacons, the fairy dance...
		events.set_script(EVENTS)
		events.world = self
		made.append(events)
	if sounds:
		var ambience := Node.new()  # birds, wind, brooks (screenshots and benches stay silent)
		ambience.set_script(AMBIENCE)
		ambience.world = self
		made.append(ambience)
		var local_sounds := Node.new()  # fountains, bees, the smithy, the church bell...
		local_sounds.set_script(LOCAL_SOUNDS)
		local_sounds.world = self
		made.append(local_sounds)
		var shelter := Node3D.new()  # under a roof or a tree: the rain kept off, and how it and the wind sound
		shelter.set_script(SHELTER)
		shelter.world = self
		if has_system("shelter"):
			made.push_front(shelter)  # before the ambience, which reads it
		else:
			shelter.free()
	for n in made:
		add_child(n)
	_life.append_array(made)


static func _section_file(name: String) -> String:
	return "res://world/sections/%s.tscn" % name


const SECTIONS_BIN := "res://.godot/sections_bin"  # binary copies of the section scenes (Godot's own cache folder)


## A section's scene. The .tscn files are text (tens of MB for the world) and parsing them was a large part of
## starting up, so each is also kept as a binary .scn in SECTIONS_BIN, used while it is newer than the .tscn.
static func _load_section(name: String) -> PackedScene:
	var path := _section_source(name)
	var packed := load(path) as PackedScene
	if packed == null and path != _section_file(name):  # a broken copy: the text
		path = _section_file(name)
		packed = load(path) as PackedScene
	if packed != null and path.ends_with(".tscn"):
		_save_section_bin(name, packed)
	return packed


## Where to load a section from: its binary copy while that is newer than the .tscn, else the .tscn.
static func _section_source(name: String) -> String:
	var src := _section_file(name)
	var bin := "%s/%s.scn" % [SECTIONS_BIN, name]
	if FileAccess.file_exists(bin) and FileAccess.get_modified_time(bin) > FileAccess.get_modified_time(src):
		return bin
	return src


static func _save_section_bin(name: String, packed: PackedScene) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SECTIONS_BIN))
	ResourceSaver.save(packed, "%s/%s.scn" % [SECTIONS_BIN, name])


## Walking: every WATCH_EVERY_S, the sections whose .tscn has changed since it was loaded, and has stayed the
## same since the last look (so it is not still being written), are swapped in, all in one go.
func _watch_sections(delta: float) -> void:
	_watch_wait -= delta
	if _watch_wait > 0.0 or _watch.is_empty():
		return
	_watch_wait = WATCH_EVERY_S
	var changed := []
	for name in _watch:
		var t := FileAccess.get_modified_time(_section_file(name))
		var w: Array = _watch[name]
		if t != w[0] and t == w[1]:
			changed.append(name)
			w[0] = t
		w[1] = t
	if not changed.is_empty():
		reload_sections(changed)


## Swaps in the sections named afresh from their .tscn files, in the same places. The walker stays where it
## stands (lifted onto the ground if that has risen under it); if the walk piece it was on has gone with the old
## section it takes the nearest new one, and a way being walked to a destination is planned again. The things
## that read the sections when made (_add_life) are made again.
func reload_sections(names: Array) -> void:
	var t0 := Time.get_ticks_msec()
	var gone := {}  # the old sections' walk pieces
	var swapped := []
	for name in names:
		var old: Node3D = _by_name.get(name)
		if old == null:
			continue
		var packed := ResourceLoader.load(_section_file(name), "PackedScene",
				ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		var fresh: Node3D = packed.instantiate() as Node3D if packed != null else null
		if fresh == null:
			_link.note("Could not load %s: kept as it was" % name)
			continue
		for piece in old.walk_pieces():
			gone[piece] = true
		var grid: Vector2i = _sections.find_key(old)
		fresh.position = old.position
		remove_child(old)
		old.queue_free()
		add_child(fresh)
		_sections[grid] = fresh
		_by_name[name] = fresh
		swapped.append(name)
	if swapped.is_empty():
		return
	# the walk-piece caches are worked out again as they are needed
	_ends.clear()
	_end_cells.clear()
	for piece in gone:
		_walked.erase(piece)
	var p: Vector3 = _walker.global_position
	if gone.has(_walker.halt_path):
		_walker.halt_path = null
	var rerouted := false
	for way in _route:
		rerouted = rerouted or gone.has(way["path"])
	if gone.has(_walker.path):
		_walker.path = nearest_path(p, null)
		_walker._offset = _walker.path.curve.get_closest_offset(_walker.path.to_local(p))
		rerouted = true
	if rerouted:
		_route = []
		if _walker.auto:
			resumed()  # the way there from here (or continue_from finds it at the end of the piece)
	var here := section_at(p.x, p.z)
	if here != null and swapped.has(String(here.section_name)):
		var o := here.global_position
		var ground: float = o.y + here.height_at(p.x - o.x, p.z - o.z)
		if p.y < ground:
			_walker.global_position.y = ground + 0.05
			_walker.velocity = Vector3.ZERO
	for n in _life:
		n.queue_free()
	_life.clear()
	_add_life(true)
	_link.note("Updated %s" % ", ".join(swapped.map(func(n): return title_of(n))))
	print("world: swapped in %s (%d ms)" % [", ".join(swapped), Time.get_ticks_msec() - t0])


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
	# where the walker can go at each end of each section's main walk path
	for grid in _sections:
		var section: Node3D = _sections[grid]
		var path: Path3D = section.walk_path()
		if path == null or path.curve == null or path.curve.point_count < 2:
			continue
		for end in [["start", 0.0], ["end", path.curve.get_baked_length()]]:
			var at := path.to_global(path.curve.sample_baked(end[1]))
			var into := {}
			for g in [grid + Vector2i(1, 0), grid + Vector2i(-1, 0), grid + Vector2i(0, 1), grid + Vector2i(0, -1),
					grid + Vector2i(1, 1), grid + Vector2i(1, -1), grid + Vector2i(-1, 1), grid + Vector2i(-1, -1)]:
				if not _sections.has(g):  # a join is JOIN_M across: only the tiles round about can meet this end
					continue
				for p in _sections[g].walk_pieces():
					var length: float = p.curve.get_baked_length()
					if p.to_global(p.curve.sample_baked(0.0)).distance_to(at) < JOIN_M \
							or p.to_global(p.curve.sample_baked(length)).distance_to(at) < JOIN_M:
						into[_sections[g].section_name] = true
			var where := "turns round" if into.is_empty() else "walks on into %s" % ", ".join(into.keys())
			print("world: %s path %s: %s" % [section.section_name, end[0], where])


## The light: the sun and, from dusk to first light, the moon (two directional lights), a blue sky with fair-weather clouds
## (sky.gdshader) that lights the shade a cooler blue, haze that thickens in the low ground round the pond
## and fades the edge of the built world, and AgX tonemapping with a little contrast. What changes with the
## time of day is set in _set_light, from daylight.gd.
## systems: and environment: from world.json (world.yaml); a missing file or key leaves AssetGarden's defaults.
func _read_world_settings() -> void:
	if not FileAccess.file_exists("res://world/world.json"):
		return
	var w = JSON.parse_string(FileAccess.get_file_as_string("res://world/world.json"))
	if w is Dictionary:
		systems = w.get("systems", systems)
		environment = w.get("environment", {})


## Whether this world runs an optional system (OPTIONAL_SYSTEMS); every one when world.yaml has no `systems:`.
func has_system(name: String) -> bool:
	return systems.has(name)


## The daylight `l` (daylight.gd light, after the weather) with world.yaml's environment: applied: colour tints
## (multiplied in) on the sun, sky, fog and clouds, and scales on the haze, cloud cover and stars.
func _environment_light(l: Dictionary) -> Dictionary:
	if environment.is_empty():
		return l
	var tint := func(key: String) -> Color:
		return Color.html(environment.get(key, "#ffffff"))
	for k in [["sun_color", "sun_tint"], ["zenith", "sky_tint"], ["horizon", "sky_tint"], ["fog", "fog_tint"],
			["cloud_lit", "cloud_tint"], ["cloud_shade", "cloud_tint"]]:
		if l.has(k[0]) and l[k[0]] is Color:
			l[k[0]] = l[k[0]] * tint.call(k[1])
	l["haze"] = float(l["haze"]) * float(environment.get("haze", 1.0))
	l["cloud_cover"] = clampf(float(l["cloud_cover"]) * float(environment.get("clouds", 1.0)), 0.0, 1.0)
	l["stars"] = float(l["stars"]) * float(environment.get("stars", 1.0))
	return l


func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = SKY
	sky.sky_material = sky_mat
	_sky_mat = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.4
	env.ambient_light_energy = 1.4  # the shade lit by the sky, not left near-black...
	env.ambient_light_sky_contribution = 0.75  # ...and partly by a neutral light, so it is not too blue
	env.ambient_light_color = Color(0.62, 0.62, 0.58)
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.08
	env.adjustment_color_correction = GRADING.lut()  # a gentle photographic grade (grading.gd)
	env.sdfgi_enabled = true
	env.ssao_enabled = true
	env.glow_enabled = true
	env.fog_enabled = true  # haze, so the edge of the built world fades instead of stopping
	env.fog_light_color = Color(0.70, 0.76, 0.84)  # the sky's horizon
	env.fog_density = 0.0022
	env.fog_aerial_perspective = 0.6
	env.fog_sky_affect = 0.25
	env.fog_sun_scatter = 0.12  # brighter, warmer haze looking towards the sun
	env.fog_height = FOG_HEIGHT_M  # thicker below this: mist lies in the hollows
	env.fog_height_density = 0.06
	env.volumetric_fog_density = 0.0  # volumetric fog only for the low mist (_build_mist), switched on with it
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_ambient_inject = 0.7  # lit by the sky in the shade too, not only by the sun
	env.volumetric_fog_length = 96.0  # the mist shows this far off
	env.volumetric_fog_anisotropy = 0.6  # light scatters mostly onwards: shafts and mist brightest towards the sun
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50.0  # the fog hides what is further; nearer shadows get the resolution
	add_child(sun)
	var moon := DirectionalLight3D.new()
	moon.light_color = DAYLIGHT.MOON_COLOR
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 50.0
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY  # the sky draws the moon itself (moon_dir)
	add_child(moon)
	_env = env
	_sun = sun
	_moon = moon


func _build_surroundings() -> void:
	# A floor you cannot fall through anywhere, well below the lowest valley. The land beyond the built tiles is
	# _build_far_terrain (flat grass instead when a single scene is loaded with --scene, e.g. by ag bench).
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.position.y = -500.0
	body.add_child(shape)
	add_child(body)
	var args := " ".join(OS.get_cmdline_user_args())
	if args.contains("--scene="):
		var far := Node3D.new()
		far.set_script(PATCH)
		far.size = Vector2(800, 800)
		far.kind = 0
		far.layer = 0
		far.position.y = -0.03
		add_child(far)


## The hills round the built world, from world.json's far_terrain (assetgarden/world.py far_terrain): a coarse
## grass-covered mesh with holes where the loaded sections lie. Its grid lines fall on the tile edges. A tile's
## edge follows the ground every half metre and this mesh only every 12 m, so where a cell borders a loaded tile its
## edge there is stitched to the tile's: a point on each of the tile's grid points, at its heights, the cell filled as a fan
## from its centre. The ground runs on from the tile with no step (the tile's skirt is left hidden below it).
func _build_far_terrain(far: Dictionary, lakes: Array) -> void:
	if far.is_empty():
		return
	var x0: float = far["origin"][0]
	var z0: float = far["origin"][1]
	var step: float = far["step"]
	var nx := int(far["count"][0])
	var nz := int(far["count"][1])
	var hs: Array = far["heights"]
	var points: Array[Vector3] = []  # an Array, not packed: the lambda below must add to this one, not a copy
	var lookup := {}  # vertex position (eighths of a metre) -> index, so cells share their edges
	var add := func(x: float, z: float, y: float) -> int:
		var key := Vector2i(roundi(x * 8.0), roundi(z * 8.0))
		if not lookup.has(key):
			lookup[key] = points.size()
			var edge = _tile_edge_height(x, z)
			points.append(Vector3(x, y if edge == null else edge, z))
		return lookup[key]
	var sub := maxi(1, roundi(step / SECTION.GRID_STEP_M))  # points per stitched edge: one per tile grid point
	var idx := PackedInt32Array()
	for j in nz - 1:
		for i in nx - 1:
			var cx := x0 + (i + 0.5) * step
			var cz := z0 + (j + 0.5) * step
			if _section_at(cx, cz) != null:
				continue
			# corners round the cell, in the winding of the triangles: (i, j), (i+1, j), (i+1, j+1), (i, j+1)
			var corners := [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]
			var ring := PackedInt32Array()
			var stitched := false
			for e in 4:
				var c0: Vector2i = corners[e]
				var c1: Vector2i = corners[(e + 1) % 4]
				var p0 := Vector2(x0 + c0.x * step, z0 + c0.y * step)
				var p1 := Vector2(x0 + c1.x * step, z0 + c1.y * step)
				var h0: float = hs[c0.y * nx + c0.x]
				var h1: float = hs[c1.y * nx + c1.x]
				# the tile beyond this edge, if one is loaded: just outside the edge's middle
				var mid := (p0 + p1) / 2.0
				var out := mid + (mid - Vector2(cx, cz)).normalized()
				var n := sub if _section_at(out.x, out.y) != null else 1
				stitched = stitched or n > 1
				for k in n:
					var t := float(k) / n
					var p := p0.lerp(p1, t)
					ring.append(add.call(p.x, p.y, lerpf(h0, h1, t)))
			if not stitched:
				idx.append_array([ring[0], ring[1], ring[3], ring[1], ring[2], ring[3]])
				continue
			var y := 0.0
			for r in ring:
				y += points[r].y
			var centre: int = add.call(cx, cz, y / ring.size())
			for k in ring.size():
				idx.append_array([centre, ring[k], ring[(k + 1) % ring.size()]])
	var verts := PackedVector3Array(points)
	# smooth normals: each vertex the sum of its triangles' (area-weighted) normals, all facing up
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for t in range(0, idx.size(), 3):
		var a := verts[idx[t]]
		var fn := (verts[idx[t + 1]] - a).cross(verts[idx[t + 2]] - a)
		if fn.y < 0.0:
			fn = -fn
		for k in 3:
			normals[idx[t + k]] += fn
	for k in normals.size():
		normals[k] = normals[k].normalized() if normals[k].length_squared() > 0.0 else Vector3.UP
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/ground.gdshader")
	mat.set_shader_parameter("kind", 0)
	var lake_data := PackedFloat32Array()
	for lake in lakes:
		lake_data.append_array(PackedFloat32Array([lake["rect"][0], lake["rect"][1], lake["rect"][2], lake["rect"][3], lake["level"]]))
	PATCH.set_lakes(mat, lake_data)
	var mi := MeshInstance3D.new()
	mi.name = "FarTerrain"
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var body := StaticBody3D.new()  # so you can walk out onto the hills
	var shape := CollisionShape3D.new()
	var tris := ConcavePolygonShape3D.new()
	var faces := PackedVector3Array()
	for k in idx:
		faces.append(verts[k])
	tris.set_faces(faces)
	shape.shape = tris
	body.add_child(shape)
	add_child(body)


## The loaded section whose tile holds (x, z), or null.
func _section_at(x: float, z: float) -> Node3D:
	var grid := Vector2i(roundi(x / TILE_M), -roundi(z / TILE_M))
	return _sections.get(grid)


## The ground height of a loaded tile at (x, z) if that point lies on its edge, else null.
func _tile_edge_height(x: float, z: float) -> Variant:
	var half := TILE_M / 2.0
	# only the tiles round the point can have it on their edge (two, or four at a corner)
	for grid in [Vector2i(roundi((x - 0.02) / TILE_M), -roundi((z - 0.02) / TILE_M)),
			Vector2i(roundi((x + 0.02) / TILE_M), -roundi((z - 0.02) / TILE_M)),
			Vector2i(roundi((x - 0.02) / TILE_M), -roundi((z + 0.02) / TILE_M)),
			Vector2i(roundi((x + 0.02) / TILE_M), -roundi((z + 0.02) / TILE_M))]:
		var sec: Node3D = _sections.get(grid)
		if sec == null:
			continue
		var lx := x - sec.position.x
		var lz := z - sec.position.z
		if absf(lx) <= half + 0.01 and absf(lz) <= half + 0.01 				and (absf(absf(lx) - half) < 0.01 or absf(absf(lz) - half) < 0.01):
			return sec.position.y + sec.height_at(lx, lz)
	return null


## Each lake (world.json, from world.yaml terrain.lakes): a water surface over the box it floods, at its level
## (the ground hides it wherever the ground is higher), and a hidden floor wade_depth under the surface, so the
## walker can wade in but never deeper than that.
func _build_lakes(lakes: Array) -> void:
	for lake in lakes:
		var r: Array = lake["rect"]
		var level: float = lake["level"]
		var size := Vector2(r[2] - r[0], r[3] - r[1])
		var centre := Vector3((r[0] + r[2]) / 2.0, level, (r[1] + r[3]) / 2.0)
		var plane := PlaneMesh.new()
		plane.size = size
		plane.subdivide_width = int(size.x / 4.0)
		plane.subdivide_depth = int(size.y / 4.0)
		var mat := ShaderMaterial.new()
		mat.shader = WATER
		var mi := MeshInstance3D.new()
		mi.name = "Lake_%s" % lake["name"]
		mi.mesh = plane
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = centre
		add_child(mi)
		var body := StaticBody3D.new()
		body.name = "LakeFloor_%s" % lake["name"]
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(size.x, 1.0, size.y)
		shape.shape = box
		body.position = centre - Vector3(0, float(lake["wade_depth"]) + 0.5, 0)
		body.add_child(shape)
		add_child(body)


## The names of the sections within SHOTS_TILES tiles (either way) of section `name`, for screenshots; empty
## (load them all) when there is no such section.
func _shots_area(sections: Array, name: String) -> Dictionary:
	var at := Vector2i.MAX
	for entry in sections:
		if entry["name"] == name:
			at = Vector2i(int(entry["grid"][0]), int(entry["grid"][1]))
	var near := {}
	if at == Vector2i.MAX:
		return near
	for entry in sections:
		var g := Vector2i(int(entry["grid"][0]), int(entry["grid"][1]))
		if absi(g.x - at.x) <= SHOTS_TILES and absi(g.y - at.y) <= SHOTS_TILES:
			near[entry["name"]] = true
	return near


func _take_shots(section: Node3D, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var camera := Camera3D.new()
	camera.fov = 75
	add_child(camera)
	camera.make_current()
	if shots_glow:
		var glow := GLOW.new()
		camera.add_child(glow)
		glow.light_now()
	var path: Path3D = section.walk_path()
	var length := path.curve.get_baked_length()
	# from above the middle of the walk, so a section high on a hill is seen from over it, not from inside the hill
	var middle := section.global_position
	middle.y = path.to_global(path.curve.sample_baked(length * 0.5)).y
	camera.position = middle + Vector3(30, 38, 34)
	camera.look_at(middle)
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
	if shots_look != Vector2.INF:
		await _look_shots(section, path, camera, dir)
	print("world: shots done %d ms after the engine started (%d frames drawn)" % [Time.get_ticks_usec() / 1000,
			Engine.get_frames_drawn()])
	get_tree().quit()


## --look: the spot from eye height on the way to it from the nearest walk path point (6-14 m off), and from
## higher and further back, so an event or a prop placed there is seen as a walker and as a passer-by would.
func _look_shots(section: Node3D, path: Path3D, camera: Camera3D, dir: String) -> void:
	var x := shots_look.x
	var z := shots_look.y
	var target: Vector3 = section.to_global(Vector3(x, section.height_at(x, z), z))
	var near: Vector3 = path.to_global(path.curve.get_closest_point(path.to_local(target)))
	var flat := Vector3(near.x - target.x, 0.0, near.z - target.z)
	if flat.length() < 1.0:
		flat = Vector3(0, 0, 1)
	var dist := clampf(flat.length(), 6.0, 14.0)
	var ways := [[dist, 1.7, "08_look"], [dist + 16.0, 16.0, "09_look_high"]]  # the high one over the treetops
	for w in ways:
		var at: Vector3 = target + flat.normalized() * float(w[0])
		var lx := at.x - section.global_position.x
		var lz := at.z - section.global_position.z
		at.y = section.to_global(Vector3(lx, section.height_at(lx, lz), lz)).y + float(w[1])
		camera.position = at
		camera.look_at(target + Vector3(0, 1.2, 0))
		await _frames(90)  # fires, smoke and motes get going
		await _save(dir, String(w[2]))


## Walk a camera along the path at a brisk pace (vsync off) and record, per frame: frame time, the CPU
## and GPU render times, and what was drawn. Writes a JSON summary to `file` and quits.
func _bench(section: Node3D, file: String, build_ms: float) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var camera := Camera3D.new()
	camera.fov = 75
	add_child(camera)
	camera.make_current()
	var path: Path3D = section.walk_path()
	var length := path.curve.get_baked_length()
	camera.position = path.to_global(path.curve.sample_baked(0.0)) + Vector3(0, 1.7, 0)
	# startup: the engine and the world scene loaded (ticks run from launch), and the first frame drawn
	await get_tree().process_frame
	var first_frame_ms := Time.get_ticks_msec()
	await _frames(150)  # shaders compiled, SDFGI settled
	var speed := 3.0
	var frame_ms: Array[float] = []
	var cpu_ms: Array[float] = []
	var gpu_ms: Array[float] = []
	var calls: Array[float] = []
	var tris: Array[float] = []
	var objects: Array[float] = []
	var at := 0.0
	var last := Time.get_ticks_usec()
	while at < length:
		var p := path.to_global(path.curve.sample_baked(at))
		var ahead := path.to_global(path.curve.sample_baked(minf(length, at + 4.0)))
		camera.position = p + Vector3(0, 1.7, 0)
		if ahead.distance_to(p) > 0.1:
			camera.look_at(ahead + Vector3(0, 1.6, 0))
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - last) / 1000.0
		last = now
		at += speed * minf(dt, 50.0) / 1000.0
		frame_ms.append(dt)
		cpu_ms.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		tris.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		objects.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var props := section.get_node("Props").get_child_count() if section.has_node("Props") else 0
	var out := {"section": section.section_name, "props": props, "frames": frame_ms.size(),
			"sections": _sections.size(), "build_ms": snappedf(build_ms, 0.1), "first_frame_ms": first_frame_ms,
			"resolution": [get_viewport().size.x, get_viewport().size.y],
			"gpu": RenderingServer.get_video_adapter_name(),
			"frame_ms": _stats(frame_ms), "cpu_ms": _stats(cpu_ms), "gpu_ms": _stats(gpu_ms),
			"draw_calls": _stats(calls), "triangles": _stats(tris), "objects": _stats(objects),
			"video_mem_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 1)}
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  "))
	f.close()
	print("BENCH %s" % file)
	get_tree().quit()


static func _stats(values: Array[float]) -> Dictionary:
	var sorted := values.duplicate()
	sorted.sort()
	var total := 0.0
	for v in values:
		total += v
	var n := maxi(sorted.size(), 1)
	return {"avg": snappedf(total / n, 0.01), "p95": snappedf(sorted[mini(int(n * 0.95), n - 1)], 0.01),
			"max": snappedf(sorted[n - 1], 0.01)}


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _save(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var file := dir.path_join(name + ".png")
	var err := get_viewport().get_texture().get_image().save_png(file)
	print("SHOT %s %s" % [file, "ok" if err == OK else "error %d" % err])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F \
			and _walker != null:
		for c in get_children():
			if c.get_script() == PICKER:
				c.open()
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_G:
		_wind = (_wind + 1) % WINDS.size()
		print("world: the wind %s" % ["follows the weather", "a breeze", "blustery", "still"][_wind])
		_set_light()  # sets the wind, which blows the mist away
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		_turn_weather(WEATHER.ORDER[(WEATHER.ORDER.find(weather) + 1) % WEATHER.ORDER.size()])
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_Y:
		var p := season()
		season_offset += floorf(p) + 1.2 - p  # a little way into the next season
		_save_calendar()
		print("world: %s, %s" % [clock(), SEASONS.label(season())])
		_set_light()
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_N:
		var from := _hurry_to if _hurry_to >= 0.0 else hour
		_hurry_to = _next_part(from)
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_T:
		clock_runs = not clock_runs
		print("world: the clock %s at %s" % ["runs" if clock_runs else "stops", clock()])


func _process(delta: float) -> void:
	_watch_sections(delta)
	var was_h := hour
	var was_hurrying := _hurry_to >= 0.0 or clock_runs or _wait_dry
	if _wait_dry:
		_wait_rain_on(delta)
	elif _hurry_to >= 0.0:
		var left := fposmod(_hurry_to - hour, 24.0)
		if HURRY_H * delta >= left:
			hour = _hurry_to
			_hurry_to = -1.0
			print("world: %s" % clock())
		else:
			hour = fposmod(hour + HURRY_H * delta, 24.0)
	elif clock_runs:
		var pace := NIGHT_PACE if DAYLIGHT.light(hour)["sun"] <= 0.0 else 1.0
		hour = fposmod(hour + delta / HOUR_S * pace, 24.0)
	if was_hurrying and hour < was_h - 12.0:  # past midnight
		day += 1
		_save_calendar()
	if _wx_t < 1.0:
		_wx_t = minf(_wx_t + delta / WEATHER.BLEND_S * (WAIT_BLEND if _fast_blend else 1.0), 1.0)
		_fast_blend = _fast_blend and _wx_t < 1.0
	elif weather_drifts:
		_wx_left_h -= fposmod(hour - was_h, 24.0)
		if _wx_left_h <= 0.0:
			_turn_weather(WEATHER.next(weather, hour, _wx_rng))
	if absf(wrapf(hour - _lit_h, -12.0, 12.0)) >= RELIGHT_H or absf(_wx_t - _wx_lit) >= 0.02 			or (_wx_t >= 1.0 and _wx_lit < 1.0):
		_set_light()
	var wet_to: float = weather_now()["wet"] * (1.0 - 0.75 * snowing())  # snow lies rather than soaks
	wet = wet_to if wet_to >= wet else move_toward(wet, wet_to, fposmod(hour - was_h, 24.0) / DRY_H)
	if absf(wet - _wet_set) > 0.005 or (wet != _wet_set and (wet == 0.0 or wet == wet_to)):
		_wet_set = wet
		RenderingServer.global_shader_parameter_set("wetness", wet)
	if _wind_now != _wind_to and _wind_to >= 0.0:  # eased, so the plants never jump
		_wind_now = move_toward(_wind_now, _wind_to, WIND_EASE * delta)
	if absf(_wind_now * wind_gust - _wind_shown) > 0.01:
		_wind_shown = _wind_now * wind_gust
		RenderingServer.global_shader_parameter_set("wind_strength", _wind_shown)
	_cloud_drift += WIND_DIR * CLOUD_SPEED * (0.4 + _wind_now) * delta
	_cloud_wait -= delta
	if _cloud_wait <= 0.0:  # 20 times a second is smooth enough for something so slow
		_cloud_wait = CLOUD_EVERY_S
		_sky_mat.set_shader_parameter("cloud_drift", _cloud_drift)
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		_rain.global_position = camera.global_position + Vector3(0, 8.0, 0)
		if _leaves.emitting:
			_leaves.global_position = camera.global_position + Vector3(0, 6.0, 0)
		if _mist != null:
			_mist.global_position = Vector3(camera.global_position.x, _mist.global_position.y, camera.global_position.z)
		if _haze != null:
			_haze.global_position = camera.global_position + Vector3(0.0, HAZE_BOX.y * 0.25, 0.0)
			_update_volumetric()


## Under shelter in the rain (interactions.gd, shelter.gd): sit it out. The clock hurries on (as N does) till the
## weather turns from rain, and then the rain passes quickly; getting up stops it. With the weather fixed
## (--weather, R) it clears after WAIT_MAX_H.
func wait_out_rain() -> void:
	_wait_dry = true
	_wait_dry_h = 0.0
	_hurry_to = -1.0
	print("world: %s, waiting out the %s" % [clock(), weather_name()])


func _wait_rain_on(delta: float) -> void:
	var step := HURRY_H * delta
	hour = fposmod(hour + step, 24.0)
	_wait_dry_h += step
	var seated: bool = _walker != null and _walker.seated
	if weather != "rain" or not seated:
		_wait_dry = false
		_fast_blend = weather != "rain"
		print("world: %s, %s" % [clock(), "the rain passes" if weather != "rain" else "up again"])
	elif _wait_dry_h >= WAIT_MAX_H:
		_turn_weather("overcast")


## Begin turning to the weather `to`, which lasts weather.gd spell_h() once it has come.
func _turn_weather(to: String) -> void:
	_wx_from = weather_now()
	weather_was = weather
	weather = to
	_wx_t = 0.0
	_wx_left_h = WEATHER.spell_h(to, hour, _wx_rng)
	print("world: %s, the weather turns %s" % [clock(), weather])


## The weather as it is now (weather.gd factors), part way to `weather` while it changes.
func weather_now() -> Dictionary:
	return WEATHER.blend(_wx_from, WEATHER.STATES[weather], smoothstep(0.0, 1.0, _wx_t))


## How far the weather has turned from weather_was to weather (0-1; 1 once it has come).
func weather_turned() -> float:
	return _wx_t


## Where the year is now (seasons.gd position: 0 the first day of spring .. 4).
func season() -> float:
	return SEASONS.position(day, hour, season_offset)


## How much of any rain falls as snow now, 0-1 (seasons.gd "cold").
func snowing() -> float:
	if season_now.is_empty():
		return 0.0
	return smoothstep(0.35, 0.65, season_now["cold"])


## The weather `w` (weather.gd ORDER; `weather` if not given) as it is called now: rain is "snow" in the cold.
func weather_name(w := "") -> String:
	if w == "":
		w = weather
	return "snow" if w == "rain" and snowing() > 0.5 else w


## The season's shader globals for now (seasons.gd at), and the day's length and the sun's path (daylight.gd
## set_season). The frost thaws as the sun climbs, less of it in the deep cold; falling snow adds to what lies.
func _set_season(w: Dictionary) -> void:
	var p := season()
	season_now = SEASONS.at(p)
	season_now["p"] = p
	season_now["life"] = SEASONS.life(p)  # who is about (the wildlife and the birdsong read it)
	DAYLIGHT.set_season(p)
	var high := DAYLIGHT.sun_elevation(hour) / maxf(DAYLIGHT.high_deg, 1.0)
	var thaw := FROST_THAW * smoothstep(0.0, 0.8, high) * (1.0 - 0.6 * float(season_now["cold"]))
	var frost: float = season_now["frost"] * (1.0 - thaw)
	var snow := clampf(float(season_now["snow"]) + snowing() * float(w["rain"]) * 0.35, 0.0, 1.0)
	season_now["frost_now"] = frost
	season_now["snow_now"] = snow
	for k in ["spring", "autumn", "bare", "dry"]:
		RenderingServer.global_shader_parameter_set("season_" + k, season_now[k])
	RenderingServer.global_shader_parameter_set("snow_cover", snow)
	RenderingServer.global_shader_parameter_set("frost", frost)
	RenderingServer.global_shader_parameter_set("ice", season_now["ice"])


## The day and the season a walk goes on from (CALENDAR), as the last walk left them.
func _load_calendar() -> void:
	if not FileAccess.file_exists(CALENDAR):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CALENDAR))
	if data is Dictionary:
		day = maxi(1, int(data.get("day", 1)))
		season_offset = float(data.get("offset", 0.0))


func _save_calendar() -> void:
	if _season_fixed or trial:
		return
	var f := FileAccess.open(CALENDAR, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"day": day, "offset": season_offset}))


## Whether G has set the wind (rather than the weather and the time of day).
func wind_is_set() -> bool:
	return WINDS[_wind] >= 0.0


## A section's name as it is written: its world.yaml title, else the id capitalised ("mill_road" -> "Mill Road").
static func title_of(name: String) -> String:
	return titles.get(name, name.capitalize())


## The loaded section whose tile holds the world point (x, z), or null.
func section_at(x: float, z: float) -> Node3D:
	return _section_at(x, z)


## How hard the wind blows (wind_strength: 0 still, 1 a breeze, 2 blustery): G's setting, or else what the
## weather and the time of day bring (weather.gd apply "wind", from the light `l`; the light now if not given).
func wind_now(l: Dictionary = {}) -> float:
	if WINDS[_wind] >= 0.0:
		return WINDS[_wind]
	if l.is_empty():
		return _wind_now
	return l["wind"]


## The time of day as on a clock, e.g. "14:40".
func clock() -> String:
	var minutes := int(hour * 60.0) % 1440
	return "%02d:%02d" % [minutes / 60, minutes % 60]


func _next_part(after: float) -> float:
	var today: Array = PARTS_H.map(func(h: float) -> float: return DAYLIGHT.clock_hour(h))
	today.sort()
	for h: float in today:
		if h > after + 0.01:
			return h
	return today[0]


## The sun and moon, sky, shade and haze for the time of day (daylight.gd). A light that is out is hidden,
## so its shadows cost nothing.
func _set_light() -> void:
	_lit_h = hour
	_wx_lit = _wx_t
	var w := weather_now()
	_set_season(w)
	var age := DAYLIGHT.moon_age(day, hour)
	var l := _environment_light(WEATHER.apply(DAYLIGHT.light(hour, age), w))
	var sun_dir: Vector3 = l["sun_dir"]
	var moon_dir: Vector3 = l["moon_dir"]
	_sun.basis = Basis.looking_at(-sun_dir, Vector3.UP)  # a directional light shines along its -z
	_sun.light_energy = l["sun"]
	_sun.light_color = l["sun_color"]
	_sun.visible = l["sun"] > 0.001
	# for shaders that fake light through thin things seen against the sun (foliage.gdshader)
	RenderingServer.global_shader_parameter_set("sun_direction", sun_dir)
	var sc: Color = l["sun_color"]
	RenderingServer.global_shader_parameter_set("sun_light", Vector3(sc.r, sc.g, sc.b) * float(l["sun"]))
	_moon.basis = Basis.looking_at(-moon_dir, Vector3.UP)
	_moon.light_energy = l["moon"]
	_moon.visible = l["moon"] > 0.001
	_sky_mat.set_shader_parameter("moon_dir", moon_dir)
	_sky_mat.set_shader_parameter("moon_light", Vector3(DAYLIGHT.MOON_COLOR.r, DAYLIGHT.MOON_COLOR.g,
			DAYLIGHT.MOON_COLOR.b) * l["moon"])
	# the disc as bright as a full moon's would be, lit in its phase's shape (dark at a new moon)
	_sky_mat.set_shader_parameter("moon_disc_light", Vector3(DAYLIGHT.MOON_COLOR.r, DAYLIGHT.MOON_COLOR.g,
			DAYLIGHT.MOON_COLOR.b) * float(l["moon_disc"]) * float(w["moon"]) * 1.4)
	_sky_mat.set_shader_parameter("moon_age", age)
	_env.background_energy_multiplier = l["sky"]
	_env.ambient_light_energy = l["ambient"]
	_env.fog_light_color = l["fog"]
	_env.fog_light_energy = l["fog_energy"]
	_env.fog_density = l["haze"]
	_env.fog_height_density = l["mist"]
	_sky_mat.set_shader_parameter("zenith_color", l["zenith"])
	_sky_mat.set_shader_parameter("horizon_color", l["horizon"])
	_sky_mat.set_shader_parameter("cloud_lit", l["cloud_lit"])
	_sky_mat.set_shader_parameter("cloud_shade", l["cloud_shade"])
	_sky_mat.set_shader_parameter("stars", l["stars"])
	_sky_mat.set_shader_parameter("sky_energy", l["sky"])
	_sky_mat.set_shader_parameter("cloud_cover", l["cloud_cover"])
	_env.fog_sky_affect = l["veil"]
	if _wet_set < 0.0 or not clock_runs:  # at the start (and in screenshots) as wet as the weather is
		wet = w["wet"] * (1.0 - 0.75 * snowing())
		_wet_set = wet
		RenderingServer.global_shader_parameter_set("wetness", wet)
	var snow := snowing()
	RenderingServer.global_shader_parameter_set("rain_amount", w["rain"] * (1.0 - snow))
	if (snow > 0.5) != _snow_mode:
		_rain_as_snow(snow > 0.5)
	_rain.amount_ratio = w["rain"] * (0.6 if _snow_mode else 1.0)
	if _snow_mode:  # flakes lit by the whole sky round them, not only from above: they show white against it
		_rain_mat.emission_energy_multiplier = 0.6 * float(l["sky"])
	_rain.emitting = w["rain"] > 0.01
	leaf_fall = season_now["falling"] * (0.35 + 0.65 * clampf(wind_now(l) / 2.0, 0.0, 1.0))
	if _wind_to < 0.0:
		_wind_now = wind_now(l)
		_wind_shown = _wind_now * wind_gust
		RenderingServer.global_shader_parameter_set("wind_strength", _wind_shown)
	_wind_to = wind_now(l)
	var mist: float = l["lowmist"] * maxf(0.0, 1.0 - MIST_WIND * _wind_to)
	_mist_on = _mist != null and mist > 0.01
	_haze_amount = clampf(float(l["sun"]) / HAZE_SUN, 0.0, 1.0)
	if _haze != null:
		_haze_mat.set_shader_parameter("amount", _haze_amount)
	_update_volumetric()
	if _mist != null:
		_mist_mat.set_shader_parameter("amount", mist)
		_mist.visible = mist > 0.01


## The low mist (mist.gdshader): a fog volume that goes round with the camera, and the map of the ground it
## lies on, a height every MIST_STEP_M over the loaded tiles and MIST_MARGIN_M round them (the hills beyond
## from world.json's far_terrain; over a lake, its water).
func _build_mist(far: Dictionary, lakes: Array) -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for grid in _sections:
		var c := Vector2(_sections[grid].position.x, _sections[grid].position.z)
		lo = lo.min(c - Vector2.ONE * TILE_M / 2.0)
		hi = hi.max(c + Vector2.ONE * TILE_M / 2.0)
	lo -= Vector2.ONE * MIST_MARGIN_M
	hi += Vector2.ONE * MIST_MARGIN_M
	var n := Vector2i(((hi - lo) / MIST_STEP_M).ceil())
	var data := PackedFloat32Array()
	data.resize(n.x * n.y)
	var bottom := INF
	for j in n.y:
		for i in n.x:
			var x := lo.x + (i + 0.5) * MIST_STEP_M
			var z := lo.y + (j + 0.5) * MIST_STEP_M
			var sec := _section_at(x, z)
			var h: float = sec.position.y + sec.height_at(x - sec.position.x, z - sec.position.z) if sec != null 					else _far_height(far, x, z)
			for lake in lakes:
				var r: Array = lake["rect"]
				if x >= r[0] and x <= r[2] and z >= r[1] and z <= r[3]:
					h = maxf(h, lake["level"])
			data[j * n.x + i] = h
			bottom = minf(bottom, h)
	var img := Image.create_from_data(n.x, n.y, false, Image.FORMAT_RF, data.to_byte_array())
	img.generate_mipmaps()
	_mist_mat = ShaderMaterial.new()
	_mist_mat.shader = MIST
	_mist_mat.set_shader_parameter("ground", ImageTexture.create_from_image(img))
	_mist_mat.set_shader_parameter("ground_rect", Vector4(lo.x, lo.y, n.x * MIST_STEP_M, n.y * MIST_STEP_M))
	_mist = FogVolume.new()
	_mist.name = "Mist"
	_mist.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	_mist.size = MIST_BOX
	_mist.material = _mist_mat
	_mist.position.y = maxf(bottom, -4.0) + MIST_BOX.y / 2.0 - 1.0
	add_child(_mist)
	_build_haze()


## The woods' haze (woods_haze.gdshader): a fog volume round the camera that the sun, cut by the canopy's
## shadows, lights in shafts; and its map of which tiles are woods (a section whose theme names woods).
func _build_haze() -> void:
	if _sections.is_empty():
		return
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := -lo
	for grid in _sections:
		lo = Vector2i(mini(lo.x, grid.x), mini(lo.y, grid.y))
		hi = Vector2i(maxi(hi.x, grid.x), maxi(hi.y, grid.y))
	var n := hi - lo + Vector2i.ONE
	_woods_img = Image.create(n.x, n.y, false, Image.FORMAT_RF)
	for grid in _sections:
		var wood := 1.0 if String(_sections[grid].theme).contains("woods") else 0.0
		_woods_img.set_pixel(grid.x - lo.x, hi.y - grid.y, Color(wood, 0.0, 0.0))  # image rows run south
	_woods_rect = Vector4(lo.x * TILE_M - TILE_M / 2.0, -hi.y * TILE_M - TILE_M / 2.0, n.x * TILE_M, n.y * TILE_M)
	_haze_mat = ShaderMaterial.new()
	_haze_mat.shader = WOODS_HAZE
	_haze_mat.set_shader_parameter("woods", ImageTexture.create_from_image(_woods_img))
	_haze_mat.set_shader_parameter("woods_rect", _woods_rect)
	_haze_mat.set_shader_parameter("ground", _mist_mat.get_shader_parameter("ground"))
	_haze_mat.set_shader_parameter("ground_rect", _mist_mat.get_shader_parameter("ground_rect"))
	_haze_mat.set_shader_parameter("amount", _haze_amount)
	_haze = FogVolume.new()
	_haze.name = "WoodsHaze"
	_haze.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	_haze.size = HAZE_BOX
	_haze.material = _haze_mat
	add_child(_haze)


## How much of a wood is round (x, z): the woods map, blended between tile centres; 0 off the map.
func _woods_at(x: float, z: float) -> float:
	if _woods_img == null:
		return 0.0
	var u := (x - _woods_rect.x) / TILE_M - 0.5
	var v := (z - _woods_rect.y) / TILE_M - 0.5
	var i := floori(u)
	var j := floori(v)
	var fu := u - i
	var fv := v - j
	var w := _woods_img.get_width()
	var h := _woods_img.get_height()
	var at := func(a: int, b: int) -> float:
		return _woods_img.get_pixel(clampi(a, 0, w - 1), clampi(b, 0, h - 1)).r
	return lerpf(lerpf(at.call(i, j), at.call(i + 1, j), fu), lerpf(at.call(i, j + 1), at.call(i + 1, j + 1), fu), fv)


## Volumetric fog costs its time only while something uses it: the low mist, or the woods' haze by day
## with a wood within reach of the camera.
func _update_volumetric() -> void:
	var camera := get_viewport().get_camera_3d()
	var woods := 0.0
	if camera != null and _haze_amount > 0.01:
		woods = _woods_at(camera.global_position.x, camera.global_position.z)
	var haze_on := _haze != null and _haze_amount > 0.01 and woods > 0.02
	if _haze != null:
		_haze.visible = haze_on
	_env.volumetric_fog_enabled = _mist_on or haze_on
	# the mist is lit by the sky in the shade too; the haze mostly by the sun, or the shafts drown in it
	_env.volumetric_fog_ambient_inject = 0.7 if _mist_on else HAZE_AMBIENT


## The height of world.json's far_terrain at (x, z), between its grid points; 0 without one.
static func _far_height(far: Dictionary, x: float, z: float) -> float:
	if far.is_empty():
		return 0.0
	var step: float = far["step"]
	var nx := int(far["count"][0])
	var nz := int(far["count"][1])
	var hs: Array = far["heights"]
	var fx := clampf((x - far["origin"][0]) / step, 0.0, nx - 1.001)
	var fz := clampf((z - far["origin"][1]) / step, 0.0, nz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var a: float = lerpf(hs[j * nx + i], hs[j * nx + i + 1], tx)
	var b: float = lerpf(hs[(j + 1) * nx + i], hs[(j + 1) * nx + i + 1], tx)
	return lerpf(a, b, tz)


## Rain: drops falling in a box round the camera (moved with it in _process), as many as weather "rain" asks.
## The rain falls as snow (`on`) or as rain: slow, drifting white flakes or fast slanting drops.
func _rain_as_snow(on: bool) -> void:
	_snow_mode = on
	var mat := _rain.process_material as ParticleProcessMaterial
	var quad := _rain.draw_pass_1 as QuadMesh
	mat.direction = Vector3(0.3, -1.0, 0.2) if on else Vector3(0.08, -1.0, 0.05)
	mat.spread = 20.0 if on else 2.0
	mat.initial_velocity_min = 0.9 if on else 9.0
	mat.initial_velocity_max = 1.4 if on else 11.0
	mat.turbulence_enabled = on
	quad.size = Vector2(0.04, 0.04) if on else Vector2(0.012, 0.42)
	_rain_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED if on else BaseMaterial3D.BILLBOARD_FIXED_Y
	_rain_mat.albedo_color = Color(0.96, 0.97, 1.0, 0.9) if on else Color(0.8, 0.84, 0.9, 0.3)
	_rain_mat.albedo_texture = _soft_dot() if on else null
	_rain_mat.emission_enabled = on
	_rain_mat.emission = Color(0.85, 0.88, 0.95)
	_rain.lifetime = 10.0 if on else 1.8
	_rain.preprocess = _rain.lifetime
	_rain.restart()


## A round spot, soft at the edge: a snowflake or a leaf far off.
func _soft_dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.55, Color(1, 1, 1, 0.9))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 32
	t.height = 32
	return t


## Leaves coming down in autumn round the camera (seasons.gd "falling", more in a wind): each its own gold,
## orange, red or brown, drifting with the wind and fluttering as it falls.
func _build_leaves() -> void:
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(LEAF_BOX_M, 5.0, LEAF_BOX_M)
	mat.direction = Vector3(WIND_DIR.x, -0.6, WIND_DIR.y)
	mat.spread = 35.0
	mat.initial_velocity_min = 0.4
	mat.initial_velocity_max = 1.1
	mat.gravity = Vector3(WIND_DIR.x * 0.3, -0.9, WIND_DIR.y * 0.3)
	mat.damping_min = 0.6
	mat.damping_max = 1.2
	mat.turbulence_enabled = true
	mat.turbulence_noise_strength = 2.0
	mat.turbulence_noise_scale = 3.0
	mat.turbulence_influence_min = 0.08
	mat.turbulence_influence_max = 0.25
	mat.angle_min = -180.0
	mat.angle_max = 180.0
	mat.angular_velocity_min = -220.0
	mat.angular_velocity_max = 220.0
	mat.scale_min = 0.7
	mat.scale_max = 1.3
	var colours := Gradient.new()
	colours.set_color(0, Color(0.80, 0.55, 0.12))
	colours.set_color(1, Color(0.36, 0.22, 0.10))
	colours.add_point(0.3, Color(0.85, 0.40, 0.08))
	colours.add_point(0.6, Color(0.62, 0.16, 0.06))
	var ramp := GradientTexture1D.new()
	ramp.gradient = colours
	mat.color_initial_ramp = ramp
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.06, 0.04)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _soft_dot()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf.material = m
	_leaves = GPUParticles3D.new()
	_leaves.amount = LEAVES
	_leaves.lifetime = 9.0
	_leaves.preprocess = 9.0
	_leaves.local_coords = false
	_leaves.process_material = mat
	_leaves.draw_pass_1 = leaf
	_leaves.visibility_aabb = AABB(Vector3(-25, -25, -25), Vector3(50, 50, 50))
	_leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_leaves.emitting = false
	add_child(_leaves)


func _build_rain() -> void:
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(RAIN_BOX_M, 6.0, RAIN_BOX_M)
	mat.direction = Vector3(0.08, -1.0, 0.05)  # a little slant
	mat.spread = 2.0
	mat.initial_velocity_min = 9.0
	mat.initial_velocity_max = 11.0
	mat.gravity = Vector3.ZERO  # falling at their full speed already
	mat.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT  # kept off under shelter (shelter.gd)
	var drop := QuadMesh.new()
	drop.size = Vector2(0.012, 0.42)
	_rain_mat = StandardMaterial3D.new()
	_rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX  # lit by the sky and the lamps, cheaply
	_rain_mat.albedo_color = Color(0.8, 0.84, 0.9, 0.3)
	_rain_mat.roughness = 0.3
	_rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rain_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_rain_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	drop.material = _rain_mat
	_rain = GPUParticles3D.new()
	_rain.amount = RAIN_DROPS
	_rain.lifetime = 1.8
	_rain.preprocess = 1.8  # already raining when it starts (and in screenshots)
	_rain.local_coords = false  # the drops fall where they are, not dragged along by the camera
	_rain.process_material = mat
	_rain.draw_pass_1 = drop
	_rain.visibility_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 60, 60))
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.emitting = false
	add_child(_rain)
