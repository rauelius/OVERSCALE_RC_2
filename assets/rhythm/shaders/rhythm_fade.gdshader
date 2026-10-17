shader_type canvas_item;
// Music Mode: fades the far end of the highway into the background.
uniform float fade_top = 0.2;
uniform float fade_bottom = 0.46;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.a *= smoothstep(fade_top, fade_bottom, UV.y);
	COLOR = c;
}
