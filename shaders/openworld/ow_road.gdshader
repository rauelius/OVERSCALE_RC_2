shader_type spatial;
// The open-world test map's roads (Oct 14): asphalt with white edge lines and
// a dashed centre line. UV.x runs across the road (0 to 1), UV.y along it in
// game units.
render_mode cull_disabled;

void fragment() {
	float x = UV.x;
	vec3 c = vec3(0.17, 0.17, 0.18);
	float edge = step(x, 0.045) + step(0.955, x);
	float dash = step(abs(x - 0.5), 0.018) * step(fract(UV.y / 7.0), 0.5);
	c = mix(c, vec3(0.86, 0.86, 0.82), clamp(edge, 0.0, 1.0));
	c = mix(c, vec3(0.92, 0.78, 0.25), dash);
	ALBEDO = pow(c, vec3(2.2));   // (colours above are sRGB)
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
}
