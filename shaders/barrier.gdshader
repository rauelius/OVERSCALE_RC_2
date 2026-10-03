shader_type spatial;
render_mode cull_disabled;
// Edge barriers: bold alternating stripes so the road outline is easy to read.
// UV.y is distance along the road.

uniform vec3 color_a : source_color = vec3(0.95, 0.95, 0.92);
uniform vec3 color_b : source_color = vec3(0.92, 0.32, 0.14);
uniform float stripe_length = 3.0;

void fragment() {
	float s = step(0.5, fract(UV.y / (stripe_length * 2.0)));
	ALBEDO = mix(color_a, color_b, s);
	ROUGHNESS = 0.6;
}
