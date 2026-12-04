// Snow lying on props and buildings: roofs, fences, benches, carts, the tops of walls (season_life.gd sets it as
// the next pass of their materials while snow lies, and takes it off when it has gone). The mesh is drawn again
// a little proud of itself, and only its upturned faces are kept, as much of them as snow_cover says, the edge
// of the snow wandering with a noise.
shader_type spatial;
render_mode cull_back;

global uniform float snow_cover;  // 0-1: how much snow lies (seasons.gd)

varying vec3 wpos;
varying vec3 wnormal;

void vertex() {
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// lifted along the normal (in metres, whatever the prop's scale) so it lies on the surface, not in it
	float scale = length(MODEL_MATRIX[0].xyz);
	VERTEX += NORMAL * (0.012 + 0.02 * max(wnormal.y, 0.0)) / max(scale, 0.01);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), u.x),
			mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), u.x), u.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), u.x),
			mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), u.x), u.y), u.z);
}

void fragment() {
	float up = normalize(wnormal).y;
	float n = noise3(wpos * 1.3) * 0.6 + noise3(wpos * 4.1 + 7.0) * 0.4;
	float s = up + (n - 0.5) * 0.5 - (1.0 - snow_cover) * 0.8;
	if (s < 0.42 || snow_cover < 0.01) {
		discard;
	}
	ALBEDO = vec3(0.86, 0.89, 0.94) * (0.93 + 0.07 * noise3(wpos * 9.0));
	ROUGHNESS = 0.6;
	SPECULAR = 0.4;
}
