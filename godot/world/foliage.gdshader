// Leaf cards (the "*_foliage" meshes of trees, hedges, grass, flowers and reeds), swaying in the wind
// (wind.gdshaderinc). It takes the place of the imported glTF material on import (import/asset_post_import.gd),
// which copies that material's textures and settings here, so the leaves look as before: albedo with an
// alpha cut-out and alpha to coverage, roughness and metallic from the ORM map, a normal map, both sides drawn.
shader_type spatial;
render_mode cull_disabled, world_vertex_coords;

#include "res://world/wind.gdshaderinc"

uniform sampler2D texture_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float alpha_scissor_threshold = 0.3;
uniform float alpha_antialiasing_edge = 0.3;
uniform sampler2D texture_orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 roughness_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 metallic_channel = vec4(0.0, 0.0, 1.0, 0.0);
uniform float roughness = 1.0;
uniform float metallic = 1.0;
uniform float specular = 0.5;
uniform sampler2D texture_normal : hint_roughness_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_scale = 1.0;

void vertex() {
	VERTEX = wind_sway(VERTEX, NORMAL, MODEL_MATRIX, TIME);
}

void fragment() {
	vec4 albedo = texture(texture_albedo, UV) * albedo_color;
	ALBEDO = albedo.rgb;
	vec4 orm = texture(texture_orm, UV);
	ROUGHNESS = dot(orm, roughness_channel) * roughness;
	METALLIC = dot(orm, metallic_channel) * metallic;
	SPECULAR = specular;
	NORMAL_MAP = texture(texture_normal, UV).rgb;
	NORMAL_MAP_DEPTH = normal_scale;
	ALPHA = albedo.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor_threshold;
	ALPHA_ANTIALIASING_EDGE = alpha_antialiasing_edge;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(texture_albedo, 0));
}
