shader_type spatial;
// A tall window looking out on a sunny morning (Zen Leaf): soft blue sky,
// sunlit tree canopies close outside, a warm haze of light. Unshaded, so
// it reads as the light coming in. Panes side by side continue the view
// (it's drawn from where on the wall each pixel is).
render_mode unshaded, cull_back, shadows_disabled;
uniform vec3 sky_top : source_color = vec3(0.45, 0.68, 0.95);
uniform vec3 sky_low : source_color = vec3(0.92, 0.94, 0.9);
uniform vec3 leaf_lo : source_color = vec3(0.16, 0.32, 0.1);
uniform vec3 leaf_hi : source_color = vec3(0.78, 0.86, 0.38);
uniform float bright = 1.0;
varying vec3 wp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5;
	float r = 0.0;
	for (int i = 0; i < 4; i++) { r += noise(p) * a; p *= 2.07; a *= 0.5; }
	return r;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float s = wp.x + wp.z;
	float h = wp.y;
	vec3 col = mix(sky_low, sky_top, smoothstep(4.0, 30.0, h));
	// Two layers of trees: far ones paler, near ones taller and sunlit.
	float far_top = 9.0 + 5.0 * fbm(vec2(s * 0.03, 1.0));
	if (h < far_top) {
		col = mix(col, mix(leaf_lo, leaf_hi, 0.55) * 1.1 + 0.15, 0.7);
	}
	float near_top = 15.0 + 9.0 * fbm(vec2(s * 0.022, 7.0)) + 3.0 * noise(vec2(s * 0.25, 3.0));
	float f = fbm(vec2(s * 0.18, h * 0.18));
	if (h < near_top + (f - 0.5) * 4.0) {
		float lit = smoothstep(0.35, 0.75, fbm(vec2(s * 0.3 + 4.0, h * 0.3)) + (h - near_top) * 0.03 + 0.2);
		col = mix(leaf_lo, leaf_hi, lit);
		// a trunk here and there
		float tr = fract(s / 23.0);
		if (abs(tr - 0.5) < 0.02 && h < near_top - 6.0) {
			col = vec3(0.3, 0.22, 0.15);
		}
	}
	// The sun pouring in: a warm haze over the lot.
	col = mix(col, vec3(1.0, 0.93, 0.78), 0.18 + 0.12 * smoothstep(6.0, 22.0, h));
	ALBEDO = col * bright;
}
