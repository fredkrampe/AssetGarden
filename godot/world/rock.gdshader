// Natural stone (boulders, stones, standing stones, dry-stone walls). It takes the place of the imported glTF
// material on import (import/asset_post_import.gd, ROCKS), which copies that material's textures and settings
// here, so the stone looks as before; on top of that, in world space so every copy and every turn differs:
// - moss on the faces turned to the sky, in patches with ragged edges (its own normal flattens the stone's);
// - pale lichen speckled on the sides;
// - rain darkens bare stone and makes it shine (global wetness, weather.gd).
shader_type spatial;

uniform sampler2D texture_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D texture_orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 roughness_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 metallic_channel = vec4(0.0, 0.0, 1.0, 0.0);
uniform float roughness = 1.0;
uniform float metallic = 0.0;
uniform float specular = 0.5;
uniform sampler2D texture_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_scale = 1.0;
uniform sampler2D texture_emission : source_color, hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);  // glowing runes and the like
uniform float emission_energy = 1.0;
uniform bool emission_multiply = false;  // the glTF way: colour times texture (else colour plus texture)
uniform float moss = 0.6;    // 0 bare .. 1 the tops thick with moss
uniform float lichen = 0.5;  // pale lichen on the sides

global uniform float wetness;  // 0 dry .. 1 after rain
global uniform float snow_cover;  // 0-1: snow lies on the tops (seasons.gd)
global uniform float frost;       // 0-1: rime on the stone

varying vec3 wpos;
varying vec3 wnormal;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), u.x),
			mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), u.x), u.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), u.x),
			mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), u.x), u.y), u.z);
}

void fragment() {
	vec4 albedo = texture(texture_albedo, UV) * albedo_color;
	vec3 col = albedo.rgb;
	vec4 orm = texture(texture_orm, UV);
	float rough = dot(orm, roughness_channel) * roughness;
	// moss: on faces turned up, its edge wandering with a coarse noise and broken up by a fine one
	float up = normalize(wnormal).y;
	float coarse = noise3(wpos * 0.9) * 0.65 + noise3(wpos * 2.3 + 11.0) * 0.35;
	float m = smoothstep(0.25, 0.7, up + (coarse - 0.5) * 0.9 - (1.0 - moss) * 0.6);
	m *= smoothstep(0.15, 0.45, noise3(wpos * 9.0 + 5.0) + m * 0.4);
	vec3 moss_col = mix(vec3(0.075, 0.12, 0.03), vec3(0.17, 0.21, 0.06), noise3(wpos * 4.0 + 3.0));
	moss_col *= clamp(dot(albedo.rgb, vec3(0.333)) * 3.0, 0.6, 1.3);  // the stone's shading shows through
	col = mix(col, moss_col, m);
	rough = mix(rough, 1.0, m);
	// lichen: pale grey-green spots, where there is no moss
	float lich = smoothstep(0.74, 0.8, noise3(wpos * 3.3 + 7.0)) * (1.0 - m) * lichen;
	col = mix(col, vec3(0.50, 0.52, 0.42), lich * 0.7);
	// rain: bare stone darker and glossy, moss a little darker
	col *= 1.0 - wetness * mix(0.35, 0.15, m);
	rough = mix(rough, rough * 0.35, wetness * (1.0 - m));
	// winter: rime, then snow on the tops, its edge wandering like the moss's
	col = mix(col, vec3(0.70, 0.74, 0.80), frost * 0.35 * smoothstep(-0.2, 0.6, up));
	float snow = smoothstep(0.3, 0.45, up + (coarse - 0.5) * 0.7 - (1.0 - snow_cover) * 0.9) * step(0.01, snow_cover);
	col = mix(col, vec3(0.86, 0.89, 0.94) * (0.94 + 0.06 * noise3(wpos * 6.0)), snow);
	rough = mix(rough, 0.6, snow);
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = dot(orm, metallic_channel) * metallic;
	SPECULAR = specular;
	NORMAL_MAP = texture(texture_normal, UV).rgb;
	NORMAL_MAP_DEPTH = normal_scale * (1.0 - 0.7 * m) * (1.0 - 0.8 * snow);  // moss smooths over the grain of the stone
	vec3 glow = texture(texture_emission, UV).rgb;
	EMISSION = (emission_multiply ? emission.rgb * glow : emission.rgb + glow) * emission_energy;
}
