// A thin haze in the woods by day (world.gd _build_haze): a volumetric fog in a box that goes round with the
// camera. The sun lights it only where it reaches through the canopy, so the shadows of the trees cut it
// into shafts of light, brightest looking towards the sun (the environment's volumetric_fog_anisotropy).
// It fills the air from the ground to above the treetops over woods tiles (the `woods` map: a pixel per
// tile, 1 where the section is a wood) and fades out over open ground; `amount` follows the daylight.
shader_type fog;

uniform sampler2D woods : filter_linear, repeat_disable;
uniform vec4 woods_rect = vec4(0.0, 0.0, 1.0, 1.0);  // where `woods` lies: x0, z0, width, depth (metres)
uniform sampler2D ground : filter_linear_mipmap, repeat_disable;  // the mist's ground map (mist.gdshader)
uniform vec4 ground_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float amount = 0.0;    // 0 none (night) .. 1 full day
uniform float density = 0.0035;
uniform float top_m = 22.0;    // fades out up to this far above the ground
uniform vec3 colour : source_color = vec3(1.0, 0.98, 0.95);

void fog() {
	vec3 p = WORLD_POSITION;
	float w = textureLod(woods, (p.xz - woods_rect.xy) / woods_rect.zw, 0.0).r;
	if (amount <= 0.0 || w <= 0.0) {
		DENSITY = 0.0;
	} else {
		float g = textureLod(ground, (p.xz - ground_rect.xy) / ground_rect.zw, 2.0).r;
		float above = p.y - g;
		float d = smoothstep(-1.0, 0.5, above) * (1.0 - smoothstep(top_m * 0.4, top_m, above));
		DENSITY = density * amount * smoothstep(0.1, 0.9, w) * d;
		ALBEDO = colour;
	}
}
