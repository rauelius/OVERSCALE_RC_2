shader_type spatial;
render_mode cull_disabled;
// Music Mode: the WheelBall highway, a mown pitch. Same mesh layout as the
// road shader: UV.x 0..1 across, UV.y = distance in metres, UV2.x = width.
uniform vec3 grass_a : source_color = vec3(0.16, 0.42, 0.12);
uniform vec3 grass_b : source_color = vec3(0.21, 0.52, 0.16);
uniform float stripe = 3.0;
uniform float edge_inset = 0.6;
uniform float line_width = 0.25;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	float w = max(UV2.x, 1.0);
	float x = UV.x * w;
	float d = UV.y;
	float s = step(0.5, fract(d / (stripe * 2.0)));
	vec3 c = mix(grass_a, grass_b, s);
	c *= 0.92 + 0.16 * hash(floor(vec2(x, d) * 6.0));
	float aa = fwidth(x) * 1.2;
	float edge = max(1.0 - smoothstep(line_width * 0.5 - aa, line_width * 0.5 + aa, abs(x - edge_inset)),
		1.0 - smoothstep(line_width * 0.5 - aa, line_width * 0.5 + aa, abs(x - (w - edge_inset))));
	float aad = fwidth(d) * 1.2;
	float halfway = 1.0 - smoothstep(line_width * 0.5 - aad, line_width * 0.5 + aad, abs(mod(d, 40.0) - 20.0));
	c = mix(c, vec3(0.95), max(edge, halfway * 0.9));
	ALBEDO = c;
	ROUGHNESS = 0.9;
}
