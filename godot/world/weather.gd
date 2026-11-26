extends RefCounted
## The weather: fair, overcast, rain or fog, laid over the time of day (daylight.gd). world.gd keeps the
## weather now (R steps through ORDER; it changes over BLEND_S, as clouds come over) and passes the light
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

const BLEND_S := 20.0  # real seconds for one weather to turn into the next
const ORDER := ["fair", "overcast", "rain", "fog"]
const STATES := {
	"fair": {"cover": 0.55, "dark": 0.0, "sun": 1.0, "moon": 1.0, "sky": 1.0, "ambient": 1.0, "grey": 0.0,
			"haze": 1.0, "mist": 1.0, "stars": 1.0, "wet": 0.0, "rain": 0.0, "birds": 1.0, "crickets": 1.0, "veil": 0.25},
	"overcast": {"cover": 0.97, "dark": 0.15, "sun": 0.18, "moon": 0.5, "sky": 0.8, "ambient": 1.05, "grey": 0.7,
			"haze": 1.6, "mist": 1.3, "stars": 0.0, "wet": 0.0, "rain": 0.0, "birds": 0.75, "crickets": 0.7, "veil": 0.35},
	"rain": {"cover": 1.0, "dark": 0.4, "sun": 0.06, "moon": 0.6, "sky": 0.6, "ambient": 1.0, "grey": 0.85,
			"haze": 3.2, "mist": 1.6, "stars": 0.0, "wet": 1.0, "rain": 1.0, "birds": 0.12, "crickets": 0.0, "veil": 0.55},
	"fog": {"cover": 0.85, "dark": 0.0, "sun": 0.35, "moon": 0.5, "sky": 0.9, "ambient": 1.05, "grey": 0.6,
			"haze": 26.0, "mist": 2.5, "stars": 0.0, "wet": 0.25, "rain": 0.0, "birds": 0.5, "crickets": 0.5, "veil": 1.0},
}


## The factors part way (`t`, 0-1) from weather `a` to `b`.
static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = lerpf(a[k], b[k], t)
	return out


## daylight.gd light() changed by the weather `w` (STATES values, or a blend); adds "cloud_cover" and "veil".
static func apply(l: Dictionary, w: Dictionary) -> Dictionary:
	var out := l.duplicate()
	for k in ["sun", "moon", "sky", "ambient", "haze", "mist", "stars"]:
		out[k] = l[k] * w[k]
	for k in ["zenith", "horizon", "fog"]:
		out[k] = _grey(l[k], w["grey"])
	var lit := _grey(l["cloud_lit"], w["grey"])
	var shade := _grey(l["cloud_shade"], w["grey"])
	out["cloud_lit"] = lit.lerp(shade, w["grey"] * 0.45) * (1.0 - w["dark"])  # a dull sky is flat, not sunlit
	out["cloud_shade"] = shade * (1.0 - w["dark"])
	out["cloud_cover"] = w["cover"]
	out["veil"] = w["veil"]
	return out


## `c` turned `amount` of the way to a cool grey of the same brightness.
static func _grey(c: Color, amount: float) -> Color:
	var lum := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
	var grey := Color(lum * 0.97, lum * 1.0, lum * 1.05)
	return c.lerp(grey, amount)
