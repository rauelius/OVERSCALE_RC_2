shader_type spatial;
// The open-world loading tunnel's walls and ceiling (Oct 14): dark concrete
// with a glowing orange strip along each wall. UV.x is the height up the
// wall (0 at the floor, 1 at the top; 2 on the ceiling), UV.y runs along.
render_mode cull_disabled;

void fragment() {
	vec3 c = vec3(0.30, 0.30, 0.31);
	float strip = step(0.6, UV.x) * step(UV.x, 0.66);
	float seam = step(fract(UV.y * 0.25), 0.04) * step(UV.x, 1.5);
	c = mix(c, vec3(0.22, 0.22, 0.23), seam);
	ALBEDO = pow(mix(c, vec3(1.0, 0.55, 0.15), strip), vec3(2.2));
	EMISSION = vec3(1.0, 0.45, 0.1) * strip * 3.0;
	ROUGHNESS = 0.92;
}
