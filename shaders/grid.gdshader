shader_type spatial;
// Simple grid floor so you can see how fast you're moving.
// Lines are drawn in world space, so they stay put as the car drives over them.

uniform vec3 base_color : source_color = vec3(0.18, 0.2, 0.24);
uniform vec3 line_color : source_color = vec3(0.7, 0.72, 0.8);
uniform float cell_size = 4.0;
uniform float line_width = 0.06;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = world_pos.xz / cell_size;
	vec2 grid = abs(fract(cell - 0.5) - 0.5) / fwidth(cell);
	float line = 1.0 - clamp(min(grid.x, grid.y) - line_width * 10.0, 0.0, 1.0);
	ALBEDO = mix(base_color, line_color, line * 0.5);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
