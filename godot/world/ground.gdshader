// Placeholder ground surfaces, drawn in world space so neighbouring patches (and sections) line up seamlessly.
// kind: 0 grass, 1 cobbles, 2 dirt road. To be replaced by tileable textures from the pipeline later.
shader_type spatial;

uniform int kind = 0;
uniform float stone_size = 0.22;  // cobble spacing, metres
uniform float patch_width = 6.0;  // metres across the patch (set by surface_patch.gd), for the wheel ruts
uniform float rut_strength = 0.25;  // dirt roads: how dark the two wheel ruts are (0 = none, e.g. footpaths)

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
	} else {
		float n = fbm(p * 0.35);
		float fine = fbm(p * 7.0);
		col = mix(vec3(0.07, 0.12, 0.035), vec3(0.13, 0.19, 0.055), n);
		col = mix(col, vec3(0.19, 0.17, 0.08), smoothstep(0.62, 0.8, fbm(p * 0.9 + 17.0)) * 0.5);
		col *= 0.85 + 0.3 * fine;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
}
