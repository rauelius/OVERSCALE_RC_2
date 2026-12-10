shader_type spatial;
// (Dec 8, Rauel Q24) A small mud splat lying on the road where a clump
// landed; it fades out. Lit by the scene.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap;
instance uniform float fade = 1.0;
instance uniform vec3 tint : source_color = vec3(0.2, 0.13, 0.07);   // (Dec 8, Q24: the ground's own mud)

void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = tint * (0.8 + 0.4 * t.r);
	ROUGHNESS = 0.8;
	ALPHA = t.a * fade * 0.9;
}
