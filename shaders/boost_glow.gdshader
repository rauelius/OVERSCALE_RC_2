shader_type canvas_item;
// The boost meter's overcharge halo; `amount` fades and boosts it.
uniform float amount = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(c.rgb * (0.8 + 0.6 * amount), c.a * clamp(amount, 0.0, 1.0));
}
