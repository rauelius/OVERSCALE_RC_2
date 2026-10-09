shader_type spatial;
// Safety netting (the ball pit): a square mesh of dark cord, see-through
// between, the same cell size whatever the panel's size (world space).
render_mode cull_disabled;
uniform vec3 color : source_color = vec3(0.08, 0.06, 0.1);
uniform float cell = 0.35;
uniform float cord = 0.12;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = vec2(wp.x + wp.z, wp.y) / cell;
	vec2 f = abs(fract(p) - 0.5);
	float line = step(0.5 - cord, max(f.x, f.y));
	ALBEDO = color;
	ROUGHNESS = 0.9;
	ALPHA = line;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
