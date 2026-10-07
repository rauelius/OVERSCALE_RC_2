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

void sky() {
	vec3 photo = texture(source_panorama, SKY_COORDS).rgb;
	float el = degrees(asin(clamp(EYEDIR.y, -1.0, 1.0)));
	if (el < clip_deg) {
		float v = 0.5 - (clip_deg + 1.5) / 180.0;
		// Averaged over a wide arc (about 40 degrees), so a single tree or
		// mast poking above the line doesn't streak down; the glow towards
		// the sun still comes through.
		vec3 band = vec3(0.0);
		for (int i = -6; i <= 6; i++) {
			band += texture(source_panorama, vec2(SKY_COORDS.x + float(i) * 0.009, v)).rgb;
			band += texture(source_panorama, vec2(SKY_COORDS.x + float(i) * 0.009, v - 0.02)).rgb;
		}
		band /= 26.0;
		vec3 low = mix(ground_color, band, smoothstep(-14.0, 0.0, el));
		photo = mix(low, photo, smoothstep(clip_deg - fade_deg, clip_deg, el));
	}
	COLOR = photo * exposure;
}
