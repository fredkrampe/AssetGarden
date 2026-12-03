// The sky (world.gd _build_environment): deep blue overhead fading to a pale hazy horizon, the sun as a
// disc with a soft glow round it, and fair-weather clouds, lit on the side towards the sun. From dusk to
// first light the moon (its light is not one the sky sees, so it comes in as moon_dir and moon_light), and
// at night stars, and lightning lighting up the clouds (flash). The colours follow the time of day
// (world.gd _set_light, from daylight.gd), changed only now and then. The clouds drift downwind by
// cloud_drift, which world.gd moves: a sky that used TIME would re-render the ambient light every frame.
shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.30, 0.48, 0.78);
uniform vec3 horizon_color : source_color = vec3(0.74, 0.80, 0.86);
uniform vec3 ground_color : source_color = vec3(0.36, 0.40, 0.38);  // below the horizon (mostly hidden by hills)
uniform float sun_size_deg = 0.8;
uniform float cloud_cover = 0.55;  // 0 clear .. 1 overcast
uniform float cloud_scale = 1.4;
uniform vec2 cloud_drift = vec2(0.0);  // how far the clouds have drifted (world.gd), in cloud-noise units
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.98, 0.95);
uniform vec3 cloud_shade : source_color = vec3(0.58, 0.63, 0.72);
uniform float stars = 0.0;  // 0 none .. 1 a clear night's
uniform vec3 moon_dir = vec3(0.0, 0.64, 0.77);
uniform vec3 moon_light = vec3(0.0);  // its colour times its energy
uniform vec3 moon_disc_light = vec3(0.0);  // the disc's lit part
uniform float moon_age = 0.5;  // daylight.gd moon_age: 0 new, 0.5 full; the lit part waxes from the right
uniform float sky_energy = 1.0;  // the environment's background_energy_multiplier: the sun or moon and the stars
                                 // stay bright when it dims the sky
uniform float flash = 0.0;  // lightning (storm.gd): how bright the clouds light up, 0 none
uniform vec3 flash_dir = vec3(0.0, 0.5, -0.87);  // towards the strike: the clouds there light up most

float hash3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

// points of light on a grid of cells over the sky, about one in sixty cells holding a star
float starfield(vec3 d) {
	vec3 p = d * 260.0;
	vec3 cell = floor(p);
	float r = hash3(cell);
	if (r < 0.984) {
		return 0.0;
	}
	vec3 centre = cell + 0.5 + (vec3(hash3(cell + 1.7), hash3(cell + 3.1), hash3(cell + 5.3)) - 0.5) * 0.5;
	float bright = (r - 0.984) / 0.016;  // 0..1: a few bright stars, many faint ones
	return smoothstep(0.32, 0.0, length(p - centre)) * (0.15 + bright * bright);
}

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// gradient noise, about -0.7..0.7: no blocks or creases along the cell edges, as value noise shows
float gnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = dot(hash2(i) * 2.0 - 1.0, f);
	float b = dot(hash2(i + vec2(1, 0)) * 2.0 - 1.0, f - vec2(1, 0));
	float c = dot(hash2(i + vec2(0, 1)) * 2.0 - 1.0, f - vec2(0, 1));
	float d = dot(hash2(i + vec2(1, 1)) * 2.0 - 1.0, f - vec2(1, 1));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// 0..1, centred on 0.5
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 5; i++) {
		v += a * gnoise(p);
		p = turn * p * 2.02;
		a *= 0.5;
	}
	return clamp(v * 1.4 + 0.5, 0.0, 1.0);
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 col = mix(horizon_color, zenith_color, pow(clamp(h, 0.0, 1.0), 0.45));
	col = mix(col, ground_color, smoothstep(0.0, -0.08, h));

	vec3 sun_dir = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, -1.0, 0.0);
	vec3 sun_col = LIGHT0_ENABLED ? LIGHT0_COLOR * LIGHT0_ENERGY : vec3(0.0);
	float s = max(dot(d, sun_dir), 0.0);
	col += sun_col * (pow(s, 12.0) * 0.18 + pow(s, 200.0) * 0.5);  // haze glow round the sun
	float m = max(dot(d, moon_dir), 0.0);
	col += moon_light * pow(m, 60.0) * 0.6;  // and round the moon
	float s_disc = s;  // the discs keep their round shape: clouds in front dim them (clear), they do not cut them
	float m_disc = m;

	float clear = 1.0;  // how much of the sky behind shows through the clouds
	if (h > 0.0) {
		// clouds on a flat layer overhead: further off they crowd together towards the horizon
		vec2 uv = d.xz / (h + 0.08) * cloud_scale - cloud_drift;
		float n = fbm(uv + vec2(13.0, 7.0));
		float c = smoothstep(1.0 - cloud_cover, 1.15 - cloud_cover * 0.6, n);
		// lit from the sun's side: sample a little towards the sun, thicker there means more shade here
		float n2 = fbm(uv + sun_dir.xz * 0.12 + vec2(13.0, 7.0));
		float shade = clamp((n2 - n) * 6.0 + 0.55, 0.0, 1.0);
		vec3 cloud = mix(cloud_shade, cloud_lit * (0.9 + 0.3 * pow(s, 4.0)), shade);
		c *= smoothstep(0.0, 0.12, h);  // thin out into the haze at the horizon
		col = mix(col, cloud, c * 0.92);
		s *= 1.0 - c;  // clouds hide the sun
		m *= 1.0 - c;  // and the moon
		clear = 1.0 - c;
	}
	float disc = smoothstep(cos(radians(sun_size_deg)), cos(radians(sun_size_deg * 0.7)), s_disc) * clear;
	if (!AT_CUBEMAP_PASS) {
		float lift = 1.0 / max(sky_energy, 0.02);
		col += sun_col * disc * 30.0 * lift;  // the disc itself only in the view, not in the ambient light
		float moon_disc = smoothstep(cos(radians(0.9)), cos(radians(0.75)), m_disc) * clear;
		float behind_moon = 1.0 - smoothstep(cos(radians(1.0)), cos(radians(0.9)), m_disc);  // no stars through it
		if (moon_disc > 0.0) {
			// where on the disc: x across (right +), y up, 1 at its rim; the lit part ends at the terminator, an
			// ellipse that sweeps across from the right edge (new) to the left (full) and on (waning)
			vec3 right = normalize(cross(moon_dir, vec3(0.0, 1.0, 0.0)));
			vec3 up = cross(right, moon_dir);
			vec2 p = vec2(dot(d, right), dot(d, up)) / sin(radians(0.85));
			float half_w = sqrt(max(1.0 - p.y * p.y, 0.0));
			float waxing = moon_age < 0.5 ? 1.0 : -1.0;
			float across = waxing * p.x / max(half_w, 0.001);
			float term = cos(6.2831853 * moon_age);  // 1 new .. -1 full
			float lit = smoothstep(term - 0.12, term + 0.12, across);
			col += moon_disc_light * moon_disc * (0.012 + 0.988 * lit) * 12.0 * lift;  // the dark part faintly (earthshine)
		}
		if (flash > 0.0) {  // the view only: storm.gd lights the ground itself, without waiting on the ambient
			float toward = pow(max(dot(d, flash_dir), 0.0), 3.0);
			float thick = h > 0.0 ? 1.0 - clear * 0.6 : 0.3;  // the cloud glows, clear sky barely
			col += vec3(0.82, 0.86, 1.0) * flash * (0.25 + 0.75 * toward) * thick * lift;
		}
		if (stars > 0.0 && h > 0.0) {
			col += vec3(0.9, 0.93, 1.0) * starfield(d) * stars * clear * behind_moon * smoothstep(0.0, 0.25, h) * 2.0 * lift;
		}
	}
	COLOR = col;
}
