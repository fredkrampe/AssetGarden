// Prints in the snow (tracks.gd): each instance a flat quad lying on the ground, drawn as a soft blue-grey
// dent of one print's shape. Custom data x: how deep it still is (0 gone .. 1 fresh), y: its shape (0 a pad,
// 1 a cloven slot, 2 a boot, 3 a bird's foot). UV.y runs from the print's front (0) to its back (1). They show
// only where the snow lies deep enough (snow_cover).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, diffuse_lambert;

global uniform float snow_cover;

varying float v_alpha;
varying float v_shape;

void vertex() {
	v_alpha = INSTANCE_CUSTOM.x;
	v_shape = INSTANCE_CUSTOM.y;
}

float oval(vec2 q) {
	return 1.0 - smoothstep(0.7, 1.0, length(q));
}

float segment(vec2 q, vec2 a, vec2 b, float w) {
	vec2 pa = q - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return 1.0 - smoothstep(w * 0.6, w, length(pa - ba * h));
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;  // -1 .. 1 across and from front to back
	float m;
	if (v_shape < 0.5) {
		m = oval(q);
	} else if (v_shape < 1.5) {  // two halves of a hoof, pointed at the front
		float y = q.y * (q.y < 0.0 ? 1.3 : 1.0);  // narrower towards the tips
		m = max(oval(vec2((q.x + 0.48) / 0.46, y)), oval(vec2((q.x - 0.48) / 0.46, y)));
	} else if (v_shape < 2.5) {  // a sole, then a heel behind it
		m = max(oval(vec2(q.x, (q.y + 0.32) / 0.66)), oval(vec2(q.x / 0.82, (q.y - 0.66) / 0.32)));
	} else {  // three toes forward from the heel, one back
		vec2 h = vec2(0.0, 0.35);
		m = max(max(segment(q, h, vec2(0.0, -0.95), 0.18), segment(q, h, vec2(-0.7, -0.6), 0.16)),
				max(segment(q, h, vec2(0.7, -0.6), 0.16), segment(q, h, vec2(0.0, 0.95), 0.14)));
	}
	// in shade inside, a little brighter on the far rim where the light catches the edge
	float rim = smoothstep(0.3, 0.95, length(q)) * step(0.0, q.y);
	ALBEDO = mix(vec3(0.34, 0.41, 0.56), vec3(0.82, 0.86, 0.92), rim * 0.6);
	ROUGHNESS = 0.85;
	ALPHA = m * v_alpha * smoothstep(0.3, 0.7, snow_cover) * 0.85;
}
