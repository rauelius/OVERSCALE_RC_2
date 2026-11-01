shader_type spatial;
// Chasing lights along an edge (Nov 1, 2026: the Music Lounge 3D stage).
render_mode unshaded;

uniform vec4 color : source_color = vec4(1.0, 0.8, 0.5, 1.0);
uniform float speed = 1.5;
uniform float count = 24.0;
uniform float glow = 2.0;

void fragment() {
	float f = fract(UV.x * count - TIME * speed);
	float on = smoothstep(0.5, 0.0, abs(f - 0.25));
	ALBEDO = color.rgb * (0.35 + 0.9 * on) * glow;
}
