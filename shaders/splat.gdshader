shader_type spatial;
// (Dec 8, Rauel Q24) A small mud splat lying on the road where a clump
// landed; it fades out. Lit by the scene.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.2, 0.13, 0.07);
instance uniform float fade = 1.0;

void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = color * (0.8 + 0.4 * t.r);
	ROUGHNESS = 0.8;
	ALPHA = t.a * fade * 0.9;
}
