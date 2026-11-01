shader_type spatial;
// A visible beam of stage light through the haze (Nov 1, 2026): a cone,
// bright at the lamp, fading along its length and at its edges. Added light.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.8, 0.5, 1.0);
uniform float strength = 0.12;

void fragment() {
	// (UV.y runs along the cone from the lamp; the view angle fades the edges.)
	float along = 1.0 - UV.y;
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	ALBEDO = color.rgb * strength * along * along * edge;
}
