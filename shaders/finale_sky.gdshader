shader_type sky;
// The Finale's sky (Nov 11, Rauel): the dawn photo of sky_clip.gdshader to
// begin with; then a stormy night (dark rolling clouds, a moon, stars where
// the clouds part, lightning); after the sea a bright, clear blue day with
// a high sun. scripts/story/finale_weather.gd drives the uniforms as you go.
// Directions here are in sky space (the Environment's sky_rotation is
// already taken off EYEDIR); the weather script turns its sun and moon
// into it.

uniform sampler2D source_panorama : filter_linear, source_color, hint_default_black;
uniform float exposure = 1.0;
uniform float clip_deg = 6.0;
uniform float fade_deg = 5.0;
uniform vec3 ground_color = vec3(0.15);
uniform vec3 band[64];

uniform float night = 0.0;        // 0 the photo's day .. 1 night
uniform float storm = 0.0;        // 0 clear .. 1 thick storm clouds
uniform float clear_day = 0.0;    // 1: the bright blue day after the sea
uniform float evening = 0.0;      // (Nov 12) 1: dusk at the estate, coming down from heaven
uniform float flash = 0.0;        // lightning, 0..1
uniform vec3 moon_dir = vec3(0.0, -1.0, 0.0);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);   // (for the clear day)
// The dawn sun, drawn over the photo so it's seen above the trees, sliding
// away and sinking (alpha 0: not drawn).
uniform vec4 dawn_sun = vec4(0.0, 1.0, 0.0, 0.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.1, 9.3);
		a *= 0.5;
	}
	return v;
}

vec3 photo_sky(vec2 uv, vec3 eye) {
	vec3 photo = texture(source_panorama, uv).rgb;
	float el = degrees(asin(clamp(eye.y, -1.0, 1.0)));
	if (el < clip_deg) {
		float fu = fract(uv.x) * 64.0;
		int i0 = int(floor(fu)) % 64;
		vec3 b = mix(band[i0], band[(i0 + 1) % 64], fract(fu));
		vec3 low = mix(ground_color, b, smoothstep(-14.0, 0.0, el));
		photo = mix(low, photo, smoothstep(clip_deg - fade_deg, clip_deg, el));
	}
	return photo * exposure;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = clamp(dir.y, -1.0, 1.0);
	vec3 col = photo_sky(SKY_COORDS, EYEDIR);
	if (dawn_sun.a > 0.0) {
		float ds = dot(dir, normalize(dawn_sun.xyz));
		vec3 sun_c = vec3(1.0, 0.72, 0.42);
		col += dawn_sun.a * (sun_c * smoothstep(0.9991, 0.99935, ds) * 20.0 + sun_c * pow(max(ds, 0.0), 90.0) * 0.9 + sun_c * pow(max(ds, 0.0), 8.0) * 0.12) * smoothstep(-0.04, 0.0, dir.y);
	}
	if (night > 0.0 || storm > 0.0) {
		// Night: deep blue overhead, a faint glow at the horizon.
		vec3 ngt = mix(vec3(0.035, 0.045, 0.08), vec3(0.008, 0.012, 0.03), smoothstep(-0.05, 0.6, up));
		// Stars (only where no cloud covers them).
		vec2 sp = dir.xz / max(dir.y + 1.2, 0.2) * 260.0;
		float st = step(0.9975, hash(floor(sp))) * smoothstep(0.02, 0.2, up);
		// The moon: a pale disc with soft grey seas.
		float md = dot(dir, normalize(moon_dir));
		float disc = smoothstep(0.9984, 0.99855, md);
		float halo = pow(max(md, 0.0), 160.0) * 0.6;
		vec2 mp = (dir.xz - normalize(moon_dir).xz) * 450.0;
		vec3 moon = 1.6 * vec3(0.92, 0.93, 0.98) * (0.8 + 0.25 * fbm(mp * 0.4)) * disc + vec3(0.5, 0.6, 0.8) * halo;
		// Storm clouds rolling overhead.
		vec2 cp = dir.xz / max(up + 0.15, 0.05) * 1.4 + vec2(TIME * 0.03, TIME * 0.012);
		float c = fbm(cp);
		float cover = smoothstep(0.62 - storm * 0.55, 0.9 - storm * 0.35, c) * smoothstep(-0.08, 0.1, up);
		vec3 cloud = mix(vec3(0.05, 0.055, 0.07), vec3(0.16, 0.17, 0.2), fbm(cp * 2.0 + 3.0)) * (1.0 - 0.6 * night);
		// (Nov 11, Rauel: the clouds thinner, so the moon shows through.)
		vec3 sky_n = ngt + st * vec3(0.9) * (1.0 - cover * 0.6);
		// Dusk between the photo and the night: the photo dims and cools.
		vec3 dusk = col * mix(1.0, 0.08, night) * mix(vec3(1.0), vec3(0.7, 0.75, 0.95), night);
		vec3 base = mix(dusk, sky_n, smoothstep(0.35, 1.0, night));
		col = mix(base, cloud, cover * storm * 0.55);
		col += moon * smoothstep(0.35, 1.0, night) * (1.0 - cover * storm * 0.35);
		// Lightning lights the clouds from inside.
		col += flash * (0.6 + 1.6 * cover) * vec3(0.75, 0.8, 1.0) * smoothstep(-0.1, 0.2, up);
	}
	if (clear_day > 0.0) {
		// A bright, clear blue day with a high sun and a few soft clouds.
		vec3 top = vec3(0.06, 0.26, 0.88);
		vec3 hor = vec3(0.42, 0.66, 1.0);
		vec3 day = mix(hor, top, pow(smoothstep(0.0, 0.85, up), 0.6));
		day = mix(day, vec3(0.42, 0.5, 0.45), smoothstep(0.0, -0.25, up));
		float sd = dot(dir, normalize(sun_dir));
		day += vec3(1.0, 0.95, 0.8) * (smoothstep(0.9993, 0.9996, sd) * 8.0 + pow(max(sd, 0.0), 60.0) * 0.6);
		vec2 dp = dir.xz / max(up + 0.1, 0.05) * 0.9 + vec2(TIME * 0.006, 0.0);
		float puff = smoothstep(0.58, 0.8, fbm(dp)) * smoothstep(0.0, 0.15, up);
		day = mix(day, vec3(1.0), puff * 0.8);
		// (Nov 12, Rauel: "The estate should be at dusk") Coming down the
		// spiral the day turns to dusk: a deep blue-violet sky, orange and
		// pink at the horizon round a low, red-gold sun, the clouds lit pink,
		// and the first stars.
		if (evening > 0.0) {
			// (Nov 12, Rauel: darker: late dusk, the glow low on the horizon.)
			vec3 eve = mix(vec3(0.85, 0.36, 0.14), vec3(0.24, 0.1, 0.26), smoothstep(0.0, 0.14, up));
			eve = mix(eve, vec3(0.02, 0.02, 0.08), smoothstep(0.1, 0.55, up));
			eve = mix(eve, vec3(0.16, 0.1, 0.12), smoothstep(0.0, -0.25, up));
			eve += vec3(1.0, 0.55, 0.25) * (smoothstep(0.9990, 0.9994, sd) * 6.0 + pow(max(sd, 0.0), 24.0) * 0.8 + pow(max(sd, 0.0), 4.0) * 0.18);
			eve = mix(eve, vec3(0.7, 0.4, 0.42) * 0.45, puff * 0.6);
			vec2 sp2 = dir.xz / max(dir.y + 1.2, 0.2) * 260.0;
			eve += step(0.998, hash(floor(sp2))) * smoothstep(0.15, 0.5, up) * vec3(0.9) * smoothstep(0.4, 1.0, evening) * (1.0 - puff);
			day = mix(day, eve / 1.3, evening);
		}
		col = mix(col, day * 1.3, clear_day);
	}
	COLOR = col;
}
