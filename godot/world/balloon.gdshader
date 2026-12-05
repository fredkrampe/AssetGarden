shader_type spatial;
render_mode cull_disabled;
// The hot-air balloon (flight.gd): `part` 0 is the wicker basket, 1 the envelope.
// The basket: willow weavers in rows round upright stakes, over and under, in warm tans, by its local
// position (pos_v), so the weave is the same size on every side.
// The envelope (a lathe, UV.x round it, UV.y from the mouth up to the crown): gores in a run of colours with
// a band round its widest part, dark load tapes along the seams; `fire` (the burner blasting) lights it from
// within, most near the mouth, so it glows at night.

uniform int part = 0;
uniform float fire = 0.0;
uniform float glow = 0.0;  // how much the burner's light shows through the envelope (more at night)
uniform float gores = 16.0;

varying vec3 pos_v;

const vec3 WILLOW = vec3(0.62, 0.47, 0.28);
const vec3 WILLOW_DARK = vec3(0.36, 0.25, 0.14);
const vec3 RED = vec3(0.74, 0.16, 0.12);
const vec3 CREAM = vec3(0.92, 0.86, 0.7);
const vec3 BLUE = vec3(0.16, 0.26, 0.52);
const vec3 GOLD = vec3(0.88, 0.66, 0.22);
const vec3 GREEN = vec3(0.2, 0.42, 0.28);
const vec3 FLAME = vec3(1.0, 0.55, 0.2);

void vertex() {
	pos_v = VERTEX;
}

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

void fragment() {
	vec3 col;
	vec3 glow_col = vec3(0.0);
	if (part == 0) {
		// stakes every 6 cm round the basket, weavers 1.6 cm high, each row passing over and under them
		float around = abs(pos_v.x) > abs(pos_v.z) - 0.001 ? pos_v.z : pos_v.x;
		float row = floor(pos_v.y / 0.016);
		float stake = around / 0.06 + (mod(row, 2.0) < 1.0 ? 0.0 : 0.5);
		float over = 0.5 + 0.5 * cos(fract(stake) * 6.2832);
		float strand = sin(fract(pos_v.y / 0.016) * 3.1416);
		float shade = 0.55 + 0.45 * strand * (0.55 + 0.45 * over);
		col = mix(WILLOW_DARK, WILLOW, shade) * (0.88 + 0.12 * hash(row * 7.31 + floor(stake) * 1.7));
		ROUGHNESS = 0.9;
	} else {
		float g = floor(UV.x * gores);
		float k = mod(g, 4.0);
		col = k < 1.0 ? RED : (k < 2.0 ? CREAM : (k < 3.0 ? BLUE : CREAM));
		// a gold band round its widest part, green bands above and below it
		if (abs(UV.y - 0.52) < 0.035) col = GOLD;
		else if (abs(abs(UV.y - 0.52) - 0.055) < 0.012) col = GREEN;
		// the crown in red, the mouth's skirt darker
		if (UV.y > 0.93) col = RED;
		if (UV.y < 0.06) col *= 0.55;
		float seam = abs(fract(UV.x * gores) - 0.5);
		if (seam > 0.485) col *= 0.45;  // the load tapes along the seams
		col *= 0.92 + 0.08 * sin(UV.y * 180.0);  // the panels sewn in rows up the gores
		ROUGHNESS = 0.75;
		glow_col = col * FLAME * fire * glow * mix(1.6, 0.35, UV.y);
	}
	ALBEDO = pow(col, vec3(2.2));
	SPECULAR = 0.2;
	EMISSION = pow(glow_col, vec3(2.2)) * 4.0;
}
