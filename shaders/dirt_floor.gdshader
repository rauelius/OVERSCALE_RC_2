shader_type spatial;
// Packed dirt for the stadium floor between the roads: lighter, compacted
// earth with faint drag marks. World-space so it tiles seamlessly.

uniform vec3 base_color : source_color = vec3(0.5, 0.36, 0.23);
uniform vec3 dark_color : source_color = vec3(0.33, 0.22, 0.13);

varying vec3 world_pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float n = noise2(p * 0.05) * 0.55 + noise2(p * 0.4) * 0.3 + hash(floor(p * 5.0)) * 0.15;
	float drag = noise2(vec2(p.x * 0.02, p.y * 0.6)) * 0.15;
	ALBEDO = mix(dark_color, base_color, clamp(n + drag, 0.0, 1.0));
	ROUGHNESS = 0.98;
}
