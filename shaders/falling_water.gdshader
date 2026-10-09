shader_type spatial;
// A sheet of falling water on a quad (UV.y 0 at the top): streaks racing
// down, white where it starts and where it lands, see-through between.
render_mode cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 col : source_color = vec3(0.72, 0.92, 1.0);
uniform float speed = 2.2;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float t = TIME * speed;
	float streak = noise(vec2(UV.x * 22.0, UV.y * 3.0 - t)) * 0.6 + noise(vec2(UV.x * 55.0, UV.y * 7.0 - t * 1.6)) * 0.4;
	float foam = smoothstep(0.75, 1.0, UV.y) + smoothstep(0.12, 0.0, UV.y) * 0.6;
	float edge = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	vec3 c = mix(col * 0.75, vec3(1.0), clamp(streak * 0.6 + foam, 0.0, 1.0));
	ALBEDO = c;
	EMISSION = c * 0.35;
	ROUGHNESS = 0.1;
	ALPHA = clamp((0.35 + streak * 0.55 + foam * 0.5) * edge, 0.0, 0.92);
}
