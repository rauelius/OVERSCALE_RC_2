shader_type spatial;
render_mode unshaded, cull_disabled, blend_add;
// Boost pad: bright chevrons scrolling forward (toward -Z / UV.y = 0).

uniform vec3 color : source_color = vec3(1.0, 0.55, 0.08);
uniform float speed = 2.5;

void fragment() {
	vec2 uv = UV;
	// (Minus: the chevrons' tips point forward, the way the pad sends you.)
	float v = fract(uv.y * 3.0 - abs(uv.x - 0.5) * 1.6 + TIME * speed);
	float chevron = smoothstep(0.0, 0.08, v) * (1.0 - smoothstep(0.35, 0.45, v));
	float edge = 1.0 - smoothstep(0.42, 0.5, abs(uv.x - 0.5));
	ALBEDO = color * (0.35 + chevron * 1.6) * edge;
	ALPHA = 1.0;
}
