shader_type canvas_item;
// A Battlesville face portrait (Oct 17): one driver's face atlas, blending
// from the previous frame to the current one, on a warm backdrop, cut to
// the HUD frame's window by the mask. Same flash / bright / glow as the
// racing portrait (reaction_portrait.gdshader).
uniform sampler2D sheet : filter_linear_mipmap;
uniform sampler2D mask : filter_linear;
uniform vec4 region_a = vec4(0.0, 0.0, 0.25, 0.1666);   // the previous frame (x, y, w, h in UV)
uniform vec4 region_b = vec4(0.0, 0.0, 0.25, 0.1666);   // the frame being blended to
uniform float mixv = 1.0;
uniform vec4 flash = vec4(1.0, 0.2, 0.1, 0.0);
uniform float bright = 1.0;
uniform vec4 glow = vec4(1.0, 0.6, 0.15, 0.0);
uniform vec4 back_top : source_color = vec4(0.10, 0.05, 0.03, 1.0);
uniform vec4 back_glow : source_color = vec4(0.85, 0.36, 0.08, 1.0);

void fragment() {
	vec4 a = texture(sheet, region_a.xy + UV * region_a.zw);
	vec4 b = texture(sheet, region_b.xy + UV * region_b.zw);
	// (premultiplied, so a blend between two frames has no dark fringe)
	vec4 c = mix(vec4(a.rgb * a.a, a.a), vec4(b.rgb * b.a, b.a), mixv);
	// The backdrop: dark at the top, a warm glow low behind the shoulders.
	float d = length((UV - vec2(0.5, 0.95)) * vec2(1.0, 1.4));
	vec3 back = mix(back_glow.rgb, back_top.rgb, smoothstep(0.0, 0.85, d));
	vec3 rgb = (back * (1.0 - c.a) + c.rgb) * bright;
	float m = texture(mask, UV).r;
	float edge = 1.0 - smoothstep(0.0, 0.18, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)));
	rgb += glow.rgb * glow.a * edge;
	rgb = mix(rgb, flash.rgb, flash.a);
	COLOR = vec4(rgb, m);
}
