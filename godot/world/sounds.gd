extends RefCounted
## The world's sound files, read straight from res://sounds/ (written by `ag sounds`, assetgarden/sounds.py:
## synthesized, or a recording you supplied as sounds/<id>.ogg or .wav). They are not imported by Godot (the
## folder has a .gdignore): loading them at run time means a new or replaced sound needs no editor import.

const DIR := "res://sounds/"
const ONE_SHOTS := ["sheep", "cow"]  # played now and then; every other sound loops

static var _cache := {}


## The sound `id`, looping unless it is a one-shot, or null if there is no file for it (yet).
static func stream(id: String) -> AudioStream:
	if _cache.has(id):
		return _cache[id]
	var s: AudioStream = null
	var loop := not ONE_SHOTS.has(id)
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
