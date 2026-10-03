shader_type spatial;
// Pond / kiddie-pool water: bright turquoise with gentle moving ripples.

uniform vec3 shallow : source_color = vec3(0.2, 0.85, 0.85);
uniform vec3 deep : source_color = vec3(0.04, 0.45, 0.62);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz * 0.08;
	float r = sin(p.x * 3.0 + TIME * 0.8) * sin(p.y * 2.6 - TIME * 0.6) * 0.5 + 0.5;
	ALBEDO = mix(deep, shallow, 0.35 + r * 0.25);
	ROUGHNESS = 0.08;
	METALLIC = 0.0;
	SPECULAR = 0.7;
	NORMAL_MAP = vec3(0.5 + 0.08 * cos(p.x * 3.0 + TIME), 0.5 + 0.08 * cos(p.y * 2.6 - TIME * 0.7), 1.0);
}
