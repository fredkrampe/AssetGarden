extends RefCounted
## The seasons: spring, summer, autumn and winter turn with the days of the walk, SEASON_DAYS days each. A
## walk first begins in summer (START); world.gd keeps the day from one walk to the next (user://calendar.json),
## so the year goes on as you play. Y steps on to the next season, --season=NAME (or a number, see position)
## sets one.
##
## The year is a position p, 0-4: 0 the first day of spring, 1 of summer, 2 of autumn, 3 of winter. at(p) gives
## how the land looks then, as KEYS hold it (blended between keys; the year wraps round at 4):
## - spring: fresh, yellow-green new leaves and grass (foliage.gdshader, ground.gdshader), 0-1
## - autumn: how far the broadleaf trees and bushes have turned gold, red and brown, 0-1
## - bare: how many of their leaves have fallen, 0-1 (the evergreens keep theirs)
## - dry: how dry and straw-coloured the grass is: a little in late summer, most in winter, 0-1
## - snow: how much snow lies (in winter, and melting at the start of spring), 0-1
## - frost: rime on the grass and the ground on a cold morning (world.gd thins it as the day warms), 0-1
## - cold: whether rain falls as snow, 0-1
## - ice: how far still water (ponds and lakes, not streams) has frozen over, 0-1
## The days are short in winter and long in summer, and the sun lower or higher (day_length, sun_high,
## sun_arc): daylight.gd stretches its summer's day to fit.

const SEASON_DAYS := 7.0
const START := 1.35  # where the year is on the first morning of a player's first walk: early summer
const NAMES := ["spring", "summer", "autumn", "winter"]
const MIDSUMMER := 1.5  # the longest day; the shortest is two seasons on
const NOON_H := 12.5
const DAY_H := Vector2(8.5, 15.0)  # hours of daylight at midwinter and midsummer
const HIGH_DEG := Vector2(14.0, 42.0)  # how high the sun stands at noon...
const ARC_DEG := Vector2(50.0, 120.0)  # ...and how far round from south it rises and sets

const KEYS := [
	[0.0, {"spring": 0.3, "autumn": 0.0, "bare": 0.75, "dry": 0.35, "snow": 0.0, "frost": 0.35, "ice": 0.0, "cold": 0.0}],
	[0.35, {"spring": 1.0, "autumn": 0.0, "bare": 0.15, "dry": 0.0, "snow": 0.0, "frost": 0.1, "ice": 0.0, "cold": 0.0}],
	[0.8, {"spring": 0.8, "autumn": 0.0, "bare": 0.0, "dry": 0.0, "snow": 0.0, "frost": 0.0, "ice": 0.0, "cold": 0.0}],
	[1.3, {"spring": 0.0, "autumn": 0.0, "bare": 0.0, "dry": 0.1, "snow": 0.0, "frost": 0.0, "ice": 0.0, "cold": 0.0}],
	[1.85, {"spring": 0.0, "autumn": 0.0, "bare": 0.0, "dry": 0.35, "snow": 0.0, "frost": 0.0, "ice": 0.0, "cold": 0.0}],
	[2.05, {"spring": 0.0, "autumn": 0.0, "bare": 0.0, "dry": 0.35, "snow": 0.0, "frost": 0.0, "ice": 0.0, "cold": 0.0}],
	[2.4, {"spring": 0.0, "autumn": 0.6, "bare": 0.05, "dry": 0.45, "snow": 0.0, "frost": 0.05, "ice": 0.0, "cold": 0.0}],
	[2.7, {"spring": 0.0, "autumn": 1.0, "bare": 0.35, "dry": 0.55, "snow": 0.0, "frost": 0.2, "ice": 0.0, "cold": 0.0}],
	[2.95, {"spring": 0.0, "autumn": 1.0, "bare": 0.85, "dry": 0.65, "snow": 0.0, "frost": 0.5, "ice": 0.0, "cold": 0.3}],
	[3.2, {"spring": 0.0, "autumn": 1.0, "bare": 1.0, "dry": 0.7, "snow": 0.9, "frost": 0.8, "ice": 0.7, "cold": 1.0}],
	[3.75, {"spring": 0.0, "autumn": 0.0, "bare": 1.0, "dry": 0.7, "snow": 0.9, "frost": 0.8, "ice": 1.0, "cold": 1.0}],
	[3.9, {"spring": 0.1, "autumn": 0.0, "bare": 0.95, "dry": 0.55, "snow": 0.4, "frost": 0.6, "ice": 0.3, "cold": 0.5}],
	[4.0, {"spring": 0.3, "autumn": 0.0, "bare": 0.75, "dry": 0.35, "snow": 0.0, "frost": 0.35, "ice": 0.0, "cold": 0.0}]]


## Who is about at each time of year (life): how much of each, 0-1 (song and chorus can go above 1), blended
## between keys as KEYS are. Wildlife not listed is about all year.
## - song, chorus: the birdsong by day and the dawn chorus (ambience.gd): fullest in spring, quiet in winter
## - swallow: here from mid-spring to early autumn (birds.gd)
## - geese: skeins passing high over in autumn, a few in winter and on their way back in early spring
## - redwing: flocks of them in the hedges and over the fields from late autumn through the winter
## - robin: how many of the small birds are robins (they sing on through the winter when the rest are gone)
## - butterfly, bee: spring to early autumn; firefly: high summer
## - frog: from early spring (spawning) till the first cold; then they sleep in the mud
## - bat, hedgehog: spring to late autumn; asleep through the winter
const LIFE_KEYS := [
	[0.0, {"song": 0.6, "chorus": 0.6, "swallow": 0.0, "geese": 0.3, "redwing": 0.5, "robin": 0.5, "butterfly": 0.0,
			"bee": 0.0, "firefly": 0.0, "frog": 0.2, "bat": 0.0, "hedgehog": 0.0}],
	[0.4, {"song": 1.3, "chorus": 1.35, "swallow": 0.0, "geese": 0.1, "redwing": 0.0, "robin": 0.2, "butterfly": 0.3,
			"bee": 0.4, "firefly": 0.0, "frog": 1.0, "bat": 0.7, "hedgehog": 0.8}],
	[0.7, {"song": 1.3, "chorus": 1.35, "swallow": 1.0, "geese": 0.0, "redwing": 0.0, "robin": 0.15, "butterfly": 0.8,
			"bee": 1.0, "firefly": 0.0, "frog": 1.0, "bat": 1.0, "hedgehog": 1.0}],
	[1.2, {"song": 1.0, "chorus": 1.0, "swallow": 1.0, "geese": 0.0, "redwing": 0.0, "robin": 0.15, "butterfly": 1.0,
			"bee": 1.0, "firefly": 1.0, "frog": 0.9, "bat": 1.0, "hedgehog": 1.0}],
	[1.55, {"song": 1.0, "chorus": 1.0, "swallow": 1.0, "geese": 0.0, "redwing": 0.0, "robin": 0.15, "butterfly": 1.0,
			"bee": 1.0, "firefly": 1.0, "frog": 0.9, "bat": 1.0, "hedgehog": 1.0}],
	[1.85, {"song": 0.75, "chorus": 0.7, "swallow": 1.0, "geese": 0.0, "redwing": 0.0, "robin": 0.2, "butterfly": 1.0,
			"bee": 1.0, "firefly": 0.8, "frog": 0.8, "bat": 1.0, "hedgehog": 1.0}],
	[2.15, {"song": 0.6, "chorus": 0.4, "swallow": 0.6, "geese": 0.6, "redwing": 0.0, "robin": 0.35, "butterfly": 0.6,
			"bee": 0.7, "firefly": 0.0, "frog": 0.6, "bat": 0.9, "hedgehog": 1.0}],
	[2.5, {"song": 0.45, "chorus": 0.2, "swallow": 0.0, "geese": 1.0, "redwing": 0.2, "robin": 0.5, "butterfly": 0.1,
			"bee": 0.2, "firefly": 0.0, "frog": 0.3, "bat": 0.5, "hedgehog": 0.7}],
	[2.9, {"song": 0.35, "chorus": 0.1, "swallow": 0.0, "geese": 0.9, "redwing": 1.0, "robin": 0.7, "butterfly": 0.0,
			"bee": 0.0, "firefly": 0.0, "frog": 0.0, "bat": 0.0, "hedgehog": 0.0}],
	[3.5, {"song": 0.25, "chorus": 0.05, "swallow": 0.0, "geese": 0.3, "redwing": 1.0, "robin": 0.8, "butterfly": 0.0,
			"bee": 0.0, "firefly": 0.0, "frog": 0.0, "bat": 0.0, "hedgehog": 0.0}],
	[4.0, {"song": 0.6, "chorus": 0.6, "swallow": 0.0, "geese": 0.3, "redwing": 0.5, "robin": 0.5, "butterfly": 0.0,
			"bee": 0.0, "firefly": 0.0, "frog": 0.2, "bat": 0.0, "hedgehog": 0.0}]]


## Who is about at `p` (LIFE_KEYS).
static func life(p: float) -> Dictionary:
	return _blend_keys(LIFE_KEYS, fposmod(p, 4.0))


## Where the year is at `hour` of `day`, moved on by `offset` seasons (Y, --season): 0-4 (see the top).
static func position(day: int, hour: float, offset := 0.0) -> float:
	return fposmod(START + (float(day - 1) + hour / 24.0) / SEASON_DAYS + offset, 4.0)


## How the land looks at `p` (see the top), plus "falling": how many leaves are coming down now, 0-1.
static func at(p: float) -> Dictionary:
	var out := _blend(fposmod(p, 4.0))
	out["falling"] = smoothstep(0.15, 0.6, out["autumn"]) * (1.0 - smoothstep(0.85, 1.0, out["bare"])) \
			* (1.0 - out["spring"])
	return out


## The season's name at `p`, with how far into it: "early autumn", "midwinter", "late spring".
static func label(p: float) -> String:
	var q := fposmod(p, 4.0)
	var season: String = NAMES[int(q) % 4]
	var part := q - floorf(q)
	if part < 1.0 / 3.0:
		return "early " + season
	if part < 2.0 / 3.0:
		return "mid" + season if season in ["summer", "winter"] else "mid-" + season
	return "late " + season


## Which season it is at `p`: "spring", "summer", "autumn" or "winter".
static func season(p: float) -> String:
	return NAMES[int(fposmod(p, 4.0)) % 4]


## How far through the year from midwinter to midsummer the light is at `p`: 0 the shortest day, 1 the longest.
static func summery(p: float) -> float:
	return (cos(TAU * (p - MIDSUMMER) / 4.0) + 1.0) / 2.0


## Hours from sunrise to sunset at `p`.
static func day_length(p: float) -> float:
	return lerpf(DAY_H.x, DAY_H.y, summery(p))


static func sunrise(p: float) -> float:
	return NOON_H - day_length(p) / 2.0


static func sunset(p: float) -> float:
	return NOON_H + day_length(p) / 2.0


## The sun's height at noon at `p`, in degrees.
static func sun_high(p: float) -> float:
	return lerpf(HIGH_DEG.x, HIGH_DEG.y, summery(p))


## How far round from the south the sun rises and sets at `p`, in degrees (90: due east and west).
static func sun_arc(p: float) -> float:
	return lerpf(ARC_DEG.x, ARC_DEG.y, summery(p))


## The year's position at the middle of the season called `s` ("autumn"), or `s` as a number ("2.7"); -1 if
## it is neither.
static func parse(s: String) -> float:
	var i := NAMES.find(s.to_lower())
	if i >= 0:
		return i + 0.5
	if s.is_valid_float():
		return fposmod(s.to_float(), 4.0)
	return -1.0


static func _blend(p: float) -> Dictionary:
	return _blend_keys(KEYS, p)


static func _blend_keys(keys: Array, p: float) -> Dictionary:
	for i in keys.size() - 1:
		var p0: float = keys[i][0]
		var p1: float = keys[i + 1][0]
		if p >= p0 and p <= p1:
			var t := smoothstep(0.0, 1.0, (p - p0) / (p1 - p0))
			var a: Dictionary = keys[i][1]
			var b: Dictionary = keys[i + 1][1]
			var out := {}
			for k in a:
				out[k] = lerpf(a[k], b[k], t)
			return out
	return (keys[0][1] as Dictionary).duplicate()
