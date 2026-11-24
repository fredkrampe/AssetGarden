// Placeholder ground surfaces, drawn in world space so neighbouring patches (and sections) line up seamlessly.
// kind: 0 grass, 1 cobbles, 2 dirt road, 3 woods floor (earth, leaf litter, moss; fades to grass at the
// tile edges listed in grass_edges, where the neighbour is not woods). To be replaced by tileable textures from the pipeline later.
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
uniform int lake_count = 0;
uniform vec4 lake_rect[4];
uniform float lake_level[4];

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

vec3 grass(vec2 p) {
	float n = fbm(p * 0.35);
	vec3 col = mix(vec3(0.07, 0.12, 0.035), vec3(0.13, 0.19, 0.055), n);
	col = mix(col, vec3(0.19, 0.17, 0.08), smoothstep(0.62, 0.8, fbm(p * 0.9 + 17.0)) * 0.5);
	return col * (0.85 + 0.3 * fbm(p * 7.0));
}

// Dark earth under a mat of fallen leaves, with cushions of moss and the odd patch of thin grass.
vec3 woods_floor(vec2 p) {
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
	leaf *= 0.7 + 0.3 * smoothstep(0.55, 0.0, f1);              // darker between leaves
	float litter = smoothstep(0.35, 0.6, fbm(p * 0.5 + 2.0));    // drifts of litter, bare earth between
	vec3 col = mix(earth, leaf, 0.35 + 0.6 * litter);
	vec3 moss = mix(vec3(0.07, 0.11, 0.03), vec3(0.13, 0.17, 0.05), fbm(p * 3.0));
	col = mix(col, moss, smoothstep(0.62, 0.78, fbm(p * 0.4 + 11.0)) * 0.85);
	col = mix(col, grass(p) * vec3(0.8, 0.72, 0.6), smoothstep(0.68, 0.82, fbm(p * 0.3 + 23.0)) * 0.5);
	return col * (0.85 + 0.3 * fbm(p * 13.0));
}

void fragment() {
	vec2 p = world_pos.xz;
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
	} else if (kind == 2) {
		float n = fbm(p * 1.3);
		col = mix(vec3(0.16, 0.115, 0.075), vec3(0.25, 0.19, 0.12), n);
		// two wheel ruts 0.8 m either side of the patch's centre line, running along its length
		float across = abs(local_uv.x - 0.5) * patch_width;
		float rut = 1.0 - smoothstep(0.15, 0.35, abs(across - 0.8));
		col *= 1.0 - rut_strength * rut;
		col *= 0.85 + 0.3 * fbm(p * 9.0);
		col = mix(col, vec3(0.13, 0.17, 0.07), smoothstep(0.65, 0.85, fbm(p * 0.8 + 3.0)) * 0.4);  // tufts of grass
	} else if (kind == 3) {
		col = woods_floor(p);
		// metres from each edge whose neighbour is grass: north (-z, v = 0), east (+x, u = 1), south, west
		vec2 m = local_uv * patch_size;
		float d = 1e6;
		if (grass_edges.x > 0.5) { d = min(d, m.y); }
		if (grass_edges.y > 0.5) { d = min(d, patch_size.x - m.x); }
		if (grass_edges.z > 0.5) { d = min(d, patch_size.y - m.y); }
		if (grass_edges.w > 0.5) { d = min(d, m.x); }
		// a ragged line, not a ruler-straight one
		float t = smoothstep(0.0, edge_fade_m, d + (fbm(p * 0.25 + 9.0) - 0.5) * edge_fade_m * 0.8);
		col = mix(grass(p), col, t);
		rough = mix(0.95, 0.9, t);
	} else {
		col = grass(p);
	}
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
		}
	}
	ALBEDO = col;
	ROUGHNESS = rough;
}
