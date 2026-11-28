// Butterflies and fairies (critters.gd): a flat body with two pairs of wings hinged along it. Each one is an
// instance of a MultiMesh; its colour is the instance colour, and its custom data says x: where it is in its
// wingbeat (0-1, advanced in critters.gd so a resting one can slow down), y: how far a beat swings the wings
// up (radians), z: how far they are held up between beats. UV.x is 0 at the body and 1 at a wingtip; UV.y is
// 1 on the body itself, which never bends.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;

uniform float glow = 0.0;  // fairies shine
uniform vec3 vein : source_color = vec3(0.08, 0.06, 0.05);  // the dark wing edges and body
varying float edge;

void vertex() {
	float beat = 0.5 + 0.5 * sin(INSTANCE_CUSTOM.x * 6.2832);
	float a = INSTANCE_CUSTOM.z + beat * INSTANCE_CUSTOM.y;
	if (UV.y < 0.5) {
		float side = sign(VERTEX.x);
		vec2 xy = vec2(abs(VERTEX.x), VERTEX.y);
		vec2 r = vec2(xy.x * cos(a) - xy.y * sin(a), xy.x * sin(a) + xy.y * cos(a));
		VERTEX.x = side * r.x;
		VERTEX.y = r.y;
	}
	edge = UV.y > 0.5 ? 1.0 : smoothstep(0.8, 1.0, UV.x);
}

void fragment() {
	vec3 c = mix(COLOR.rgb, vein, edge * 0.8);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * glow * (1.0 - edge * 0.6);
}
