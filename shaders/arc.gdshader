shader_type spatial;
// Electric arcs (boost static): bright, additive, glow-friendly.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float energy = 2.6;
void fragment() {
	ALBEDO = COLOR.rgb * energy;
}
