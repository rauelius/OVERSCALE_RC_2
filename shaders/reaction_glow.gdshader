shader_type canvas_item;
// A soft coloured glow behind the frame (state effects).
uniform vec4 color = vec4(1.0, 0.5, 0.1, 0.0);
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.0, 1.25);
	float d = length(p);
	float g = 1.0 - smoothstep(0.15, 0.62, d);
	// (Nov 5) the glow reached the rect's sides at ~10%, leaving a hard line; fade to 0 there.
	float edge = smoothstep(0.0, 0.12, UV.x) * smoothstep(0.0, 0.12, 1.0 - UV.x)
		* smoothstep(0.0, 0.12, UV.y) * smoothstep(0.0, 0.12, 1.0 - UV.y);
	COLOR = vec4(color.rgb, color.a * g * edge);
}
