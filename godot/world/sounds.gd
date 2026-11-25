extends RefCounted
## The world's sound files, read straight from res://sounds/ (written by `ag sounds`, assetgarden/sounds.py:
## synthesized, or a recording you supplied as sounds/<id>.ogg or .wav). They are not imported by Godot (the
## folder has a .gdignore): loading them at run time means a new or replaced sound needs no editor import.

const DIR := "res://sounds/"
const ONE_SHOTS := ["sheep", "cow", "owl"]  # played now and then; every other sound loops, but footsteps (step_*)
const STEP_SLOT_S := 0.6  # a footstep file holds one step every this many seconds (sounds.py STEP_SLOT_S)

static var _cache := {}


## The sound `id`, looping unless it is a one-shot, or null if there is no file for it (yet).
static func stream(id: String) -> AudioStream:
	if _cache.has(id):
		return _cache[id]
	var s: AudioStream = null
	var loop := not ONE_SHOTS.has(id) and not id.begins_with("step_")
	if FileAccess.file_exists(DIR + id + ".ogg"):
		var ogg := AudioStreamOggVorbis.load_from_file(DIR + id + ".ogg")
		if ogg != null:
			ogg.loop = loop
		s = ogg
	elif FileAccess.file_exists(DIR + id + ".wav"):
		var wav := AudioStreamWAV.load_from_file(DIR + id + ".wav")
		if wav != null and loop:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
		s = wav
	_cache[id] = s
	return s


## A footstep file cut into its steps (one per STEP_SLOT_S), played one at a time with a little variety in
## pitch and level. A 16-bit WAV is cut up; any other file plays whole as a single step. Null if no file.
static func variants(id: String) -> AudioStreamRandomizer:
	var key := id + ":variants"
	if _cache.has(key):
		return _cache[key]
	var src := stream(id)
	var out: AudioStreamRandomizer = null
	if src != null:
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
