// The mist lying low over the ground (world.gd _build_mist): a volumetric fog in a box that goes round with
// the camera. It hugs the ground in a thin layer and pools deeper in the hollows and over the water, up to a
// little above the ground smoothed over a few tens of metres, and drifts in slow wisps. How much there is
// (`amount`) follows the time of day, the weather and the wind (world.gd _set_light).
shader_type fog;

uniform sampler2D ground : filter_linear_mipmap, repeat_disable;  // R: the ground (or water) height, 2 m a pixel
uniform vec4 ground_rect = vec4(0.0, 0.0, 1.0, 1.0);  // where `ground` lies: x0, z0, width, depth (metres)
uniform float amount = 0.0;  // 0 none .. 1 a still summer dawn's
uniform float density = 0.25;
uniform float thin_m = 0.5;  // the layer over all the ground
uniform float pool_m = 0.6;  // in a hollow it fills to this above the smoothed ground
uniform float soft_m = 0.9;  // its top fades out over this
uniform float high_from = 3.0;  // ground above this height (metres) holds less mist...
uniform float high_to = 9.0;    // ...and above this none
uniform vec3 colour : source_color = vec3(0.92, 0.94, 0.97);

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float gnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = dot(hash2(i) * 2.0 - 1.0, f);
	float b = dot(hash2(i + vec2(1, 0)) * 2.0 - 1.0, f - vec2(1, 0));
	float c = dot(hash2(i + vec2(0, 1)) * 2.0 - 1.0, f - vec2(0, 1));
	float d = dot(hash2(i + vec2(1, 1)) * 2.0 - 1.0, f - vec2(1, 1));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fog() {
	vec3 p = WORLD_POSITION;
	vec2 uv = (p.xz - ground_rect.xy) / ground_rect.zw;
	float inside = smoothstep(0.0, 0.03, min(uv.x, uv.y)) * smoothstep(0.0, 0.03, min(1.0 - uv.x, 1.0 - uv.y));
	if (amount <= 0.0 || inside <= 0.0) {
		DENSITY = 0.0;
	} else {
		float g = textureLod(ground, uv, 0.0).r;
		float smooth_g = textureLod(ground, uv, 4.0).r;  // averaged over 32 m
		float top = max(g + thin_m, smooth_g + pool_m);
		float d = 1.0 - smoothstep(top - soft_m, top, p.y);
		d *= 1.0 - smoothstep(high_from, high_to, g);
		// wisps, drifting slowly
		vec2 q = p.xz * 0.07 + vec2(TIME * 0.02, TIME * 0.008);
		float n = gnoise(q) + 0.5 * gnoise(q * 2.3 + vec2(5.2, 1.3) + p.y * 0.3);
		d *= clamp(0.75 + n * 0.9, 0.15, 1.5);
		DENSITY = density * amount * d * inside;
		ALBEDO = colour;
	}
}
