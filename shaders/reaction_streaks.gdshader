shader_type canvas_item;
// Triple boost: fast orange wind streaks rushing past behind the portrait.
uniform float amount = 0.0;
float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }
void fragment() {
	vec2 uv = UV;
	float rows = 26.0;
	float id = floor(uv.y * rows);
	float r = hash(id);
	float speed = 2.5 + r * 4.0;
	float x = fract(uv.x * (0.7 + r) + TIME * speed + r * 7.0);
	float streak = smoothstep(0.0, 0.25, x) * (1.0 - smoothstep(0.35, 0.6, x));
	float thin = 1.0 - smoothstep(0.0, 0.5, abs(fract(uv.y * rows) - 0.5) * 2.0 - 0.2);
	float on = step(0.35, hash(id + 13.1));
	vec3 col = mix(vec3(1.0, 0.45, 0.05), vec3(1.0, 0.85, 0.5), r);
	// (Nov 5, Rauel: "just CUT in, not smooth") fade out toward every edge of the rect.
	float edge = smoothstep(0.0, 0.18, uv.x) * smoothstep(0.0, 0.18, 1.0 - uv.x)
		* smoothstep(0.0, 0.12, uv.y) * smoothstep(0.0, 0.12, 1.0 - uv.y);
	COLOR = vec4(col, streak * thin * on * amount * edge);
}
