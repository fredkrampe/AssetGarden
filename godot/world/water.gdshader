// Lake and stream water (world.gd _build_lakes, stream_water.gd): a surface with small moving ripples. What lies under it shows
// through, bent a little by the ripples and tinted darker the deeper it is; a pale line marks the very edge.
// The sky's reflection comes from the low roughness. Drawn in the transparent pass (it reads the screen
// and the depth buffer behind it).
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

varying vec3 world_pos;
varying vec2 stream_uv;  // streams: metres across, metres downstream

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

float waves(vec2 p, float t) {
	return noise(p * 0.9 + t * vec2(0.06, 0.035)) + 0.5 * noise(p * 2.3 - t * vec2(0.05, 0.08))
			+ 0.25 * noise(p * 5.1 + t * vec2(-0.09, 0.07));
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	stream_uv = UV;
}

void fragment() {
	// a stream's ripples are carried downstream, stretched along the flow; a lake's drift slowly
	vec2 p = flow > 0.0 ? vec2(stream_uv.x * 1.6, (stream_uv.y - TIME * flow) * 0.7) : world_pos.xz;
	float e = 0.05;
	float h = waves(p, TIME);
	vec3 n_world = normalize(vec3((h - waves(p + vec2(e, 0.0), TIME)) / e * ripple * 0.1, 1.0,
			(h - waves(p + vec2(0.0, e), TIME)) / e * ripple * 0.1));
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

	ALBEDO = deep_color * fade + vec3(0.5) * edge * 0.25;
	EMISSION = under * (1.0 - fade);
	ROUGHNESS = 0.04;
	METALLIC = 0.0;
	SPECULAR = 0.5;
	ALPHA = feather_m > 0.0 ? smoothstep(0.0, feather_m, thickness) : 1.0;
}
