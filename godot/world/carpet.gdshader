shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// The magic carpet (flight.gd): a woven rug on a subdivided plane, 0 at the front (-z) and 1 at the back
// of UV.y, with a fringe of tassels FRINGE of its length long at either end. The cloth ripples in waves that
// run from the front to the back, larger the faster it flies and towards the back; the front edge is curled
// up a little, the sides flutter. The pattern: a navy border with gold lines and a running diamond, a crimson
// field with a lattice of small lozenges, a navy medallion in the middle with an eight-pointed gold star.
// At night the gold threads glow.

uniform float speed_k = 0.0;  // 0 at rest, 1 flat out
uniform float glow = 0.0;  // the gold threads' glow, at night
uniform vec2 size_m = vec2(1.3, 2.2);  // the woven part, across and along
uniform float fringe = 0.05;  // the tassels at each end, as a fraction of the whole length

// colours as seen (sRGB), made linear at the end; old, sun-faded dyes rather than bright ones
const vec3 NAVY = vec3(0.13, 0.15, 0.3);
const vec3 CRIMSON = vec3(0.56, 0.13, 0.12);
const vec3 WINE = vec3(0.34, 0.08, 0.09);
const vec3 GOLD = vec3(0.8, 0.63, 0.32);
const vec3 CREAM = vec3(0.86, 0.8, 0.66);
const vec3 TEAL = vec3(0.16, 0.38, 0.37);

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
	float v = UV.y;
	float side = abs(UV.x - 0.5) * 2.0;
	float amp = 0.015 + 0.055 * speed_k * v * v;
	VERTEX.y += amp * sin(v * 10.0 - TIME * (3.0 + 4.0 * speed_k));
	VERTEX.y += 0.03 * side * side * sin(TIME * 4.3 + v * 6.0 + UV.x * 2.0) * (0.4 + speed_k);
	VERTEX.y += 0.07 * smoothstep(0.12, 0.0, v);  // the front curled up
	// the tassels hang and stream back a little
	float back_tail = max(v - (1.0 - fringe), 0.0) / fringe;
	float front_tail = max(fringe - v, 0.0) / fringe;
	VERTEX.y -= 0.03 * (back_tail + front_tail);
}

float band(float d, float a, float b) {
	return step(a, d) * step(d, b);
}

void fragment() {
	float cv = (UV.y - fringe) / (1.0 - 2.0 * fringe);
	float cu = UV.x;
	vec3 col;
	float gold = 0.0;
	if (cv < 0.0 || cv > 1.0) {  // the fringe: cream strands with gaps between, ragged at the ends
		float t = cv < 0.0 ? -cv : cv - 1.0;
		float strand = fract(cu * 46.0);
		float len = 0.8 + 0.2 * fract(sin(floor(cu * 46.0) * 12.9898) * 43758.5);
		if (strand > 0.5 || t * (1.0 - 2.0 * fringe) / fringe > len) {
			discard;
		}
		col = CREAM;
	} else {
		vec2 m = vec2(cu * size_m.x, cv * size_m.y);
		float dx = min(m.x, size_m.x - m.x);
		float dz = min(m.y, size_m.y - m.y);
		float d = min(dx, dz);
		float along = dx < dz ? m.y : m.x;  // running along the nearest edge
		if (d < 0.035) {
			col = NAVY * 0.8;
		} else if (d < 0.048) {
			col = GOLD; gold = 1.0;
		} else if (d < 0.17) {  // the border: a running gold diamond on navy, teal in its heart
			float s = fract(along * 7.0) - 0.5;
			float r = (d - 0.109) / 0.061;
			float dia = abs(s) * 2.0 + abs(r);
			if (dia < 0.55) {
				col = TEAL;
			} else if (dia < 0.8) {
				col = GOLD; gold = 1.0;
			} else {
				col = NAVY;
			}
		} else if (d < 0.183) {
			col = GOLD; gold = 1.0;
		} else {  // the field: a lattice of lozenges, the medallion in the middle
			vec2 c = m - size_m * 0.5;
			float e = length(c * vec2(1.0, 0.62));
			float ang = atan(c.y, c.x);
			float star = 0.21 + 0.05 * cos(ang * 8.0);
			if (e < 0.075) {
				col = GOLD; gold = 1.0;
			} else if (e < star) {
				col = NAVY;
				if (abs(e - star + 0.025) < 0.01) { col = GOLD; gold = 1.0; }
			} else if (e < 0.3) {
				col = CRIMSON * 0.85;
			} else if (e < 0.315) {
				col = GOLD; gold = 1.0;
			} else {
				vec2 g = vec2(m.x * 9.0, m.y * 7.0);
				vec2 f = abs(fract(g) - 0.5);
				float l = f.x + f.y;
				col = l > 0.44 ? WINE : (l < 0.14 ? GOLD * 0.8 : CRIMSON);
				gold = l < 0.14 ? 0.6 : 0.0;
			}
		}
	}
	// the weave: fine threads across and along, and the wear and fading of long use
	vec2 w = vec2(UV.x * size_m.x, UV.y * size_m.y) * 260.0;
	float weave = 0.86 + 0.14 * (0.5 + 0.5 * sin(w.x * 6.2832)) * (0.5 + 0.5 * sin(w.y * 6.2832 + sin(w.x * 3.1416)));
	float wear = 0.82 + 0.18 * noise(UV * vec2(9.0, 15.0)) + 0.06 * noise(UV * vec2(40.0, 66.0));
	ALBEDO = pow(col * weave * wear, vec3(2.2));
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	EMISSION = pow(GOLD, vec3(2.2)) * gold * glow * wear;
}
