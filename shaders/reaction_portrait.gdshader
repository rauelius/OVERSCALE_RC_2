shader_type canvas_item;
// One driver's reaction portrait: a region of a reaction sheet, cut to the
// HUD frame's window by a mask, with a flash colour and brightness on top.
uniform sampler2D sheet : filter_linear_mipmap;
uniform sampler2D mask : filter_linear;
uniform vec4 region = vec4(0.0, 0.0, 0.1, 0.1);   // x, y, w, h in sheet UV
uniform vec4 flash = vec4(1.0, 0.2, 0.1, 0.0);     // rgb + strength
uniform float bright = 1.0;
uniform vec4 glow = vec4(1.0, 0.6, 0.15, 0.0);     // edge glow inside the window

void fragment() {
	vec4 c = texture(sheet, region.xy + UV * region.zw);
	float m = texture(mask, UV).r;
	vec3 rgb = c.rgb * bright;
	// A soft glow creeping in from the window's edge.
	float edge = 1.0 - smoothstep(0.0, 0.18, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)));
	rgb += glow.rgb * glow.a * edge;
	rgb = mix(rgb, flash.rgb, flash.a);
	COLOR = vec4(rgb, m);
}
