shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled;
// The will-o'-the-wisp's view (flight.gd): a quad just in front of the camera that redraws what is behind it
// paler and bluer, washed out towards the edges into a soft green-blue glow, gently wavering, as if seen
// through the wisp's own light. `strength` 0..1 fades it in at take-off and out as you land.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float strength = 0.0;

const vec3 TINT = vec3(0.55, 0.95, 0.9);
const vec3 HAZE = vec3(0.35, 0.75, 0.7);

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	float r = length(c * vec2(1.6, 1.0));
	// the edges waver, like air over a flame
	vec2 wave = vec2(sin(uv.y * 18.0 + TIME * 1.7), cos(uv.x * 14.0 + TIME * 1.3)) * 0.004 * smoothstep(0.2, 0.8, r);
	vec3 col = textureLod(screen, uv + wave * strength, 0.0).rgb;
	vec3 soft = textureLod(screen, uv, 3.0).rgb;  // a bloom of the view's own light
	float lum = dot(col, vec3(0.3, 0.55, 0.15));
	vec3 ghost = mix(col, vec3(lum) * TINT * 1.15, 0.6) + soft * 0.25 * TINT;
	float edge = smoothstep(0.35, 1.0, r);
	ghost = mix(ghost, ghost * 0.55 + HAZE * 0.12, edge);
	ALBEDO = mix(col, ghost, strength);
}
