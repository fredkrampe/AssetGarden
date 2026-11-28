// Points of light (critters.gd: fireflies, will-o'-wisps, the glow round a fairy): a quad that always faces the
// camera, a bright core in a soft halo, added to what is behind it. The instance colour is the light's colour;
// its alpha how bright it is now (a firefly blinking, a wisp fading in).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float strength = 1.6;
uniform float halo_k = 0.45;  // how much soft halo round the bright core
varying vec4 col;

void vertex() {
	col = COLOR;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s,
			MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float halo = pow(clamp(1.0 - d, 0.0, 1.0), 3.0);
	float core = smoothstep(0.16, 0.0, d);
	ALBEDO = col.rgb * (halo * halo_k + core * 1.4) * col.a * strength;
}
