// The seasons on leaf cards (foliage.gdshader, and foliage_shadow.gdshader for their shade). The globals are
// set by world.gd from seasons.gd; leaf_kind and autumn_hue are set on import (import/asset_post_import.gd).
//
// - Broadleaf trees and bushes (leaf_kind 0) turn gold, orange, red or brown in autumn and then drop their
//   leaves, clump by clump (about 30 cm each: season_clump), the first to turn falling first; in spring the new
//   leaves come back a fresh yellow-green. What is not green on a card (twigs) stays.
// - Evergreens (1: firs, the hedges) keep their leaves all year, and hold snow in winter.
// - Grass and reeds (2) dry to straw (season_dry), are rimed with frost on a cold morning, and lie half buried
//   under snow.
// - Flowers (3): their leaves as grass; the petals wither and drop in autumn and come back in spring.

global uniform float season_spring;  // 0-1: fresh new leaves
global uniform float season_autumn;  // 0-1: how far the broadleaves have turned
global uniform float season_bare;    // 0-1: how many of their leaves have fallen
global uniform float season_dry;     // 0-1: how dry the grass is
global uniform float snow_cover;     // 0-1: how much snow lies
global uniform float frost;          // 0-1: rime on the grass now

uniform int leaf_kind = 0;           // 0 broadleaf, 1 evergreen, 2 grass and reeds, 3 flowers
uniform float autumn_hue = 0.5;      // 0 gold .. 0.35 orange .. 0.65 red .. 1 brown: the plant's autumn colour
uniform float blossom = 0.0;         // how thick its blossom is in spring (hawthorn hedges, bushes), 0-1
uniform vec3 blossom_color : source_color = vec3(1.0, 0.97, 0.94);

float season_hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

// 0..1 for the clump of leaves at `rest` (the leaf card's place before the wind moves it, so it never flickers)
// of the plant `seed`: the order the clumps turn and fall in.
float season_clump(vec3 rest, float seed) {
	return season_hash(floor(rest * 3.0) + seed * 17.0);
}

// How much a texel `c` is leaf rather than twig or bark, 0-1: green or yellow-green, not brown or grey (a
// birch's yellowish leaves count, which the plant tint's stricter green leaves out).
float season_leafy(vec3 c) {
	return smoothstep(0.0, 0.04, c.g - 0.85 * c.r) * smoothstep(0.0, 0.04, c.g - 1.1 * c.b);
}

// Whether a broadleaf's clump (season_clump) has fallen, or a flower's petals have.
bool season_fallen(float clump) {
	if (leaf_kind == 0) {
		return clump < season_bare;
	}
	if (leaf_kind == 3) {
		return clump < max(season_autumn, season_bare) * 0.9;
	}
	return false;
}

// Gold, orange, red, brown along `pick` (0-1).
vec3 season_autumn_colour(float pick) {
	vec3 c = mix(vec3(0.95, 0.70, 0.12), vec3(0.95, 0.42, 0.07), smoothstep(0.0, 0.4, pick));
	c = mix(c, vec3(0.72, 0.13, 0.05), smoothstep(0.35, 0.7, pick));
	return mix(c, vec3(0.46, 0.28, 0.12), smoothstep(0.65, 1.0, pick));
}

float season_lum(vec3 c) {
	return dot(c, vec3(0.3, 0.59, 0.11));
}

// `c` turned to the colour `to`, keeping its brightness (times `bright`)
vec3 season_recolour(vec3 c, vec3 to, float bright) {
	return to * (season_lum(c) / max(season_lum(to), 0.001)) * bright;
}

// The colour of a texel `c` (green: how much of a leaf it is, 0-1) of the plant `seed` in clump `clump`; `up`:
// how much its card faces the sky, 0-1 (snow settles there).
vec3 season_colour(vec3 c, float green, float seed, float clump, float up) {
	vec3 col = c;
	if (leaf_kind == 0) {
		col = mix(col, season_recolour(col, vec3(0.50, 0.80, 0.20), 1.15), green * season_spring * 0.5);
		// the first clumps to fall are the first to turn
		float turned = smoothstep(clump - 0.25, clump + 0.05, season_autumn * 1.25);
		float pick = clamp(autumn_hue + (seed - 0.5) * 0.4 + (fract(clump * 7.31) - 0.5) * 0.35, 0.0, 1.0);
		col = mix(col, season_recolour(col, season_autumn_colour(pick), 1.2), green * turned);
	} else if (leaf_kind == 1) {
		col = mix(col, col * vec3(0.85, 0.92, 0.95), max(season_dry - 0.4, 0.0));  // a darker green in the cold
	} else {
		// grass, reeds and the leaves of flowers: fresh in spring, then drying to straw
		col = mix(col, season_recolour(col, vec3(0.45, 0.78, 0.18), 1.1), green * season_spring * 0.4);
		float dry = clamp(season_dry * (0.75 + 0.5 * seed), 0.0, 1.0);
		col = mix(col, season_recolour(col, vec3(0.78, 0.66, 0.38), 1.25), green * dry * 0.85);
		if (leaf_kind == 3) {  // what is left of the petals goes brown
			col = mix(col, season_recolour(col, vec3(0.42, 0.30, 0.16), 0.8),
				(1.0 - green) * max(season_autumn, season_bare));
		}
		col = mix(col, vec3(0.82, 0.88, 0.94), frost * (0.2 + 0.2 * clump));
	}
	// snow: thick on the evergreens' upturned sprays, a dusting on the rest, and over the low plants it lies in
	float snow = leaf_kind == 1 ? smoothstep(0.05, 0.6, up) * (0.55 + 0.45 * clump)
		: (leaf_kind == 0 ? smoothstep(0.2, 0.8, up) * 0.5 : 0.2 + 0.2 * clump);
	return mix(col, vec3(0.92, 0.94, 0.98), snow_cover * snow);
}

// Spring blossom over the leaves of a plant that has it (`blossom`): small sprays (season_clump's cells are too
// big) at `rest` of the plant `seed`, coming out with the spring.
vec3 season_blossom(vec3 col, float green, vec3 rest, float seed) {
	float amount = blossom * smoothstep(0.55, 1.0, season_spring);
	if (amount <= 0.0) {
		return col;
	}
	float h = season_hash(floor(rest * 14.0) + seed * 31.0);
	float b = step(h, amount * 0.55) * green;
	return mix(col, blossom_color * (0.85 + 0.3 * fract(h * 53.1)), b);
}

// How far down the snow presses low plants (grass, reeds, flowers): their height times this.
float season_squash() {
	return leaf_kind >= 2 ? 1.0 - 0.55 * snow_cover : 1.0;
}
