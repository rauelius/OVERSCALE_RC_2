shader_type spatial;
// The Music Lounge 3D stage's video wall (Nov 1, 2026): animated patterns
// in the show's colours, pulsing on the beat. mode: 0 bars (a level meter),
// 1 rings, 2 stripes, 3 a checker pulse.
render_mode unshaded, cull_disabled;

uniform vec4 col_a : source_color = vec4(1.0, 0.3, 0.6, 1.0);
uniform vec4 col_b : source_color = vec4(0.3, 0.4, 1.0, 1.0);
uniform float beat = 0.0;
uniform float level = 0.5;
uniform int mode = 0;
uniform float glow = 1.6;

float hash(float n) { return fract(sin(n * 91.7) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	float pulse = exp(-beat * 5.0);
	float v = 0.0;
	if (mode == 0) {
		float col = floor(uv.x * 24.0);
		float h = 0.15 + level * 0.7 * (0.5 + 0.5 * sin(TIME * (2.0 + hash(col) * 4.0) + col)) + pulse * 0.2;
		float cell = step(0.15, fract(uv.x * 24.0)) * step(0.2, fract(uv.y * 16.0));
		v = step(1.0 - uv.y, h) * cell;
	} else if (mode == 1) {
		float d = length((uv - 0.5) * vec2(2.2, 1.0));
		v = smoothstep(0.35, 0.0, abs(fract(d * 4.0 - TIME * (0.6 + level)) - 0.5)) * (0.5 + pulse);
	} else if (mode == 2) {
		v = step(0.5, fract((uv.x + uv.y * 0.6) * 8.0 - TIME * (0.4 + level * 1.2))) * (0.45 + pulse * 0.55);
	} else {
		vec2 g = floor(uv * vec2(16.0, 8.0));
		v = step(0.5, fract(hash(g.x + g.y * 31.0 + floor(TIME * (2.0 + level * 4.0))) )) * (0.4 + pulse * 0.6);
	}
	vec3 c = mix(col_b.rgb, col_a.rgb, clamp(uv.y + 0.3 * sin(TIME + uv.x * 3.0), 0.0, 1.0));
	ALBEDO = c * v * glow + vec3(0.02);
}
