shader_type canvas_item;
// Speed lines: thin white streaks rushing out from the middle of the
// screen toward the edges. `amount` 0..1 fades them in (boosting).

uniform float amount = 0.0;
uniform float aspect = 1.7778;

float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }

void fragment() {
	vec2 uv = UV - 0.5;
	uv.x *= aspect;
	float r = length(uv);
	float a = atan(uv.y, uv.x) / 6.28318 + 0.5;
	float k = 110.0;
	float cell = a * k;
	float id = floor(cell);
	float rnd = hash(id);
	float rnd2 = hash(id + 31.7);
	// Only some of the spokes carry a streak, each at its own pace.
	float on = step(0.45, rnd);
	float f = fract(cell);
	float thin = smoothstep(0.0, 0.04, f) * (1.0 - smoothstep(0.06 + rnd2 * 0.05, 0.14 + rnd2 * 0.06, f));
	float t = fract(r * (0.9 + rnd2 * 0.6) - TIME * (1.6 + rnd * 2.2) - rnd2);
	float streak = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.3, 0.55, t));
	// Clear in the middle (where the car is), strongest at the edges.
	float mask = smoothstep(0.32, 0.75, r);
	COLOR = vec4(1.0, 1.0, 1.0, on * thin * streak * mask * amount * 0.6);
}
