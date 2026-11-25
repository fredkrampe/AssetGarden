// The shadow of leaf cards (the shadow-only stand-ins added on import, import/asset_post_import.gd): just the
// leaf shapes cut out of the albedo's alpha, moved by the same wind as the leaves (wind.gdshaderinc), so the
// dappled shade under a tree moves with its crown.
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords;

#include "res://world/wind.gdshaderinc"

uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform float alpha_scissor_threshold = 0.3;

void vertex() {
	VERTEX = wind_sway(VERTEX, NORMAL, MODEL_MATRIX, TIME);
}

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = texture(texture_albedo, UV).a;
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor_threshold;
}
