extends RefCounted
## The world's sound files, read straight from res://sounds/ (written by `ag sounds`, assetgarden/sounds.py:
## synthesized, or a recording you supplied as sounds/<id>.ogg or .wav, or several takes of it). They are not imported by Godot (the
## folder has a .gdignore): loading them at run time means a new or replaced sound needs no editor import.

const DIR := "res://sounds/"
const ONE_SHOTS := ["sheep", "cow", "owl", "geese", "redwing", "bell", "anvil", "dog", "rooster", "thunder_near", "thunder_far", "plop", "reel"]  # played now and then; every other sound loops, but footsteps (step_*)
const STEP_SLOT_S := 0.6  # a footstep file holds one step every this many seconds (sounds.py STEP_SLOT_S)

static var _cache := {}


## The sound `id`, looping unless it is a one-shot, or null if there is no file for it (yet). With several
## takes (<id>_1, <id>_2, ...): a one-shot plays a different take each time (never the same twice running);
## a loop is one take, picked at random for each call, so each place plays its own.
static func stream(id: String) -> AudioStream:
	var all := takes(id)
	if all.is_empty():
		return null
	if all.size() == 1:
		return all[0]
	if not ONE_SHOTS.has(id):
		return all[randi() % all.size()]
	var key := id + ":takes"
	if not _cache.has(key):
		var pick := AudioStreamRandomizer.new()
		pick.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
		pick.random_pitch = 1.0  # the callers vary the pitch themselves
		pick.random_volume_offset_db = 0.0
		for t in all:
			pick.add_stream(-1, t)
		_cache[key] = pick
	return _cache[key]


## Every take of `id`: its file <id>.ogg / .wav, or <id>_1, <id>_2, ... (sounds.py copies them so). Empty if none.
static func takes(id: String) -> Array[AudioStream]:
	if _cache.has(id):
		return _cache[id]
	var out: Array[AudioStream] = []
	var loop := not ONE_SHOTS.has(id) and not id.begins_with("step_")
	var one := _load(DIR + id, loop)
	if one != null:
		out.append(one)
	else:
		var n := 1
		while true:
			var t := _load(DIR + id + "_" + str(n), loop)
			if t == null:
				break
			out.append(t)
			n += 1
	_cache[id] = out
	return out


static func _load(path: String, loop: bool) -> AudioStream:
	if FileAccess.file_exists(path + ".ogg"):
		var ogg := AudioStreamOggVorbis.load_from_file(path + ".ogg")
		if ogg != null:
			ogg.loop = loop
		return ogg
	if FileAccess.file_exists(path + ".wav"):
		var wav := AudioStreamWAV.load_from_file(path + ".wav")
		if wav != null and loop:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
		return wav
	return null


## A footstep file (each take of it) cut into its steps (one per STEP_SLOT_S), played one at a time with a little variety in
## pitch and level. A 16-bit WAV is cut up; any other file plays whole as a single step. Null if no file.
static func variants(id: String) -> AudioStreamRandomizer:
	var key := id + ":variants"
	if _cache.has(key):
		return _cache[key]
	var out: AudioStreamRandomizer = null
	for src in takes(id):
		if out == null:
			out = AudioStreamRandomizer.new()
			out.random_pitch = 1.08
			out.random_volume_offset_db = 2.0
		var wav := src as AudioStreamWAV
		if wav != null and wav.format == AudioStreamWAV.FORMAT_16_BITS:
			var frame := 4 if wav.stereo else 2
			var slot := roundi(STEP_SLOT_S * wav.mix_rate) * frame
			var data := wav.data
			for at in range(0, data.size() - frame, slot):
				var part := AudioStreamWAV.new()
				part.format = wav.format
				part.mix_rate = wav.mix_rate
				part.stereo = wav.stereo
				part.data = data.slice(at, mini(at + slot, data.size()))
				out.add_stream(-1, part)
		else:
			out.add_stream(-1, src)
	_cache[key] = out
	return out
