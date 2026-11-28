// The splash rings where a fish leaves the water and goes back in (critters.gd): a flat quad lying on the
// water, drawing a ring that spreads out from the middle and fades. `t` runs 0 to 1 over the ring's life.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float t = 0.0;

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float r = mix(0.08, 0.95, sqrt(t));
	float w = mix(0.05, 0.14, t);
	float ring = smoothstep(w, 0.0, abs(d - r)) + 0.6 * smoothstep(w, 0.0, abs(d - r * 0.6));
	ALBEDO = vec3(0.86, 0.9, 0.92);
	ALPHA = clamp(ring, 0.0, 1.0) * (1.0 - t) * 0.65;
}
