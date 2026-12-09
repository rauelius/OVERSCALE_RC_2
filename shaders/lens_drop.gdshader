shader_type canvas_item;
// (Dec 8, Rauel Q28) A raindrop on the camera: the view behind it turned
// upside down like a little lens, a dark rim, a bright glint at the top and
// a lit crescent at the bottom.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

void fragment() {
	float a = texture(TEXTURE, UV).a;
	vec2 c = (UV - 0.5) / 0.22;   // (the drop's own size: the soft disk in the middle)
	// (Flipped: what's above the drop shows at its bottom, as through a lens.)
	vec3 s = texture(screen_tex, SCREEN_UV - c * SCREEN_PIXEL_SIZE * 40.0).rgb;
	float inner = smoothstep(0.35, 0.7, a);
	float ring = (1.0 - inner) * smoothstep(0.05, 0.35, a);
	float glint = smoothstep(0.22, 0.0, length(c - vec2(-0.3, -0.35)));
	float crescent = smoothstep(0.35, 0.75, length(c)) * smoothstep(0.0, 0.5, c.y) * inner;
	vec3 col = mix(s, vec3(dot(s, vec3(0.33))), 0.25) * 1.12 + 0.04;
	col = col - ring * 0.35 + glint * 0.8 + crescent * 0.25;
	COLOR = vec4(col, clamp(a * 2.2, 0.0, 1.0) * COLOR.a);
}
