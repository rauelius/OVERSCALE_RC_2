shader_type spatial;
// (Nov 27, Rauel) The ribbon boosts: T-Henny's waving rainbow, St. Germain's
// gold sparkling blanket, Winona's glowing purple wave. UV.x runs across the
// ribbon, UV.y from the car (0) to the tail (1).
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform int kind = 0;          // 0 rainbow, 1 gold, 2 purple
uniform float on = 1.0;        // grows in/out
uniform float time_s = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float sparkle(vec2 uv, float t) {
	vec2 cell = floor(uv * vec2(18.0, 40.0));
	float h = hash(cell);
	float blink = 0.5 + 0.5 * sin(t * (6.0 + h * 9.0) + h * 30.0);
	vec2 f = fract(uv * vec2(18.0, 40.0)) - 0.5;
	float d = length(f);
	return step(0.86, h) * blink * smoothstep(0.32, 0.0, d);
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	vec3 c;
	float glow = 1.0;
	if (kind == 0) {
		// Six bands across the ribbon.
		float b = floor(u * 6.0);
		if (b < 1.0) c = vec3(1.0, 0.18, 0.2);
		else if (b < 2.0) c = vec3(1.0, 0.55, 0.1);
		else if (b < 3.0) c = vec3(1.0, 0.92, 0.2);
		else if (b < 4.0) c = vec3(0.25, 0.9, 0.35);
		else if (b < 5.0) c = vec3(0.25, 0.55, 1.0);
		else c = vec3(0.65, 0.3, 0.95);
		glow = 1.25;
	} else if (kind == 1) {
		float sheen = 0.5 + 0.5 * sin(v * 22.0 - time_s * 7.0 + u * 3.0);
		c = mix(vec3(0.85, 0.6, 0.12), vec3(1.0, 0.9, 0.5), sheen);
		glow = 1.3;
	} else {
		float crest = 0.5 + 0.5 * sin(v * 16.0 - time_s * 6.0);
		c = mix(vec3(0.45, 0.12, 0.8), vec3(0.85, 0.5, 1.0), crest);
		glow = 1.6;
	}
	float s = sparkle(vec2(u, v - time_s * 0.6), time_s);
	c = c * glow + vec3(s) * 1.6;
	// Soft edges across, fading out toward the tail.
	float edge = smoothstep(0.0, 0.08, u) * smoothstep(1.0, 0.92, u);
	float tail = 1.0 - smoothstep(0.55, 1.0, v);
	ALBEDO = c;
	// (Nov 28, Rauel Q13: half as solid - you see the track through it.)
	ALPHA = clamp(edge * tail * on * 0.46 + s * tail * on * 0.5, 0.0, 1.0);
}
