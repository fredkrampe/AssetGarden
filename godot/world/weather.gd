extends RefCounted
## The weather: fair, overcast, rain or fog, laid over the time of day (daylight.gd). world.gd keeps the
## weather now (it drifts on its own, see NEXT; R steps through ORDER; each change takes BLEND_S, as clouds
## come over) and passes the light
## through apply(); ambience.gd scales the wildlife by it and plays the rain.
##
## Each weather is a set of factors:
## - cover: how much of the sky the clouds cover (sky.gdshader cloud_cover); dark: how much darker they are
## - sun, moon, sky, ambient: times daylight.gd's (an overcast sky still lights the shade, but the sun's
##   light and its shadows go)
## - grey: how far the sky, clouds and haze turn grey
## - haze, mist: times daylight.gd's; fog thickens both
## - stars: how many show through
## - wet: how wet the ground looks (the "wetness" shader global: darker, glossier, puddles on roads)
## - rain: how hard it rains (drops and the rain sound), 0-1
## - veil: how much the haze hides the sky (the environment's fog_sky_affect; not a factor)
## - birds, crickets: how much of the wildlife is heard (the owls go with the crickets)
## - wind: times daylight.gd's, giving wind_strength (wind.gdshaderinc: 0 still, 1 a breeze, 2 blustery):
##   a breeze when fair, fresher when overcast, blustery in rain, still in fog
## - lowmist: times daylight.gd's (the mist lying low in the morning: a cloudy night lets less form)

const RAIN_WIND := 1.3  # the wind in rain is at least this (times how hard it rains), night or day
const BLEND_S := 20.0  # real seconds for one weather to turn into the next
const ORDER := ["fair", "overcast", "rain", "fog"]
const STATES := {
	"fair": {"cover": 0.55, "dark": 0.0, "sun": 1.0, "moon": 1.0, "sky": 1.0, "ambient": 1.0, "grey": 0.0,
			"haze": 1.0, "mist": 1.0, "stars": 1.0, "wet": 0.0, "rain": 0.0, "birds": 1.0, "crickets": 1.0, "veil": 0.25, "lowmist": 1.0, "wind": 0.9},
	"overcast": {"cover": 0.97, "dark": 0.15, "sun": 0.18, "moon": 0.5, "sky": 0.8, "ambient": 1.05, "grey": 0.7,
			"haze": 1.6, "mist": 1.3, "stars": 0.0, "wet": 0.0, "rain": 0.0, "birds": 0.75, "crickets": 0.7, "veil": 0.35, "lowmist": 0.5, "wind": 1.2},
	"rain": {"cover": 1.0, "dark": 0.4, "sun": 0.06, "moon": 0.6, "sky": 0.6, "ambient": 1.0, "grey": 0.85,
			"haze": 3.2, "mist": 1.6, "stars": 0.0, "wet": 1.0, "rain": 1.0, "birds": 0.12, "crickets": 0.0, "veil": 0.55, "lowmist": 0.2, "wind": 1.9},
	"fog": {"cover": 0.85, "dark": 0.0, "sun": 0.35, "moon": 0.5, "sky": 0.9, "ambient": 1.05, "grey": 0.6,
			"haze": 26.0, "mist": 2.5, "stars": 0.0, "wet": 0.25, "rain": 0.0, "birds": 0.5, "crickets": 0.5, "veil": 1.0, "lowmist": 1.6, "wind": 0.05},
}


# The weather drifts on its own (world.gd), a summer's: mostly fair, clouding over now and then, sometimes
# to rain, and fog forming on still nights and lifting in the morning. SPELL_H: how many hours of the day a
# weather lasts (between the two); NEXT: what it may turn to, and how likely.
const SPELL_H := {"fair": Vector2(4.0, 9.0), "overcast": Vector2(1.0, 3.0), "rain": Vector2(0.75, 2.5),
		"fog": Vector2(1.5, 3.0)}
const NEXT := {"fair": {"overcast": 1.0}, "overcast": {"fair": 0.6, "rain": 0.4},
		"rain": {"overcast": 0.7, "fair": 0.3}, "fog": {"fair": 0.8, "overcast": 0.2}}
const FOG_NIGHT := 0.25  # how likely a fair night (FOG_FORMS) turns to fog
const FOG_FORMS := Vector2(23.0, 6.0)  # fog forms between these hours...
const FOG_LIFTS := Vector2(8.0, 10.0)  # ...and lifts at some time between these


## What the weather `w` turns to next, at `hour`.
static func next(w: String, hour: float, rng: RandomNumberGenerator) -> String:
	if w == "fair" and _between(hour, FOG_FORMS.x, FOG_FORMS.y) and rng.randf() < FOG_NIGHT:
		return "fog"
	var r := rng.randf()
	var options: Dictionary = NEXT[w]
	for k in options:
		r -= options[k]
		if r < 0.0:
			return k
	return options.keys()[-1]


## How many hours the weather `w`, beginning at `hour`, lasts. Fog that forms in the night lasts until the
## morning.
static func spell_h(w: String, hour: float, rng: RandomNumberGenerator) -> float:
	if w == "fog" and _between(hour, FOG_FORMS.x, FOG_LIFTS.x):
		return fposmod(rng.randf_range(FOG_LIFTS.x, FOG_LIFTS.y) - hour, 24.0)
	var h := rng.randf_range(SPELL_H[w].x, SPELL_H[w].y)
	if w == "fair":  # a fair evening or night ends within the hours fog may form, to give it a chance
		var to_night := fposmod(FOG_FORMS.x - hour, 24.0)
		if _between(hour, FOG_FORMS.x, FOG_FORMS.y):
			h = minf(h, 2.5)
		elif to_night < h:
			h = to_night + rng.randf_range(0.0, 2.5)
	return h


## Whether `h` lies between hours `from` and `to` (which may run past midnight).
static func _between(h: float, from: float, to: float) -> bool:
	return fposmod(h - from, 24.0) < fposmod(to - from, 24.0)


## The factors part way (`t`, 0-1) from weather `a` to `b`.
static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = lerpf(a[k], b[k], t)
	return out


## daylight.gd light() changed by the weather `w` (STATES values, or a blend); adds "cloud_cover" and "veil".
static func apply(l: Dictionary, w: Dictionary) -> Dictionary:
	var out := l.duplicate()
	for k in ["sun", "moon", "sky", "ambient", "haze", "mist", "stars", "lowmist", "wind"]:
		out[k] = l[k] * w[k]
	for k in ["zenith", "horizon", "fog"]:
		out[k] = _grey(l[k], w["grey"])
	var lit := _grey(l["cloud_lit"], w["grey"])
	var shade := _grey(l["cloud_shade"], w["grey"])
	out["cloud_lit"] = lit.lerp(shade, w["grey"] * 0.45) * (1.0 - w["dark"])  # a dull sky is flat, not sunlit
	out["cloud_shade"] = shade * (1.0 - w["dark"])
	out["wind"] = maxf(out["wind"], w["rain"] * RAIN_WIND)  # rain brings wind at any hour
	out["cloud_cover"] = w["cover"]
	out["veil"] = w["veil"]
	return out


## `c` turned `amount` of the way to a cool grey of the same brightness.
static func _grey(c: Color, amount: float) -> Color:
	var lum := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
	var grey := Color(lum * 0.97, lum * 1.0, lum * 1.05)
	return c.lerp(grey, amount)
