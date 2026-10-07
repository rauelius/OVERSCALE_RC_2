shader_type spatial;
// Track-Sus: a hot glow over the whole car (drawn as an overlay pass).
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 color : source_color = vec4(1.0, 0.7, 0.15, 1.0);
uniform float strength = 2.0;
void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.6);
	ALBEDO = color.rgb * strength * (0.25 + 1.2 * rim);
	ALPHA = 1.0;
}
