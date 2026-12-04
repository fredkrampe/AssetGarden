// Leaf cards (the "*_foliage" meshes of trees, hedges, grass, flowers and reeds), swaying in the wind
// (wind.gdshaderinc). It takes the place of the imported glTF material on import (import/asset_post_import.gd),
// which copies that material's textures and settings here, so the leaves look as before: albedo with an
// alpha cut-out and alpha to coverage, roughness and metallic from the ORM map, a normal map, both sides drawn.
// On top of that: light through the leaves against the sun (backlight), and each plant's greens a little
// different from the next (plant_tint), and the seasons (season.gdshaderinc): autumn colours and bare
// branches, fresh spring green, dry grass, frost and snow.
shader_type spatial;
render_mode cull_disabled, world_vertex_coords;

#include "res://world/wind.gdshaderinc"
#include "res://world/season.gdshaderinc"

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
// Light through the leaves: seen against the sun, a leaf glows with its own colour (a thin leaf passes about
// this much of the light falling on its far side).
uniform float backlight = 0.6;
// Each plant a little different: its greens shifted in brightness (+-) and towards yellow or blue-green, by
// a hash of where it stands, so copies of one asset do not look cloned. Flowers and bark keep their colour.
uniform float vary_brightness = 0.12;
uniform float vary_hue = 0.10;

// Leaves seen against the sun glow with the light coming through them. Godot's backlight is dimmed by
// shadow, and the leaves facing you then lie in their own tree's shadow, so it hardly shows: this fakes it
// from the angle between the view and the sun alone (sun_direction, sun_light: world.gd).
global uniform vec3 sun_direction;  // towards the sun
global uniform vec3 sun_light;      // its colour times its energy (0 at night, low under cloud)
uniform float sun_glow = 3.5;

varying vec3 plant_tint;
varying vec3 rest_pos;  // where the vertex is before the wind moves it (season_clump)
varying float plant_seed;

float plant_hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// smooth 0..1 noise: plants a few metres apart differ, but the segments of one hedge change gently, with no
// seams between them
float plant_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(plant_hash(i), plant_hash(i + vec2(1, 0)), u.x),
		mix(plant_hash(i + vec2(0, 1)), plant_hash(i + vec2(1, 1)), u.x), u.y);
}

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;  // the plant's own position: the same for all its leaves
	float a = plant_noise(origin.xz / 3.0);
	float b = plant_noise(origin.xz / 4.0 + 17.3);
	float bright = 1.0 + (a * 2.0 - 1.0) * vary_brightness;
	float hue = (b * 2.0 - 1.0) * vary_hue;  // + yellower, - bluer
	plant_tint = bright * vec3(1.0 + hue, 1.0 + 0.25 * hue, 1.0 - hue);
	plant_seed = plant_hash(origin.xz + 0.37);
	VERTEX.y = origin.y + (VERTEX.y - origin.y) * season_squash();  // low plants pressed down under snow
	rest_pos = VERTEX;
	VERTEX = wind_sway(VERTEX, NORMAL, MODEL_MATRIX, TIME);
}

void fragment() {
	vec4 albedo = texture(texture_albedo, UV) * albedo_color;
	// how green this texel is (leaves, grass): only those take the plant's tint
	float green = smoothstep(0.0, 0.08, albedo.g - max(albedo.r, albedo.b) * 0.9);
	float clump = season_clump(rest_pos, plant_seed);
	float leafy = season_leafy(albedo.rgb);
	// fallen leaves (the twigs stay) and withered petals
	if (season_fallen(clump) && (leaf_kind == 3 ? green < 0.5 : leafy > 0.3)) {
		discard;
	}
	vec3 n_world = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ALBEDO = mix(albedo.rgb, albedo.rgb * plant_tint, green);
	ALBEDO = season_colour(ALBEDO, leaf_kind == 0 ? leafy : green, plant_seed, clump, max(n_world.y, 0.0));
	ALBEDO = season_blossom(ALBEDO, max(green, leafy), rest_pos, plant_seed);
	BACKLIGHT = ALBEDO * backlight;
	vec3 to_eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float facing = max(dot(-to_eye, sun_direction), 0.0);
	float through = pow(facing, 3.0) * 0.6 + pow(facing, 24.0) * 0.8;  // a wide soft glow, brightest round the sun
	// a leaf turned to face you (its lit side away from you, towards the sun) glows most; one edge-on hardly
	float back = clamp(dot(-n_world, sun_direction), 0.0, 1.0);
	EMISSION = ALBEDO * vec3(1.0, 1.1, 0.7) * sun_light * (sun_glow * through * (0.25 + 0.75 * back));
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
