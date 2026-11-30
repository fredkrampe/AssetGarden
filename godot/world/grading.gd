## The world's colour grade: a 3D lookup table for the environment's colour correction (world.gd), applied
## after tonemapping, so it costs one texture read per pixel whatever it does. Built once at start.
##
## What it does, gently, to read more like a photograph than a game:
## - split toning: the shade a touch cooler, the sunlit tones a touch warmer;
## - restrained greens: vivid foliage and grass lose a little saturation and lean towards olive, where game
##   greens otherwise glow;
## - a soft roll-off in the brightest tones, so skies and pale stone do not clip harshly.
extends RefCounted

const SIZE := 32
const SHADE_TINT := Vector3(0.975, 1.0, 1.035)  # multiplies the dark tones
const SUN_TINT := Vector3(1.03, 1.0, 0.955)     # multiplies the bright tones
const GREEN_CALM := 0.16                         # how much saturation the most vivid greens lose
const GREEN_OLIVE := 0.025                       # and how much red they gain
const KNEE := 0.86                               # brightness where the roll-off starts


static func grade(c: Vector3) -> Vector3:
	var l := c.dot(Vector3(0.2126, 0.7152, 0.0722))
	var t := smoothstep(0.12, 0.75, l)
	c *= SHADE_TINT.lerp(SUN_TINT, t)
	var vivid := clampf((c.y - maxf(c.x, c.z)) * 4.0, 0.0, 1.0)
	l = c.dot(Vector3(0.2126, 0.7152, 0.0722))
	c = c.lerp(Vector3(l, l, l), vivid * GREEN_CALM)
	c.x += vivid * GREEN_OLIVE * l
	for i in 3:
		var v := c[i]
		if v > KNEE:
			var over := v - KNEE
			c[i] = KNEE + over / (1.0 + over / (1.0 - KNEE) * 0.6)
	return c.clamp(Vector3.ZERO, Vector3.ONE)


## The table: texel (r, g, b) holds grade(r, g, b) at r, g, b = index / (SIZE - 1).
static func lut() -> ImageTexture3D:
	var slices: Array[Image] = []
	var n := float(SIZE - 1)
	for b in SIZE:
		var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
		for g in SIZE:
			for r in SIZE:
				var o := grade(Vector3(r / n, g / n, b / n))
				img.set_pixel(r, g, Color(o.x, o.y, o.z))
		slices.append(img)
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RGB8, SIZE, SIZE, SIZE, false, slices)
	return tex
