shader_type sky;
// A Poly Haven panorama as the sky, with the photographed ground and
// horizon (buildings, containers, real trees) taken out: below clip_deg the
// sky colour from just above the line is drawn down over it, fading to the
// photo's average ground colour under the horizon. The game's own scenery
// fills that part of the view anyway. (Matches PanoramaSkyMaterial
// otherwise: SKY_COORDS.y = acos(dir.y) / PI, so elevation e is at
// v = 0.5 - e / 180.)

uniform sampler2D source_panorama : filter_linear, source_color, hint_default_black;
uniform float exposure = 1.0;
uniform float clip_deg = 6.0;      // below this the photo fades out (-90 = keep it all)
uniform float fade_deg = 5.0;
uniform vec3 ground_color = vec3(0.15);
// The sky colour just above the clip line, all the way round (64 steps,
// from u = 0), measured and smoothed by the track builder.
uniform vec3 band[64];

void sky() {
	vec3 photo = texture(source_panorama, SKY_COORDS).rgb;
	float el = degrees(asin(clamp(EYEDIR.y, -1.0, 1.0)));
	if (el < clip_deg) {
		float fu = fract(SKY_COORDS.x) * 64.0;
		int i0 = int(floor(fu)) % 64;
		vec3 b = mix(band[i0], band[(i0 + 1) % 64], fract(fu));
		vec3 band_col = b;
		vec3 low = mix(ground_color, band_col, smoothstep(-14.0, 0.0, el));
		photo = mix(low, photo, smoothstep(clip_deg - fade_deg, clip_deg, el));
	}
	COLOR = photo * exposure;
}
