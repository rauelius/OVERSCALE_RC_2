shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
// Surf along the shoreline: lines of white foam rolling in toward the beach
// and fading out on the sand. UV.x runs 0 (sea side) to 1 (beach side),
// UV.y is distance along the shore.

uniform vec3 foam : source_color = vec3(0.96, 0.98, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float u = UV.x;
	float along = UV.y;
	float wob = noise2(vec2(along * 0.08, TIME * 0.2)) * 0.25;
	// Two waves at a time, each rolling from the sea edge to the shore.
	float a = 0.0;
	for (int k = 0; k < 2; k++) {
		float phase = fract(TIME * 0.12 + float(k) * 0.5);
		float front = phase * 1.1 + wob - 0.1;
		float band = 1.0 - smoothstep(0.0, 0.06, abs(u - front));
		float wash = smoothstep(front - 0.35, front, u) * (1.0 - step(front, u)) * 0.35;
		a = max(a, (band * 0.9 + wash) * (1.0 - phase * 0.6));
	}
	a *= smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(0.85, 1.0, u));
	a *= 0.6 + 0.4 * noise2(vec2(along * 0.4, u * 6.0 + TIME));
	ALBEDO = foam;
	ALPHA = clamp(a, 0.0, 0.9);
}
