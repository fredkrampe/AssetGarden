extends RefCounted
## The time of day: where the sun and the moon are at a given hour, and how the light, the sky, the haze and
## the wildlife change through a summer's day. world.gd runs the clock and applies light(); ambience.gd
## follows sound(). Both are keyframes by hour, blended in between; the day wraps round at 24.
##
## The keys are a midsummer's day's. Other times of the year (seasons.gd) have shorter days and a lower sun:
## world.gd calls set_season(), and every hour given here is first turned into the hour of a midsummer's day
## that looks the same (solar: today's sunrise to SUNRISE_H, sunset to SUNSET_H, the night stretched between).
##
## The sun rises in the north-east at SUNRISE_H, is SUN_HIGH_DEG up in the south at midday and sets in the
## north-west at SUNSET_H. From dusk to first light a faint, cool light comes from MOON (at twilight it stands
## for the glow of the sky, so the land is not left black under a bright sky), and at night stars come out.
##
## The moon waxes and wanes over MOON_DAYS days (moon_age: full on the first night of the first walk; world.gd
## keeps the day from walk to walk). Its phase changes the night (NEW_MOON, FULL_MOON, as the night keys hold it):
## under a full moon the land is pale and you can find your way; under a new moon it is near black but for lamps,
## windows and the stars, which shine brighter.

const SUNRISE_H := 5.0
const SUNSET_H := 20.0
const SUN_HIGH_DEG := 42.0
const SUN_SWING_DEG := 16.0  # the sun's bearing moves this far per hour (at midsummer)
const NIGHT_LOW_DEG := 21.0  # how far below the horizon the sun is at midnight
const MOON := Vector2(160.0, 40.0)  # bearing from north (degrees, clockwise) and height of the moonlight
const MOON_COLOR := Color(0.62, 0.70, 0.95)
const MOON_DAYS := 8.0
## How the night keys are changed at a new moon and at a full one (multipliers; in between they blend by how
## much of the moon is lit). Half a moon leaves them about as they are.
const NEW_MOON := {"moon": 0.0, "ambient": 0.4, "fog_energy": 0.35, "sky": 0.7, "stars": 1.35}
const FULL_MOON := {"moon": 2.4, "ambient": 1.6, "fog_energy": 2.0, "sky": 1.6, "stars": 0.55}
const PHASES := ["new moon", "waxing crescent", "first quarter", "waxing gibbous", "full moon", "waning gibbous",
		"last quarter", "waning crescent"]
const SEASONS := preload("res://world/seasons.gd")

## Today's sunrise and sunset, the sun's height at noon and how far round from the south it rises (set_season).
static var rise_h := SUNRISE_H
static var set_h := SUNSET_H
static var high_deg := SUN_HIGH_DEG
static var arc_deg := SUN_SWING_DEG * (SUNSET_H - SUNRISE_H) / 2.0

# Light keyframes. sun / moon: their lights' energy (they overlap at dawn and dusk); sky: the sky's brightness; ambient: the shade's; fog_energy: how lit the haze is; haze: its
# density; mist: how much thicker it lies in the hollows; stars: 0-1; lamps: how lit the street lamps are
# (night_lights.gd), 0-1; lowmist: the mist lying low over the ground (world.gd _build_mist), 0-1: it forms in
# the night, lies thickest at sunrise and burns off as the sun climbs.
# wind: how the wind goes with the hour, times the weather's (weather.gd): calm at dawn, freshest by day.
const DAY := {"sun": 1.15, "sun_color": Color(1.0, 0.93, 0.82), "moon": 0.0, "sky": 1.0, "ambient": 1.4,
		"zenith": Color(0.30, 0.48, 0.78), "horizon": Color(0.74, 0.80, 0.86),
		"cloud_lit": Color(1.0, 0.98, 0.95), "cloud_shade": Color(0.58, 0.63, 0.72),
		"fog": Color(0.70, 0.76, 0.84), "fog_energy": 1.0, "haze": 0.0022, "mist": 0.06, "stars": 0.0, "lamps": 0.0, "lowmist": 0.0, "wind": 1.0}
const NIGHT := {"sun": 0.0, "sun_color": Color(1.0, 0.62, 0.38), "moon": 0.08, "sky": 0.06, "ambient": 0.7,
		"zenith": Color(0.16, 0.24, 0.48), "horizon": Color(0.34, 0.40, 0.52),
		"cloud_lit": Color(0.50, 0.55, 0.66), "cloud_shade": Color(0.22, 0.25, 0.33),
		"fog": Color(0.34, 0.40, 0.54), "fog_energy": 0.1, "haze": 0.0022, "mist": 0.06, "stars": 1.0, "lamps": 1.0, "lowmist": 0.45, "wind": 0.45}
const FIRST_LIGHT := {"sun": 0.0, "sun_color": Color(1.0, 0.62, 0.38), "moon": 0.09, "sky": 0.28, "ambient": 1.5,
		"zenith": Color(0.22, 0.32, 0.58), "horizon": Color(0.72, 0.62, 0.66),
		"cloud_lit": Color(0.78, 0.62, 0.62), "cloud_shade": Color(0.38, 0.38, 0.48),
		"fog": Color(0.56, 0.55, 0.62), "fog_energy": 0.3, "haze": 0.0026, "mist": 0.09, "stars": 0.3, "lamps": 1.0, "lowmist": 0.9, "wind": 0.25}
const SUNRISE := {"sun": 0.45, "sun_color": Color(1.0, 0.62, 0.38), "moon": 0.0, "sky": 0.55, "ambient": 1.0,
		"zenith": Color(0.28, 0.42, 0.72), "horizon": Color(0.98, 0.76, 0.60),
		"cloud_lit": Color(1.0, 0.80, 0.65), "cloud_shade": Color(0.55, 0.52, 0.60),
		"fog": Color(0.92, 0.78, 0.68), "fog_energy": 0.6, "haze": 0.0028, "mist": 0.11, "stars": 0.0, "lamps": 0.0, "lowmist": 1.0, "wind": 0.3}
const MORNING := {"sun": 0.95, "sun_color": Color(1.0, 0.86, 0.70), "moon": 0.0, "sky": 0.9, "ambient": 1.25,
		"zenith": Color(0.30, 0.47, 0.78), "horizon": Color(0.80, 0.80, 0.82),
		"cloud_lit": Color(1.0, 0.95, 0.90), "cloud_shade": Color(0.58, 0.62, 0.72),
		"fog": Color(0.78, 0.78, 0.82), "fog_energy": 1.0, "haze": 0.0024, "mist": 0.08, "stars": 0.0, "lamps": 0.0, "lowmist": 0.3, "wind": 0.7}
const GOLDEN := {"sun": 0.8, "sun_color": Color(1.0, 0.76, 0.52), "moon": 0.0, "sky": 0.85, "ambient": 1.1,
		"zenith": Color(0.28, 0.42, 0.72), "horizon": Color(0.90, 0.78, 0.66),
		"cloud_lit": Color(1.0, 0.88, 0.75), "cloud_shade": Color(0.58, 0.58, 0.68),
		"fog": Color(0.85, 0.78, 0.72), "fog_energy": 0.85, "haze": 0.0022, "mist": 0.06, "stars": 0.0, "lamps": 0.0, "lowmist": 0.0, "wind": 0.8}
const SUNSET := {"sun": 0.35, "sun_color": Color(1.0, 0.50, 0.28), "moon": 0.0, "sky": 0.55, "ambient": 0.95,
		"zenith": Color(0.22, 0.30, 0.55), "horizon": Color(0.98, 0.60, 0.42),
		"cloud_lit": Color(1.0, 0.62, 0.45), "cloud_shade": Color(0.45, 0.40, 0.52),
		"fog": Color(0.85, 0.62, 0.52), "fog_energy": 0.55, "haze": 0.0022, "mist": 0.06, "stars": 0.0, "lamps": 0.5, "lowmist": 0.05, "wind": 0.6}
const DUSK := {"sun": 0.0, "sun_color": Color(1.0, 0.50, 0.28), "moon": 0.09, "sky": 0.25, "ambient": 1.4,
		"zenith": Color(0.14, 0.20, 0.42), "horizon": Color(0.55, 0.45, 0.55),
		"cloud_lit": Color(0.55, 0.45, 0.52), "cloud_shade": Color(0.28, 0.28, 0.38),
		"fog": Color(0.45, 0.42, 0.52), "fog_energy": 0.25, "haze": 0.0022, "mist": 0.06, "stars": 0.2, "lamps": 1.0, "lowmist": 0.25, "wind": 0.45}
const LIGHT_KEYS := [[0.0, NIGHT], [3.6, NIGHT], [4.4, FIRST_LIGHT], [5.4, SUNRISE], [7.0, MORNING],
		[9.0, DAY], [17.5, DAY], [19.0, GOLDEN], [19.8, SUNSET], [20.6, DUSK], [21.6, NIGHT], [24.0, NIGHT]]

# Wildlife keyframes, 0-1. birds: the day's birdsong (each theme's own); chorus: the dawn chorus, louder and
# busier, from before sunrise; crickets: at night in the grass; owls: calling in the woods at night. The
# birds are quieter in the early afternoon and sing again in the evening.
const SOUND_KEYS := [
		[0.0, {"birds": 0.0, "chorus": 0.0, "crickets": 1.0, "owls": 1.0}],
		[3.6, {"birds": 0.0, "chorus": 0.0, "crickets": 1.0, "owls": 1.0}],
		[4.3, {"birds": 0.0, "chorus": 0.3, "crickets": 0.6, "owls": 0.3}],
		[4.9, {"birds": 0.2, "chorus": 1.0, "crickets": 0.2, "owls": 0.0}],
		[6.2, {"birds": 0.6, "chorus": 1.0, "crickets": 0.0, "owls": 0.0}],
		[7.5, {"birds": 1.0, "chorus": 0.0, "crickets": 0.0, "owls": 0.0}],
		[12.5, {"birds": 1.0, "chorus": 0.0, "crickets": 0.0, "owls": 0.0}],
		[13.5, {"birds": 0.7, "chorus": 0.0, "crickets": 0.0, "owls": 0.0}],
		[15.5, {"birds": 0.7, "chorus": 0.0, "crickets": 0.0, "owls": 0.0}],
		[17.5, {"birds": 1.0, "chorus": 0.0, "crickets": 0.0, "owls": 0.0}],
		[19.5, {"birds": 0.9, "chorus": 0.0, "crickets": 0.0, "owls": 0.0}],
		[20.4, {"birds": 0.35, "chorus": 0.0, "crickets": 0.4, "owls": 0.0}],
		[21.2, {"birds": 0.0, "chorus": 0.0, "crickets": 1.0, "owls": 0.5}],
		[22.0, {"birds": 0.0, "chorus": 0.0, "crickets": 1.0, "owls": 1.0}],
		[24.0, {"birds": 0.0, "chorus": 0.0, "crickets": 1.0, "owls": 1.0}]]


## The light at `hour` (0-24) under a moon of `age` (moon_age; full by default): every LIGHT_KEYS value blended,
## the sun's "sun" energy made 0 below the horizon, the night changed by the moon's phase, plus "sun_dir" and
## "moon_dir" (unit vectors towards them), "moon_lit" (how much of the moon is lit, 0-1) and "moon_disc" (how
## bright its disc is drawn: as a full moon's, whatever the phase).
static func light(hour: float, age := 0.5) -> Dictionary:
	var out := _blend(LIGHT_KEYS, solar(hour))
	var elev := sun_elevation(hour)
	out["sun"] *= smoothstep(-1.0, 3.0, elev)  # gone as it sinks below the hills
	out["sun_dir"] = _towards(sun_bearing(hour), maxf(elev, 0.5))
	out["moon_dir"] = _towards(MOON.x, MOON.y)
	var lit := moon_lit(age)
	out["moon_disc"] = out["moon"]  # the disc is drawn in its phase's shape (sky.gdshader), not dimmed
	var night: float = out["stars"]  # 1 at night, a little at twilight, 0 by day
	for k in NEW_MOON:
		var times: float = lerpf(NEW_MOON[k], FULL_MOON[k], lit)
		out[k] = float(out[k]) * lerpf(1.0, times, night)
	out["moon_lit"] = lit
	return out


## How far through its month the moon is at `hour` of `day`: 0 new, 0.25 first quarter, 0.5 full, 0.75 last
## quarter. Full on the first night of the first walk; it changes smoothly, so a night does not jump at midnight.
static func moon_age(day: int, hour: float) -> float:
	return fposmod((float(day - 1) + (hour - 22.0) / 24.0) / MOON_DAYS + 0.5, 1.0)


## How much of the moon is lit at `age` (moon_age), 0 new .. 1 full.
static func moon_lit(age: float) -> float:
	return (1.0 - cos(TAU * age)) / 2.0


## The phase's name ("waxing crescent").
static func moon_phase(age: float) -> String:
	return PHASES[int(round(age * 8.0)) % 8]


## How loud each kind of wildlife is at `hour`: {birds, chorus, crickets, owls}, each 0-1.
static func sound(hour: float) -> Dictionary:
	return _blend(SOUND_KEYS, solar(hour))


## Sets the day's length and the sun's path for the year's position `p` (seasons.gd).
static func set_season(p: float) -> void:
	rise_h = SEASONS.sunrise(p)
	set_h = SEASONS.sunset(p)
	high_deg = SEASONS.sun_high(p)
	arc_deg = SEASONS.sun_arc(p)


## The hour of a midsummer's day that looks like `hour` today: today's day from sunrise to sunset is laid over
## SUNRISE_H..SUNSET_H, and its night over the summer's night.
static func solar(hour: float) -> float:
	var h := fposmod(hour - rise_h, 24.0)
	var day := set_h - rise_h
	if h <= day:
		return SUNRISE_H + h / day * (SUNSET_H - SUNRISE_H)
	return fposmod(SUNSET_H + (h - day) / (24.0 - day) * (24.0 - SUNSET_H + SUNRISE_H), 24.0)


## The hour of today that looks like `summer_h` of a midsummer's day (solar turned round).
static func clock_hour(summer_h: float) -> float:
	var h := fposmod(summer_h - SUNRISE_H, 24.0)
	var day := SUNSET_H - SUNRISE_H
	var today := set_h - rise_h
	if h <= day:
		return fposmod(rise_h + h / day * today, 24.0)
	return fposmod(set_h + (h - day) / (24.0 - day) * (24.0 - today), 24.0)


## The sun's height above the horizon in degrees (below 0 at night).
static func sun_elevation(hour: float) -> float:
	var h := fposmod(hour - rise_h, 24.0)
	var day := set_h - rise_h
	if h <= day:
		return high_deg * sin(PI * h / day)
	return -NIGHT_LOW_DEG * sin(PI * (h - day) / (24.0 - day))


## The sun's bearing in degrees clockwise from north: south (180) half way between sunrise and sunset, arc_deg
## round from the south as it rises and sets.
static func sun_bearing(hour: float) -> float:
	var noon := (rise_h + set_h) / 2.0
	return 180.0 + wrapf(hour - noon, -12.0, 12.0) * arc_deg / ((set_h - rise_h) / 2.0)


## The world's frame: north is -z, east +x.
static func _towards(bearing_deg: float, elev_deg: float) -> Vector3:
	var a := deg_to_rad(bearing_deg)
	var e := deg_to_rad(elev_deg)
	return Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))


static func _blend(keys: Array, hour: float) -> Dictionary:
	var h := fposmod(hour, 24.0)
	for i in keys.size() - 1:
		var h0: float = keys[i][0]
		var h1: float = keys[i + 1][0]
		if h >= h0 and h <= h1:
			var t := 0.0 if h1 <= h0 else smoothstep(0.0, 1.0, (h - h0) / (h1 - h0))
			var a: Dictionary = keys[i][1]
			var b: Dictionary = keys[i + 1][1]
			var out := {}
			for k in a:
				out[k] = lerp(a[k], b[k], t)
			return out
	return (keys[0][1] as Dictionary).duplicate()
