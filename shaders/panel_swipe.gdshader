shader_type canvas_item;
// (Nov 24, Rauel) The comic vignettes' panel change: the screen goes black,
// the next panel is put in behind, and it swipes back in out of the black.
// A black cover over the picture: `progress` 0 = all black, 1 = all clear.
// `mode`: 0 up, 1 down, 2 left, 3 right, 4 a growing star.
uniform float progress : hint_range(0.0, 1.0) = 1.0;
uniform int mode = 0;
uniform float aspect = 1.7778;
uniform float soft = 0.02;

// A 5-point star's signed distance (point up): r its outer radius, rf how
// deep the inner corners are.
float star5(vec2 p, float r, float rf) {
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-0.809016994375, -0.587785252292);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

void fragment() {
	vec2 uv = UV;
	float e = 1.0 - (1.0 - progress) * (1.0 - progress);   // ease out
	float clear = 0.0;   // 1 where the panel shows
	float edge = e * (1.0 + 2.0 * soft) - soft;
	if (mode == 0) {
		clear = smoothstep(1.0 - edge - soft, 1.0 - edge + soft, uv.y);
	} else if (mode == 1) {
		clear = 1.0 - smoothstep(edge - soft, edge + soft, uv.y);
	} else if (mode == 2) {
		clear = smoothstep(1.0 - edge - soft, 1.0 - edge + soft, uv.x);
	} else if (mode == 3) {
		clear = 1.0 - smoothstep(edge - soft, edge + soft, uv.x);
	} else {
		vec2 p = vec2((uv.x - 0.5) * aspect, 0.5 - uv.y);
		// A quarter turn as it grows, then big enough to clear the corners.
		float a = (1.0 - e) * 1.2566;
		p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
		float d = star5(p, e * 2.3, 0.5);
		clear = 1.0 - smoothstep(-soft, soft, d);
	}
	if (progress >= 1.0) {
		clear = 1.0;
	}
	COLOR = vec4(0.0, 0.0, 0.0, 1.0 - clear);
}
