// Wind for leaf cards (foliage.gdshader, and foliage_shadow.gdshader for their shadows): every plant leans
// and sways downwind, more towards its top, as gusts roll across the land, and its leaves flutter.
// Set on import (import/asset_post_import.gd) from the plant's height; wind_strength and wind_direction
// are global shader parameters (project.godot [shader_globals], set by world.gd).
//
// Everything here is a smooth function of world position, so neighbouring plants move nearly together and
// a hedge built from separate segments sways as one, with no seams; across a field the phase drifts, so the
// plants are never in step. Needs render_mode world_vertex_coords.

global uniform float wind_strength;  // 0 still .. 1 a fresh breeze
global uniform vec2 wind_direction;  // the way the wind blows, on the ground (x, z)

uniform float sway_top_m = 1.0;  // the plant's top above its base, in its own metres
uniform float sway_m = 0.08;     // how far its top moves sideways in a full gust, metres
uniform float sway_hz = 1.0;     // its swaying rate: small plants quick, trees slow
uniform float flutter_m = 0.01;  // leaf flutter, metres

// 0..1: gusts as bands rolling downwind, some long and some short, bent a little across the wind
float wind_gust(vec2 p, vec2 dir, float t) {
	float s = dot(p, dir);
	float c = dot(p, vec2(-dir.y, dir.x));
	float g = 0.45 + 0.3 * sin(0.55 * (s - 3.0 * t) + 1.5 * sin(0.09 * c))
		+ 0.25 * sin(0.21 * (s - 4.0 * t) + 0.13 * c);
	return clamp(g, 0.0, 1.0);
}

// world-space vertex `wp` with world normal `n` of a plant with world matrix `model`, moved by the wind
vec3 wind_sway(vec3 wp, vec3 n, mat4 model, float t) {
	float strength = wind_strength;
	if (strength <= 0.0) {
		return wp;
	}
	vec2 dir = normalize(wind_direction + vec2(1e-5, 0.0));
	vec3 base = model[3].xyz;
	float scale_y = length(model[1].xyz);
	float rel = clamp((wp.y - base.y) / max(sway_top_m * scale_y, 0.05), 0.0, 1.0);
	float bend = rel * rel;  // the stem stays put at the ground and bends more towards the top
	float g = wind_gust(wp.xz, dir, t);
	// a smooth phase over the land: plants a few metres apart sway out of step
	float phase = dot(wp.xz, vec2(0.37, 0.23)) + 2.0 * sin(dot(wp.xz, vec2(0.11, -0.07)));
	float w = 6.2832 * sway_hz * t + phase;
	float along = 0.75 * g + 0.25 * (0.4 + g) * sin(w);  // lean with the gust, rock about it
	float across = 0.2 * (0.3 + g) * sin(0.71 * w + 1.3 * phase);
	vec2 push = (dir * along + vec2(-dir.y, dir.x) * across) * sway_m * scale_y * bend * strength;
	// bending sideways shortens the plant a little
	float drop = dot(push, push) / max(2.0 * (wp.y - base.y), 0.1);
	wp += vec3(push.x, -drop, push.y);
	// leaves flutter on their own, quick and small
	float f = sin(9.0 * t + dot(wp, vec3(5.3, 4.1, 4.7)));
	wp += n * (f * flutter_m * scale_y * rel * (0.3 + g) * strength);
	return wp;
}
