shader_type spatial;
// (Nov 22) Orangeside Community College's pose slide show: a picture
// projected on the blue shell behind the band. Two pictures (each a cell of
// a sheet: sheet + uv rect) crossfade with `fade`; soft edges, a little
// projector flicker.
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform sampler2D sheet_a : source_color, filter_linear_mipmap;
uniform sampler2D sheet_b : source_color, filter_linear_mipmap;
uniform vec4 rect_a = vec4(0.0, 0.0, 1.0, 1.0);   // uv x, y, w, h
uniform vec4 rect_b = vec4(0.0, 0.0, 1.0, 1.0);
uniform float fade = 0.0;
uniform float brightness = 1.1;
uniform vec3 wall : source_color = vec3(0.3, 0.5, 0.85);

void fragment() {
	vec4 a = texture(sheet_a, rect_a.xy + UV * rect_a.zw);
	vec4 b = texture(sheet_b, rect_b.xy + UV * rect_b.zw);
	vec3 col = mix(a.rgb, b.rgb, smoothstep(0.0, 1.0, fade));
	// Light on a blue wall: the picture's colours, tinted a touch by the paint.
	col = col * mix(vec3(1.0), wall * 1.4, 0.12) * brightness;
	col *= 0.97 + 0.03 * sin(TIME * 47.0);
	vec2 d = abs(UV - 0.5) * 2.0;
	float edge = (1.0 - smoothstep(0.9, 1.0, d.x)) * (1.0 - smoothstep(0.9, 1.0, d.y));
	ALBEDO = col;
	ALPHA = edge * 0.95;
}
