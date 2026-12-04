// Lake and stream water (world.gd _build_lakes, stream_water.gd): a surface with small moving ripples. What lies under it shows
// through, bent a little by the ripples and tinted darker the deeper it is; a pale line marks the very edge.
// The ripples follow the wind (the wind_strength global): a lake lies glassy in a still dawn or fog, ruffles in
// a breeze and is choppy in a blustery wind, with gusts darkening it in bands; a stream always ripples a
// little from its flow. In rain (the rain_amount global) drops ring the surface.
// The sky's reflection comes from the low roughness; banks, trees and crags are mirrored by marching the
// reflected view ray through the depth buffer (screen-space: what is off screen is not reflected, and the
// mirror fades out towards the screen's edges). Drawn in the transparent pass (it reads the screen and the
// depth buffer behind it).
// In deep winter still water freezes over (the ice global, seasons.gd): grey-blue ice, cloudy and cracked,
// snow lying on it in patches; streams keep running.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, specular_schlick_ggx;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform vec3 deep_color : source_color = vec3(0.025, 0.07, 0.075);
uniform vec3 shallow_tint : source_color = vec3(0.75, 0.85, 0.78);
uniform float murk = 1.1;          // how fast the bottom fades with depth (per metre)
uniform float ripple = 0.35;       // ripple strength
uniform float refraction = 0.015;  // how far the ripples bend what is under the water
uniform float flow = 0.0;          // streams: how fast the ripples run downstream (m/s); 0 for still water
uniform float edge_m = 0.12;       // the pale line at the edge: where the water is shallower than this
uniform float feather_m = 0.0;     // fade the surface out where it is shallower than this, so the shore line is soft
uniform float still = 0.1;         // a lake's ripples in a dead calm, against a breeze's (streams: stream_water.gd)
uniform float rings = 0.5;         // how strongly rain drops ring the surface
uniform float mirror = 1.0;        // reflections of the banks, trees and crags (0 = the sky's only)
uniform float mirror_m = 50.0;     // ...up to this far along the reflected ray

global uniform float wind_strength;  // 0 still .. 1 a breeze .. 2 blustery (world.gd)
global uniform vec2 wind_direction;
global uniform float rain_amount;    // 0 dry .. 1 pouring (world.gd)
global uniform float ice;            // 0 open water .. 1 frozen over (still water only)
global uniform float snow_cover;     // 0-1: how much snow lies (some of it on the ice)

const float WAVE_SLOPE = 0.14;  // the slope the ripples come to at `ripple` 1

varying vec3 world_pos;
varying vec2 stream_uv;  // streams: metres across, metres downstream

// hashes without sin(), which loses precision on some GPUs and made the ripples blocky
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

// gradient noise at `p` (x) and its slope (yz), smooth to the second derivative so the light it catches is
// rounded, with no creases along the cells
vec3 noise_d(vec2 p) {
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
	return vec3(va + u.x * (vb - va) + u.y * (vc - va) + u.x * u.y * k,
			ga + u.x * (gb - ga) + u.y * (gc - ga) + u.x * u.y * (ga - gb - gc + gd) + du * (u.yx * k + vec2(vb, vc) - va));
}

// the ripples' slope at `p`: three sizes of wavelet drifting different ways
vec2 waves(vec2 p, float t) {
	return noise_d(p * 0.9 + t * vec2(0.06, 0.035)).yz * 0.9
			+ noise_d(p * 2.3 - t * vec2(0.05, 0.08)).yz * 0.5 * 2.3
			+ noise_d(p * 5.1 + t * vec2(-0.09, 0.07)).yz * 0.25 * 5.1;
}

// The slope (x, z) and the crest (z: 0-1, catching the light) of the rings that rain drops make on the water at `p` (metres), one drop at a time in each
// `cell`-metre cell, spreading out and dying away; fewer cells hold drops in lighter rain.
vec3 drop_rings(vec2 p, float t, float cell, float seed) {
	vec2 c = floor(p / cell);
	float phase = hash(c + seed);
	float cycle = t * 1.3 + phase;  // a drop about every 0.8 s
	float n = floor(cycle);
	float age = cycle - n;
	vec2 rnd = vec2(hash(c + n * 0.37 + seed), hash(c - n * 0.61 + seed * 1.7));
	if (hash(c + n * 1.13 + seed * 3.1) > rain_amount) {
		return vec3(0.0);
	}
	vec2 centre = (c + 0.3 + 0.4 * rnd) * cell;
	vec2 off = p - centre;
	float dist = length(off);
	float x = dist - age * cell * 0.35;  // the ring spreads to under half the cell, so it never crosses into the next
	float width = 0.025 + 0.035 * age;
	float bump = exp(-x * x / (width * width));
	float fade = (1.0 - age) * (1.0 - age);
	return vec3((dist > 0.0001 ? off / dist : vec2(0.0)) * -2.0 * x / width * bump * fade, bump * fade);
}

// view-space depth (z) of the scene in the depth buffer at screen point `uv`
float scene_z(sampler2D depth, vec2 uv, mat4 inv_proj) {
	vec4 p = inv_proj * vec4(uv * 2.0 - 1.0, texture(depth, uv).r, 1.0);
	return p.z / p.w;
}

vec2 to_screen(vec3 v, mat4 proj) {
	vec4 c = proj * vec4(v, 1.0);
	return c.xy / c.w * 0.5 + 0.5;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	stream_uv = UV;
}

void fragment() {
	// a stream's ripples are carried downstream, stretched along the flow; a lake's drift slowly
	vec2 p = flow > 0.0 ? vec2(stream_uv.x * 1.6, (stream_uv.y - TIME * flow) * 0.7) : world_pos.xz;
	// how much the wind ruffles it: still, a breeze (as `ripple` says), more when blustery, more in a gust
	float w = max(wind_strength, 0.0);
	float gust = 0.7 + 0.6 * clamp(0.5 + 0.5 * sin(0.4 * (dot(world_pos.xz, wind_direction) - 3.0 * TIME)
			+ 1.3 * sin(0.07 * dot(world_pos.xz, vec2(-wind_direction.y, wind_direction.x)))), 0.0, 1.0);
	float calm = flow > 0.0 ? 0.6 : still;
	float ruffle = mix(calm, 1.0, clamp(w, 0.0, 1.0) * mix(1.0, gust, clamp(w, 0.0, 1.0))) + 0.7 * max(w - 1.0, 0.0) * gust;
	vec2 slope = -waves(p, TIME) * ripple * WAVE_SLOPE * ruffle;
	// ice: it closes in from the shallows and in patches as it forms
	float frozen = 0.0;
	if (ice > 0.0 && flow <= 0.0) {
		frozen = smoothstep(0.0, 0.15, ice * 1.4 - hash(floor(world_pos.xz * 0.35)) * 0.4 - 0.05);
		slope *= 1.0 - frozen;
	}
	// rain: the rings near by; farther off, where they would be finer than a pixel, the surface only dulls
	float px = length(fwidth(world_pos.xz));
	float near = 1.0 - smoothstep(0.02, 0.07, px);
	float crest = 0.0;
	if (rain_amount > 0.01 && near > 0.0) {
		vec3 r = (drop_rings(world_pos.xz, TIME, 0.7, 0.0) + drop_rings(world_pos.xz + 0.33, TIME * 1.11, 0.7, 7.3)) * near;
		slope += r.xy * rings;
		crest = r.z * rings;
	}
	vec3 n_world = normalize(vec3(slope.x, 1.0, slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);

	// how much water lies between the surface and what is behind it, along the view
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	behind.xyz /= behind.w;
	float thickness = max(0.0, VERTEX.z - behind.z);

	vec2 bent = SCREEN_UV + n_world.xz * refraction * clamp(thickness, 0.0, 1.0);
	vec3 under = texture(screen_tex, bent).rgb * shallow_tint;
	float fade = 1.0 - exp(-thickness * murk);
	float edge = 1.0 - smoothstep(0.0, edge_m, thickness);

	// the mirror: march the reflected ray out from the surface, steps growing as it goes; where it passes
	// just behind something in the depth buffer it has met it: home in, and take the colour there
	vec3 view_dir = normalize(VERTEX);
	vec3 n_mirror = normalize((VIEW_MATRIX * vec4(normalize(vec3(slope.x * 0.6, 1.0, slope.y * 0.6)), 0.0)).xyz);
	vec3 ray = reflect(view_dir, n_mirror);
	float hit = 0.0;
	vec3 seen = vec3(0.0);
	if (mirror > 0.0) {
		float t = 0.2;
		vec3 prev = VERTEX;
		for (int i = 0; i < 26; i++) {
			t *= 1.24;
			vec3 pos = VERTEX + ray * t;
			if (pos.z >= -0.05 || t > mirror_m) {
				break;
			}
			vec2 uv = to_screen(pos, PROJECTION_MATRIX);
			if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
				break;
			}
			float behind_by = scene_z(depth_tex, uv, INV_PROJECTION_MATRIX) - pos.z;
			if (behind_by > 0.0) {
				if (behind_by < 0.4 + t * 0.12) {
					vec3 a = prev;
					vec3 b = pos;
					for (int j = 0; j < 5; j++) {
						vec3 m = (a + b) * 0.5;
						if (scene_z(depth_tex, to_screen(m, PROJECTION_MATRIX), INV_PROJECTION_MATRIX) > m.z) {
							b = m;
						} else {
							a = m;
						}
					}
					vec2 at = to_screen(b, PROJECTION_MATRIX);
					seen = textureLod(screen_tex, at, 0.0).rgb;
					vec2 e = smoothstep(vec2(0.0), vec2(0.07), at) * smoothstep(vec2(0.0), vec2(0.07), 1.0 - at);
					hit = e.x * e.y * (1.0 - smoothstep(0.7 * mirror_m, mirror_m, t)) * mirror;
				}
				break;  // behind something too thick to be what it sees (a ray passing behind a trunk): give up
			}
			prev = pos;
		}
	}
	float cos_v = clamp(dot(-view_dir, n_mirror), 0.0, 1.0);
	float fresnel = 0.02 + 0.98 * pow(1.0 - cos_v, 5.0);

	ALBEDO = deep_color * fade + vec3(0.5) * edge * 0.25 + vec3(0.18) * crest;
	EMISSION = under * (1.0 - fade) + seen * fresnel * hit;
	ROUGHNESS = mix(0.04, 0.12, rain_amount * (1.0 - near * 0.5));
	METALLIC = 0.0;
	SPECULAR = 0.5 * (1.0 - hit);  // where the mirror found the banks, Godot's sky reflection gives way to it
	ALPHA = feather_m > 0.0 ? smoothstep(0.0, feather_m, thickness) : 1.0;
	if (frozen > 0.0) {
		vec2 q = world_pos.xz;
		// cloudy grey-blue, darker where it is clear and thick, with pale cracks between plates
		vec2 cell = floor(q * 0.9);
		float f1 = 8.0;
		float f2 = 8.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 c = cell + vec2(float(x), float(y));
				float dd = length(q * 0.9 - (c + hash2(c)));
				if (dd < f1) { f2 = f1; f1 = dd; } else if (dd < f2) { f2 = dd; }
			}
		}
		float crack = 1.0 - smoothstep(0.0, 0.05, f2 - f1);
		float cloud = hash(floor(q * 3.0)) * 0.15 + 0.5 + 0.35 * sin(q.x * 0.7 + sin(q.y * 0.5) * 2.0) * 0.3;
		vec3 ice_col = mix(vec3(0.12, 0.18, 0.23), vec3(0.42, 0.50, 0.57), cloud) + crack * 0.22;
		float snow = smoothstep(0.5, 0.62, hash(floor(q * 0.25)) * 0.6 + cloud * 0.5 - 0.75 + snow_cover * 0.55);
		ice_col = mix(ice_col, vec3(0.86, 0.89, 0.94), snow);
		ALBEDO = mix(ALBEDO, ice_col, frozen);
		EMISSION *= 1.0 - frozen;
		ROUGHNESS = mix(ROUGHNESS, mix(0.18, 0.6, snow), frozen);
		SPECULAR = mix(SPECULAR, 0.5, frozen);
		ALPHA = mix(ALPHA, 1.0, frozen);
	}
}
