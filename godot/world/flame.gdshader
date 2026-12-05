shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The balloon's burner flame (flight.gd): a cone (a CylinderMesh LENGTH long, centred, its narrow end up),
// `up` 0 at the jet and 1 at the tip. Blue at the jet, then
// yellow and orange, licking and flickering, fading out towards the tip; `fire` 0..1 is how hard it blasts.

uniform float fire = 0.0;
const float LENGTH = 2.0;
varying float up;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	// the cone stretches with the blast and wavers
	up = VERTEX.y / LENGTH + 0.5;
	VERTEX.y = (up * (0.3 + 0.7 * fire) - 0.5) * LENGTH;
	VERTEX.xz *= 1.0 + 0.15 * sin(TIME * 23.0 + up * 8.0);
}

void fragment() {
	float h = 1.0 - up;
	float lick = noise(vec2(UV.x * 7.0, up * 4.0 + TIME * 9.0)) * noise(vec2(UV.x * 13.0, up * 7.0 + TIME * 15.0));
	float body = smoothstep(1.0, 0.25, up) * (0.45 + 1.1 * lick);
	vec3 col = mix(vec3(0.25, 0.45, 1.0), vec3(1.0, 0.85, 0.4), smoothstep(0.0, 0.2, up));
	col = mix(col, vec3(1.0, 0.42, 0.1), smoothstep(0.35, 0.9, up));
	ALBEDO = col * body * fire * 0.9 * h * h;
}
