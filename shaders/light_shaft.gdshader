shader_type spatial;
// A soft beam of sunlight (a cylinder): additive, brightest down the middle
// as seen from the camera, fading out at both ends.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.86, 0.6);
uniform float strength = 0.08;
varying float along;

void vertex() {
	along = VERTEX.y + 0.5;   // a 1-high cylinder: 0 at the bottom, 1 at the top
}

void fragment() {
	float edge = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	float ends = smoothstep(0.0, 0.35, along) * smoothstep(1.0, 0.75, along);
	ALBEDO = color * strength * edge * ends;
}
