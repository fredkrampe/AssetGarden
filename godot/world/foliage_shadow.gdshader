// The shadow of leaf cards (the shadow-only stand-ins added on import, import/asset_post_import.gd): just the
// leaf shapes cut out of the albedo's alpha, moved by the same wind as the leaves (wind.gdshaderinc), so the
// dappled shade under a tree moves with its crown. A broadleaf's shade thins as its leaves fall
// (season.gdshaderinc).
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords;

#include "res://world/wind.gdshaderinc"
#include "res://world/season.gdshaderinc"

uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform float alpha_scissor_threshold = 0.3;

varying vec3 rest_pos;
varying float plant_seed;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	plant_seed = fract(sin(dot(origin.xz + 0.37, vec2(12.9898, 78.233))) * 43758.5453);
	rest_pos = VERTEX;
	VERTEX = wind_sway(VERTEX, NORMAL, MODEL_MATRIX, TIME);
}

void fragment() {
	if (leaf_kind == 0 && season_fallen(season_clump(rest_pos, plant_seed))) {
		discard;
	}
	ALBEDO = vec3(0.0);
	ALPHA = texture(texture_albedo, UV).a;
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor_threshold;
}
