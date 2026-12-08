// Shared helpers for the code-made effects. No textures are needed.
// Each helper is one of the building blocks from the Blender tutorial, written for Godot.

// A cheap random number from a grid position.
float fx_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Smooth noise, 0..1 (the tutorial's Noise texture).
float fx_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fx_hash(i);
	float b = fx_hash(i + vec2(1.0, 0.0));
	float c = fx_hash(i + vec2(0.0, 1.0));
	float d = fx_hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// The same noise, but it repeats every `period` steps along x, so it has no seam
// when x goes once around a ring, a cylinder or a cone. `period` must be a whole number.
float fx_noise_wrap(vec2 p, float period) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, period);
	float x1 = mod(i.x + 1.0, period);
	float a = fx_hash(vec2(x0, i.y));
	float b = fx_hash(vec2(x1, i.y));
	float c = fx_hash(vec2(x0, i.y + 1.0));
	float d = fx_hash(vec2(x1, i.y + 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Cell noise, 0 at a cell's centre and growing toward its edge (the tutorial's Voronoi texture).
float fx_cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d = 1.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(fx_hash(i + g), fx_hash(i + g + 31.7));
			d = min(d, length(g + o - f));
		}
	}
	return d;
}

// The sharp mask (the tutorial's Map Range set to greater than): 1 where value is over the
// threshold, 0 under it. `soft` is the width of the edge; keep it small for a crisp toy look.
float fx_mask(float value, float threshold, float soft) {
	return smoothstep(threshold - soft, threshold + soft, value);
}

// Easing (the tutorial's Float Curve): fast start, slow finish.
float fx_ease_out(float t) {
	t = clamp(t, 0.0, 1.0);
	float u = 1.0 - t;
	return 1.0 - u * u * u;
}

// A timing window (the tutorial's Color Ramp): 0 before `start`, 1 after `end`.
float fx_window(float t, float start, float end) {
	return clamp((t - start) / max(end - start, 0.0001), 0.0, 1.0);
}

// Turn a point around the middle (used by the swirl).
vec2 fx_rotate(vec2 p, float a) {
	float s = sin(a);
	float c = cos(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}
