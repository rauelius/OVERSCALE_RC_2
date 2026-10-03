shader_type spatial;
// Sandy wash floor with soft dune-like patches.

uniform vec3 sand : source_color = vec3(0.74, 0.52, 0.32);
uniform vec3 dark_sand : source_color = vec3(0.58, 0.38, 0.22);

varying vec3 world_pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = noise(world_pos.xz * 0.03) * 0.7 + noise(world_pos.xz * 0.4) * 0.3;
	ALBEDO = mix(dark_sand, sand, n);
	ROUGHNESS = 1.0;
}
