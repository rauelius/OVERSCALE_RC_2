shader_type spatial;
// Marble columns with painted bands (teal and sky blue, a thin gold line),
// as in the Meriden Square concept. Bands sit at fixed heights in the
// world, so all the columns match (floors are at 0 and 14).
uniform vec3 marble : source_color = vec3(0.86, 0.82, 0.76);
uniform vec3 vein : source_color = vec3(0.62, 0.58, 0.55);
uniform vec3 teal : source_color = vec3(0.2, 0.55, 0.58);
uniform vec3 blue : source_color = vec3(0.45, 0.7, 0.85);
uniform vec3 gold : source_color = vec3(0.9, 0.72, 0.35);
varying vec3 wp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float band(float y, float a, float b) {
	float aa = fwidth(y) + 0.01;
	return smoothstep(a - aa, a + aa, y) * (1.0 - smoothstep(b - aa, b + aa, y));
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = vec2(atan(wp.x, wp.z) * 2.0 + wp.x * 0.3, wp.y * 0.6);
	float v = 1.0 - smoothstep(0.0, 0.05, abs(noise(q * 1.5 + noise(q * 4.0) * 1.2) - 0.5));
	vec3 col = mix(marble, vein, v * 0.55) * (0.95 + 0.08 * noise(q * 8.0));
	float m = 0.0;
	vec3 bc = col;
	for (int k = 0; k < 2; k++) {
		float y0 = k == 0 ? 0.0 : 14.0;
		float t1 = band(wp.y, y0 + 4.2, y0 + 5.6);
		float t2 = band(wp.y, y0 + 5.9, y0 + 6.5);
		float g1 = band(wp.y, y0 + 5.65, y0 + 5.85) + band(wp.y, y0 + 4.0, y0 + 4.15);
		bc = mix(bc, teal * (0.9 + 0.15 * noise(q * 6.0)), t1);
		bc = mix(bc, blue, t2);
		bc = mix(bc, gold, g1);
		m = max(m, g1);
	}
	ALBEDO = bc;
	ROUGHNESS = mix(0.18, 0.3, m);
	METALLIC = m * 0.8;
	SPECULAR = 0.6;
}
