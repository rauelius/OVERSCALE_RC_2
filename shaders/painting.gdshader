shader_type spatial;
// A painted landscape in a museum frame (Wadsworth): a warm sky with
// clouds, blue far mountains, green hills, a few dark cypresses, all from
// the face's UV and a seed, so every canvas differs.
uniform float seed = 0.0;
uniform vec3 sky_a : source_color = vec3(0.45, 0.65, 0.9);
uniform vec3 sky_b : source_color = vec3(0.98, 0.85, 0.62);

float hash(float n) { return fract(sin(n * 91.345 + seed * 13.17) * 43758.5453); }
float noise1(float x) {
	float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(hash(i), hash(i + 1.0), f);
}

void fragment() {
	vec2 uv = UV;
	float y = 1.0 - uv.y;            // 0 at the bottom
	vec3 col = mix(sky_b, sky_a, smoothstep(0.35, 1.0, y));
	// Clouds: soft lumps in the upper sky.
	float cl = noise1(uv.x * 6.0 + seed * 3.0) * noise1(uv.x * 13.0 + 7.0 + seed);
	col = mix(col, vec3(1.0, 0.97, 0.92), smoothstep(0.25, 0.45, cl) * smoothstep(0.62, 0.78, y) * (1.0 - smoothstep(0.88, 0.98, y)));
	// Far mountains.
	float m = 0.48 + 0.16 * noise1(uv.x * 4.0 + seed * 2.0) + 0.06 * noise1(uv.x * 11.0 + seed);
	col = mix(col, vec3(0.45, 0.5, 0.68), step(y, m));
	// Hills.
	float h = 0.32 + 0.1 * noise1(uv.x * 3.0 + 5.0 + seed) + 0.04 * noise1(uv.x * 9.0 + seed * 4.0);
	col = mix(col, mix(vec3(0.32, 0.5, 0.22), vec3(0.55, 0.62, 0.3), noise1(uv.x * 7.0 + seed)), step(y, h));
	// Foreground field.
	col = mix(col, vec3(0.42, 0.55, 0.22), step(y, 0.16 + 0.03 * noise1(uv.x * 5.0 + seed)));
	// Cypresses: a few tall dark flames.
	for (int i = 0; i < 4; i++) {
		float cx = hash(float(i) + 1.0) * 0.9 + 0.05;
		float ch = 0.35 + hash(float(i) + 9.0) * 0.35;
		float base = h - 0.05;
		float t = clamp((y - base) / ch, 0.0, 1.0);
		float half_w = 0.03 * (1.0 - t) * smoothstep(0.0, 0.15, t) + 0.004;
		if (y > base && y < base + ch && abs(uv.x - cx) < half_w) {
			col = vec3(0.1, 0.22, 0.1);
		}
	}
	// A painterly grain.
	col *= 0.92 + 0.12 * noise1(uv.x * 140.0 + uv.y * 97.0);
	ALBEDO = col;
	ROUGHNESS = 0.85;
}
