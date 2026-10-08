shader_type spatial;
// The bubble shield: clear in the middle, bright at the rim, with a soft
// band of light gliding up and down it while it's up.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform vec3 color : source_color = vec3(0.45, 1.0, 0.85);
uniform float strength = 1.0;
varying float h;

void vertex() {
	h = VERTEX.y;   // -1 (bottom) .. 1 (top) on the unit sphere
}

void fragment() {
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.2);
	float band_y = sin(TIME * 1.6) * 0.85;
	float band = exp(-pow((h - band_y) / 0.16, 2.0));
	float cells = 0.5 + 0.5 * sin(h * 26.0 + TIME * 0.7) * sin(atan(NORMAL.x, NORMAL.z) * 9.0);
	float a = 0.08 + rim * 0.55 + band * 0.22 + cells * 0.03;
	ALBEDO = color * (1.2 + band * 1.5 + rim * 0.8);
	ALPHA = clamp(a * strength, 0.0, 0.85);
}
