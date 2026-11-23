shader_type spatial;
// (Nov 23) A soft round contact shadow on a surface (the save screen's orbs).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float alpha = 0.45;
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = (1.0 - smoothstep(0.15, 1.0, r));
	ALBEDO = vec3(0.0);
	ALPHA = a * a * alpha;
}
