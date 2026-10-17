shader_type spatial;
// Music Mode: the red-and-white kerbs along both edges of the highway. The
// stripes move with the road; `glow` lights them as the multiplier climbs.
uniform vec3 color_a : source_color = vec3(0.96, 0.95, 0.92);
uniform vec3 color_b : source_color = vec3(0.92, 0.32, 0.14);
uniform float scroll = 0.0;      // how far the road has moved, world units
uniform float stripe = 0.7;
uniform float glow = 0.0;
uniform vec3 glow_color : source_color = vec3(1.0, 0.5, 0.1);
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float s = step(0.5, fract((scroll - wp.z) / (stripe * 2.0)));
	vec3 c = mix(color_a, color_b, s);
	ALBEDO = c;
	ROUGHNESS = 0.6;
	EMISSION = glow_color * glow * (0.6 + 0.4 * s);
}
