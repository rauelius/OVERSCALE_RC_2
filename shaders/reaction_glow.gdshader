shader_type canvas_item;
// A soft coloured glow behind the frame (state effects).
uniform vec4 color = vec4(1.0, 0.5, 0.1, 0.0);
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.0, 1.25);
	float d = length(p);
	float g = 1.0 - smoothstep(0.15, 0.62, d);
	COLOR = vec4(color.rgb, color.a * g);
}
