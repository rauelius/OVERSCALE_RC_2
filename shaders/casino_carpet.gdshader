shader_type spatial;
// Casino floor carpet (Foxwood): wine red with gold scrolls and little
// stars, from world x/z (matches road style 26 without its LED edges).
uniform vec3 base : source_color = vec3(0.42, 0.06, 0.1);
uniform vec3 gold : source_color = vec3(0.8, 0.58, 0.18);
varying vec3 wp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float band(float x, float c, float hw) { return 1.0 - smoothstep(hw * 0.7, hw, abs(x - c)); }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	float scroll = band(fract(length(fract(p / 3.0) - 0.5) * 3.0 + noise(p * 0.3) * 0.3), 0.5, 0.06);
	float star = step(0.9, hash(floor(p * 0.9))) * step(length(fract(p * 0.9) - 0.5), 0.18);
	vec3 col = base * (0.85 + 0.25 * noise(p * 0.5));
	col = mix(col, gold, scroll * 0.7);
	col = mix(col, vec3(0.95, 0.85, 0.4), star);
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
