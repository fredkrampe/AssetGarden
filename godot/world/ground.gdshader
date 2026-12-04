// Placeholder ground surfaces, drawn in world space so neighbouring patches (and sections) line up seamlessly.
// kind: 0 grass, 1 cobbles, 2 dirt road, 3 woods floor (earth, leaf litter, moss; fades to grass at the
// tile edges listed in grass_edges, where the neighbour is not woods). To be replaced by tileable textures from the pipeline later.
// All of them carry shaded relief near the eye (noise with analytic slopes, no extra samples or triangles);
// grass and woods floor also turn to stony earth on steep banks, dry and pale on high ground and lush in
// hollows, with big slow swathes of lighter and darker ground. Through the year (world.gd, seasons.gd) the grass
// freshens in spring and dries to straw from late summer, fresh leaves fall on the woods floor in autumn, and in
// winter frost rimes the ground and snow lies, thinner on the trodden paths and the steep banks, both
// sparkling in the sun. Fallen leaves drift on the grass under the broadleaves (the leaf_litter map) from autumn
// into spring; in spring daffodils come up in the grass and bluebells in the woods.
shader_type spatial;

uniform int kind = 0;
uniform float stone_size = 0.22;  // cobble spacing, metres
uniform float patch_width = 6.0;  // metres across the patch (set by surface_patch.gd), for the wheel ruts
uniform float rut_strength = 0.25;  // dirt roads: how dark the two wheel ruts are (0 = none, e.g. footpaths)
uniform vec4 grass_edges = vec4(0.0);  // woods floor: 1 = fade to grass towards that edge (north, east, south, west)
uniform float edge_fade_m = 10.0;  // ...over this many metres
uniform vec2 patch_size = vec2(48.0);  // metres (set by surface_patch.gd)
// lakes near this patch (world frame): box x0, z0, x1, z1 and water level. Under the water and along the edge
// the ground turns to wet mud.
global uniform float wetness;  // 0 dry .. 1 after rain (weather.gd): darker, glossier, puddles on roads
global uniform float season_spring;  // 0-1: fresh spring grass
global uniform float season_autumn;  // 0-1: fresh fallen leaves on the woods floor
global uniform float season_dry;     // 0-1: dry, straw-coloured grass
global uniform float snow_cover;     // 0-1: how much snow lies
global uniform float frost;          // 0-1: rime on the ground now
global uniform float season_bare;    // 0-1: how many leaves have fallen (litter under the trees)
global uniform sampler2D leaf_litter : filter_linear;  // how much litter falls round here (season_life.gd)...
global uniform vec4 leaf_litter_rect;  // ...over this: x, z of its north-west corner, width, depth (metres)
uniform int lake_count = 0;
uniform vec4 lake_rect[4];
uniform float lake_level[4];
// Relief: small bumps the light picks out (tussocks, humps of litter, pebbles, cobble domes), shaded but not
// modelled, so they cost no triangles. They fade out with distance, where they would only shimmer.
uniform float bump_strength = 1.0;
uniform vec2 bump_fade_m = vec2(16.0, 42.0);  // full relief nearer than x, none beyond y
// Steep ground (grass and woods floor) turns to bare earth and stones: from slope_deg.x to slope_deg.y.
uniform vec2 slope_deg = vec2(28.0, 42.0);
// Grass dries and pales with height: from dry_height_m.x up to dry_height_m.y (world y); hollows stay lush.
uniform vec2 dry_height_m = vec2(7.0, 20.0);

varying vec3 world_pos;
varying vec2 local_uv;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_uv = UV;  // u runs across the patch, v along it: ruts follow the patch however it is turned
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

// Gradient noise, about -0.7..0.7: smoother than value noise, with no creases along the cell edges.
float gnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = dot(hash2(i) * 2.0 - 1.0, f);
	float b = dot(hash2(i + vec2(1, 0)) * 2.0 - 1.0, f - vec2(1, 0));
	float c = dot(hash2(i + vec2(0, 1)) * 2.0 - 1.0, f - vec2(0, 1));
	float d = dot(hash2(i + vec2(1, 1)) * 2.0 - 1.0, f - vec2(1, 1));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// gnoise with its slope: (value, d/dx, d/dy) from one evaluation, so relief needs no extra samples.
vec3 gnoise_d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	vec2 du = 30.0 * f * f * (f * (f - 2.0) + 1.0);
	vec2 ga = hash2(i) * 2.0 - 1.0;
	vec2 gb = hash2(i + vec2(1, 0)) * 2.0 - 1.0;
	vec2 gc = hash2(i + vec2(0, 1)) * 2.0 - 1.0;
	vec2 gd = hash2(i + vec2(1, 1)) * 2.0 - 1.0;
	float va = dot(ga, f);
	float vb = dot(gb, f - vec2(1, 0));
	float vc = dot(gc, f - vec2(0, 1));
	float vd = dot(gd, f - vec2(1, 1));
	float k = va - vb - vc + vd;
	float v = va + u.x * (vb - va) + u.y * (vc - va) + u.x * u.y * k;
	vec2 g = ga + u.x * (gb - ga) + u.y * (gc - ga) + u.x * u.y * (ga - gb - gc + gd)
		+ du * (u.yx * k + vec2(vb, vc) - va);
	return vec3(v, g);
}

// One octave of relief added to h (height in metres, then its slope along world x and z): amplitude a metres,
// frequency f per metre.
void octave(inout vec3 h, vec2 p, float f, float a) {
	vec3 n = gnoise_d(p * f);
	h += vec3(a * n.x, a * f * n.yz);
}

// A layer of stones bedded in earth: where the noise rises past a threshold it lifts into a rounded lump with
// a clear edge. Adds the relief to h and returns how much of a stone this spot is (0..1).
float stones(inout vec3 h, vec2 p, float f, float a, float threshold) {
	vec3 n = gnoise_d(p * f);
	float t = clamp((n.x - threshold) / 0.22, 0.0, 1.0);
	float s = t * t * (3.0 - 2.0 * t);
	float ds = 6.0 * t * (1.0 - t) / 0.22;
	h += vec3(a * s, a * ds * f * n.yz);
	return s;
}

// Stony ground (steep banks): two sizes of stone in rough earth. Returns the relief (xyz) and, in w, how
// stony this spot is, for the colour. fine: add the small detail (near the eye only).
// far: 0 near .. 1 far off, where single stones would only sparkle: they blur to an even stony grey.
vec4 stony(vec2 p, bool fine, float far) {
	vec3 h = vec3(0.0);
	octave(h, p + 7.0, 0.8, 0.05);
	float s = stones(h, p + 13.0, 0.9, 0.09, 0.22);
	if (far < 1.0) {
		s = max(s, stones(h, p + 31.0, 2.6, 0.035, 0.18));
	}
	s = mix(s, 0.35, far);
	if (fine) {
		octave(h, p, 7.0, 0.006);
		octave(h, p + 3.0, 19.0, 0.0025);
	}
	return vec4(h, s);
}

// Soft rounded patches, 0..1 spread evenly enough that thresholds on it give clear patches (plain fbm stays
// close to 0.5): gradient noise, each octave turned, the point nudged by a coarser noise so edges wander.
float patches(vec2 p) {
	p += vec2(gnoise(p * 0.4 + 3.1), gnoise(p * 0.4 + 8.7)) * 1.5;
	float v = 0.0;
	float a = 0.5;
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 4; i++) {
		v += a * gnoise(p);
		p = turn * p * 2.03;
		a *= 0.5;
	}
	return clamp(v * 1.6 + 0.5, 0.0, 1.0);
}

// Meadow grass: broad swathes of lusher and paler green, darker patches of clover, sun-dried straw, a few
// worn spots where the earth shows, and fine streaks of blades.
// dry: 0 lush (hollows) .. 0.5 ordinary .. 1 dry upland (paler, yellower, thinner).
vec3 grass(vec2 p, float dry) {
	float broad = patches(p * 0.05 + 41.0);
	float n = patches(p * 0.3);
	vec3 lush = vec3(0.055, 0.11, 0.03);
	vec3 pale = vec3(0.17, 0.19, 0.065);
	vec3 col = mix(lush, pale, clamp(broad * 0.75 + n * 0.45 - 0.2, 0.0, 1.0));
	col = mix(col, vec3(0.045, 0.095, 0.045), smoothstep(0.45, 0.85, patches(p * 0.7 + 7.0)) * 0.6);   // clover
	col = mix(col, vec3(0.22, 0.19, 0.09), smoothstep(0.55, 0.95, patches(p * 0.9 + 17.0)) * 0.5);    // dry straw
	col = mix(col, vec3(0.15, 0.115, 0.07), smoothstep(0.72, 1.0, patches(p * 0.5 + 53.0)) * 0.6); // worn earth
	// the seasons: fresh in spring, drying to straw in swathes from late summer on
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(0.30, 0.50, 0.10) * (lum / 0.396) * 1.1, season_spring * 0.35);
	float sdry = clamp(season_dry * (0.6 + 0.8 * patches(p * 0.08 + 71.0)), 0.0, 1.0);
	col = mix(col, vec3(0.70, 0.60, 0.36) * (lum / 0.604) * 1.2, sdry * 0.65);
	col *= mix(vec3(0.82, 1.0, 0.84), vec3(1.0), smoothstep(0.0, 0.5, dry));            // lush in the hollows
	col = mix(col, col * vec3(1.32, 1.10, 0.72) + vec3(0.012, 0.008, 0.0), smoothstep(0.5, 1.0, dry));  // dry uplands
	float blades = fbm(vec2(p.x * 9.0, p.y * 3.5)) * 0.6 + fbm(vec2(p.x * 3.5, p.y * 9.0) + 5.0) * 0.4;
	return col * (0.8 + 0.4 * blades);
}

// Dark earth under a mat of fallen leaves, with cushions of moss and the odd patch of thin grass.
// Fallen leaves on the grass: each its own shade of gold, orange, rust or brown, darker as they lie.
vec3 litter_leaves(vec2 p, float fresh) {
	vec2 g = p * 10.0;
	vec2 cell = floor(g);
	float f1 = 8.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			float d = length(g - (c + hash2(c)));
			if (d < f1) {
				f1 = d;
				id = c;
			}
		}
	}
	float h = hash(id);
	vec3 leaf = mix(vec3(0.27, 0.16, 0.05), vec3(0.32, 0.11, 0.04), step(0.6, h));
	leaf = mix(leaf, vec3(0.36, 0.26, 0.07), step(0.85, h));
	leaf = mix(leaf * 0.45, leaf, fresh);  // old leaves brown and dark
	return leaf * (0.75 + 0.25 * smoothstep(0.6, 0.0, f1));
}

// How much of the ground at `p` is under fallen leaves now: under the broadleaves (the litter map), as they fall
// in autumn, lying through the winter and gone by late spring.
float litter_at(vec2 p) {
	if (leaf_litter_rect.z <= 0.0) {
		return 0.0;
	}
	vec2 uv = (p - leaf_litter_rect.xy) / leaf_litter_rect.zw;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return 0.0;
	}
	float under = texture(leaf_litter, uv).r;
	float fallen = clamp(season_bare * 1.3 + season_autumn * 0.2, 0.0, 1.0) * (1.0 - season_spring * 0.9);
	float broken = (patches(p * 0.35 + 13.0) - 0.5) * 0.8 + (patches(p * 1.3 + 3.0) - 0.5) * 0.4;
	return smoothstep(0.25, 0.85, min(under, 1.2) * fallen + broken);
}

vec3 woods_floor(vec2 p, float dry) {
	vec3 earth = mix(vec3(0.075, 0.055, 0.035), vec3(0.13, 0.095, 0.06), fbm(p * 1.1));
	// leaves: small cells, each a leaf of its own shade of brown, ochre or rust
	vec2 g = p * 9.0;
	vec2 cell = floor(g);
	float f1 = 8.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			float d = length(g - (c + hash2(c)));
			if (d < f1) {
				f1 = d;
				id = c;
			}
		}
	}
	float h = hash(id);
	vec3 leaf = mix(vec3(0.20, 0.12, 0.05), vec3(0.30, 0.20, 0.08), h);
	leaf = mix(leaf, vec3(0.25, 0.10, 0.04), step(0.82, h));  // a few rusty ones
	leaf = mix(leaf, leaf * vec3(1.7, 1.25, 0.8), season_autumn * step(0.45, fract(h * 5.3)));  // this year's
	leaf *= 0.7 + 0.3 * smoothstep(0.55, 0.0, f1);              // darker between leaves
	float litter = smoothstep(0.35, 0.6, fbm(p * 0.5 + 2.0));    // drifts of litter, bare earth between
	vec3 col = mix(earth, leaf, 0.35 + 0.6 * litter);
	vec3 moss = mix(vec3(0.07, 0.11, 0.03), vec3(0.13, 0.17, 0.05), fbm(p * 3.0));
	col = mix(col, moss, smoothstep(0.62, 0.78, fbm(p * 0.4 + 11.0)) * 0.85);
	col = mix(col, grass(p, dry) * vec3(0.8, 0.72, 0.6), smoothstep(0.68, 0.82, fbm(p * 0.3 + 23.0)) * 0.5);
	return col * (0.85 + 0.3 * fbm(p * 13.0));
}

// Bare banks: earth with stones bedded in it (stone: how much of a stone this spot is), a hint of what the
// level ground around is (base) left in the earth.
vec3 scree(vec2 p, float stone, vec3 base) {
	vec3 earth = mix(vec3(0.10, 0.078, 0.052), vec3(0.165, 0.13, 0.088), fbm(p * 1.4 + 3.0));
	earth = mix(earth, base, 0.3);
	vec3 rock = mix(vec3(0.19, 0.185, 0.17), vec3(0.30, 0.29, 0.265), fbm(p * 0.9 + 61.0));
	rock *= 0.85 + 0.3 * fbm(p * 6.0);
	rock = mix(rock, vec3(0.11, 0.14, 0.055), smoothstep(0.55, 0.8, fbm(p * 0.5 + 19.0)) * 0.5);  // moss
	return mix(earth, rock, stone);
}

void fragment() {
	vec2 p = world_pos.xz;
	vec3 n_geo = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);  // the ground's own slope, world frame
	float fade = 1.0 - smoothstep(bump_fade_m.x, bump_fade_m.y, length(VERTEX));
	bool fine = fade > 0.0;
	vec3 h = vec3(0.0);   // relief: height (m) and its slope along world x and z
	float shape = 0.0;    // relief that follows the patch (cobbles, ruts): bumped through screen derivatives
	vec3 col;
	float rough = 0.95;
	if (kind == 1) {
		// Voronoi cobbles: F2 - F1 is small near cell borders, which become the mortar gaps.
		vec2 g = p / stone_size;
		vec2 cell = floor(g);
		float f1 = 8.0;
		float f2 = 8.0;
		vec2 id = vec2(0.0);
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 c = cell + vec2(float(x), float(y));
				vec2 pt = c + 0.15 + 0.7 * hash2(c);
				float d = length(g - pt);
				if (d < f1) {
					f2 = f1;
					f1 = d;
					id = c;
				} else if (d < f2) {
					f2 = d;
				}
			}
		}
		float edge = smoothstep(0.02, 0.08, f2 - f1);
		float tone = hash(id);
		vec3 stone = mix(vec3(0.13, 0.12, 0.105), vec3(0.24, 0.215, 0.18), tone);
		stone *= 0.8 + 0.35 * fbm(p * 6.0);
		stone = mix(stone, vec3(0.20, 0.22, 0.14), smoothstep(0.7, 0.9, fbm(p * 0.6 + 5.0)) * 0.35);  // patches of moss
		vec3 gap = vec3(0.07, 0.065, 0.055) + 0.03 * fbm(p * 3.0);
		col = mix(gap, stone, edge);
		rough = mix(1.0, 0.8, edge);
		shape = 0.012 * edge + 0.01 * (1.0 - smoothstep(0.0, 0.7, f1));  // each stone a low dome above the mortar
		if (fine) {
			octave(h, p, 11.0, 0.0015);
		}
	} else if (kind == 2) {
		float n = fbm(p * 1.3);
		col = mix(vec3(0.16, 0.115, 0.075), vec3(0.25, 0.19, 0.12), n);
		// two wheel ruts 0.8 m either side of the patch's centre line, running along its length
		float across = abs(local_uv.x - 0.5) * patch_width;
		float rut = 1.0 - smoothstep(0.15, 0.35, abs(across - 0.8));
		col *= 1.0 - rut_strength * rut;
		col *= 0.85 + 0.3 * fbm(p * 9.0);
		col = mix(col, vec3(0.13, 0.17, 0.07), smoothstep(0.65, 0.85, fbm(p * 0.8 + 3.0)) * 0.4);  // tufts of grass
		shape = -0.2 * rut_strength * rut;  // the ruts sunk a few centimetres
		if (fine) {
			// trodden earth: low humps, pebbles, grit
			octave(h, p, 2.5, 0.012);
			float pebble = stones(h, p + 3.0, 6.5, 0.01, 0.3);
			col = mix(col, col * 1.25 + vec3(0.02), pebble * 0.6);
			octave(h, p + 9.0, 16.0, 0.0025);
		}
	} else {
		// grass and woods floor: big slow swathes (about 150 m) a little brighter or darker and drier or
		// lusher; dry uplands, lush hollows; bare stony earth on steep banks
		float macro = gnoise(p * 0.0065 + 91.0) + 0.5 * gnoise(p * 0.017 + 47.0);
		float y = world_pos.y;
		float dry = clamp(0.5 + 0.5 * smoothstep(dry_height_m.x, dry_height_m.y, y)
			- 0.5 * (1.0 - smoothstep(-2.0, 3.0, y)) + 0.35 * macro, 0.0, 1.0);
		float c_full = cos(radians(slope_deg.y));
		float c_start = cos(radians(slope_deg.x));
		float steep = 1.0 - smoothstep(c_full, c_start, n_geo.y + (fbm(p * 0.3 + 5.0) - 0.5) * 0.08);
		if (kind == 3) {
			col = woods_floor(p, dry);
			// spring: bluebells in drifts, a blue haze over the litter
			if (season_spring > 0.3) {
				float drift = smoothstep(0.45, 0.65, patches(p * 0.07 + 61.0));
				float bells = drift * (0.55 + 0.45 * step(0.4, hash(floor(p * 12.0)))) * smoothstep(0.4, 0.9, season_spring);
				col = mix(col, vec3(0.20, 0.19, 0.45) * (0.8 + 0.4 * fbm(p * 5.0)), bells * 0.7);
			}
			// metres from each edge whose neighbour is grass: north (-z, v = 0), east (+x, u = 1), south, west
			vec2 m = local_uv * patch_size;
			float d = 1e6;
			if (grass_edges.x > 0.5) { d = min(d, m.y); }
			if (grass_edges.y > 0.5) { d = min(d, patch_size.x - m.x); }
			if (grass_edges.z > 0.5) { d = min(d, patch_size.y - m.y); }
			if (grass_edges.w > 0.5) { d = min(d, m.x); }
			// a ragged line, not a ruler-straight one
			float t = smoothstep(0.0, edge_fade_m, d + (fbm(p * 0.25 + 9.0) - 0.5) * edge_fade_m * 0.8);
			col = mix(grass(p, dry), col, t);
			rough = mix(0.95, 0.9, t);
			if (fine) {
				// humps of litter and roots, then leaves
				octave(h, p, 1.1, 0.05);
				octave(h, p + 5.0, 4.5, 0.016);
				octave(h, p + 9.0, 12.0, 0.005);
			}
		} else {
			col = grass(p, dry);
			// spring: clumps of daffodils, here and there
			if (season_spring > 0.3) {
				float clump = smoothstep(0.72, 0.8, patches(p * 0.12 + 29.0));
				float bloom = step(0.9, hash(floor(p * 7.0))) * clump * smoothstep(0.3, 0.8, season_spring);
				col = mix(col, mix(vec3(0.85, 0.72, 0.08), vec3(0.92, 0.88, 0.62), step(0.5, hash(floor(p * 7.0) + 3.0))), bloom);
			}
			float lit = litter_at(p);
			col = mix(col, litter_leaves(p, season_autumn), lit * 0.75);
			if (fine) {
				// tussocks, then clumps, then blades
				octave(h, p, 1.7, 0.05);
				octave(h, p + 5.0, 5.3, 0.022);
				octave(h, p + 9.0, 14.0, 0.008);
			}
		}
		col *= 1.0 + 0.09 * macro;
		if (steep > 0.0) {
			vec4 st = stony(p, fine, smoothstep(30.0, 90.0, length(VERTEX)));
			col = mix(col, scree(p, st.w, col), steep);
			rough = mix(rough, mix(0.95, 0.8, st.w), steep);
			h = mix(h, st.xyz, steep);
		}
	}
	// shade the relief a little: hollows darker, tops lighter (near the eye, where it shows)
	col *= 1.0 + clamp(h.x * 3.0, -0.15, 0.15) * fade;
	bool trodden = kind == 1 || kind == 2;
	float glint = 0.0;  // ice crystals in frost and snow: a few tiny tilted mirrors that catch the sun
	vec2 glint_tilt = vec2(0.0);
	if (frost > 0.0 || snow_cover > 0.0) {
		vec2 gc = floor(p * 30.0);
		glint = step(0.985, hash(gc + 0.5)) * fade;
		glint_tilt = (hash2(gc + 1.7) - 0.5) * 1.4;
	}
	if (frost > 0.0) {
		col = mix(col, vec3(0.74, 0.79, 0.85), frost * (trodden ? 0.2 : 0.5) * (0.6 + 0.4 * fbm(p * 7.0 + 3.0)));
	}
	if (snow_cover > 0.0) {
		// drifts thicker and thinner, none on the steep banks; on the ways it is trodden thin down the middle
		float lie = snow_cover * smoothstep(0.55, 0.85, n_geo.y);
		float snow = smoothstep(-0.08, 0.08, lie * 1.3 - patches(p * 0.12 + 5.0) * 0.9 - 0.08);
		vec3 white = vec3(0.86, 0.89, 0.94) * (0.93 + 0.07 * fbm(p * 3.0));
		if (trodden) {
			float tread = patches(p * 0.6 + 11.0);
			float edge = kind == 2 ? smoothstep(0.55, 0.95, abs(local_uv.x - 0.5) * 2.0 + (tread - 0.5) * 0.35) : 0.0;
			snow *= mix(mix(0.35, 0.8, tread), 1.0, edge);
			white = mix(white, col * 1.4 + vec3(0.12), 0.35 * (1.0 - edge));  // trodden, a little dirty
		}
		col = mix(col, white, snow);
		rough = mix(rough, 0.6, snow);
		h *= 1.0 - 0.75 * snow;  // the snow smooths the small bumps
		shape *= 1.0 - 0.75 * snow;
		glint *= max(snow, trodden ? 0.0 : frost);
	} else {
		glint *= trodden ? 0.0 : frost;
	}
	rough = mix(rough, 0.04, glint);
	float flat_water = 0.0;  // where water lies the relief is drowned
	for (int i = 0; i < 4; i++) {
		if (i >= lake_count) {
			break;
		}
		vec4 r = lake_rect[i];
		if (p.x >= r.x && p.x <= r.z && p.y >= r.y && p.y <= r.w) {
			float depth = lake_level[i] - world_pos.y;
			vec3 mud = mix(vec3(0.09, 0.075, 0.05), vec3(0.15, 0.13, 0.09), fbm(p * 2.0 + 31.0));
			col = mix(col, col * 0.6, smoothstep(-0.6, -0.05, depth));  // damp ground along the edge
			col = mix(col, mud, smoothstep(-0.1, 0.25, depth));
			rough = mix(rough, 0.85, smoothstep(-0.4, 0.0, depth));
			flat_water = max(flat_water, smoothstep(-0.1, 0.25, depth) * 0.7);
		}
	}
	if (wetness > 0.0) {
		// wet: soil and stone darken and shine; grass darkens a little. Puddles stand in the hollows of
		// roads and cobbles.
		bool hard = kind == 1 || kind == 2;
		col *= 1.0 - wetness * (hard ? 0.38 : 0.18);
		rough = mix(rough, rough * (hard ? 0.35 : 0.75), wetness);
		if (hard) {
			float hollow = patches(p * 0.45 + 17.0);
			float puddle = smoothstep(0.70, 0.76, hollow) * smoothstep(0.4, 1.0, wetness);
			col = mix(col, col * 0.45, puddle);
			rough = mix(rough, 0.03, puddle);
			flat_water = max(flat_water, puddle);
		}
	}
	// the relief bends the ground's normal: the analytic slopes along world x and z, and the patch-shaped
	// relief through screen derivatives (surface gradient)
	float k = bump_strength * fade * (1.0 - flat_water);
	vec3 n = n_geo + vec3(-h.y, 0.0, -h.z) * k + vec3(glint_tilt.x, 0.0, glint_tilt.y) * glint;
	vec3 dpdx = dFdx(world_pos);
	vec3 dpdy = dFdy(world_pos);
	float dsx = dFdx(shape);
	float dsy = dFdy(shape);
	vec3 r1 = cross(dpdy, n_geo);
	vec3 r2 = cross(n_geo, dpdx);
	float det = dot(dpdx, r1);
	if (abs(det) > 1e-10) {
		n -= sign(det) * (dsx * r1 + dsy * r2) / abs(det) * k;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n), 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = rough;
}
