shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Music Mode light effects on the highway (all additive, made for flat
// QuadMeshes lying on the road):
// mode 0 = a soft line along the quad (the lane strings),
// mode 1 = beat lines (a MultiMesh; INSTANCE_CUSTOM.x = brightness),
// mode 2 = a hit ring spreading out (`progress` 0..1),
// mode 3 = boost streaks rushing down the road (`scroll`, `amount`),
// mode 4 = a flat colour (`amount`).
uniform int mode = 0;
uniform vec4 color : source_color = vec4(1.0);
uniform float amount = 1.0;
uniform float progress = 1.0;
uniform float scroll = 0.0;
varying float inst;

void vertex() {
	inst = mode == 1 ? INSTANCE_CUSTOM.x : 1.0;
}

float hash(float n) { return fract(sin(n) * 43758.5453); }

void fragment() {
	vec3 c = color.rgb;
	float a = 0.0;
	if (mode == 0) {
		a = smoothstep(0.5, 0.0, abs(UV.x - 0.5)) * amount;
	} else if (mode == 1) {
		a = smoothstep(0.5, 0.1, abs(UV.y - 0.5)) * inst * amount;
	} else if (mode == 2) {
		float r = length(UV - 0.5) * 2.0;
		float ring = mix(0.25, 0.95, progress);
		a = smoothstep(0.12, 0.0, abs(r - ring)) * (1.0 - progress) * amount;
		a += smoothstep(0.5, 0.0, r) * (1.0 - progress) * 0.6 * amount;
	} else if (mode == 3) {
		float col = floor(UV.x * 28.0);
		float speed = 1.5 + hash(col) * 2.0;
		float y = fract(UV.y * 3.0 + scroll * speed * 0.02 + hash(col + 7.0));
		float streak = smoothstep(0.0, 0.25, y) * smoothstep(0.45, 0.25, y);
		float lane_mask = smoothstep(0.5, 0.2, abs(fract(UV.x * 28.0) - 0.5));
		a = streak * lane_mask * 0.5 * amount;
		a += 0.08 * amount;
	} else {
		a = amount;
	}
	// (Colour and alpha separately: the highway's view is transparent, and
	// writing full alpha where nothing glows left black patches past its edges.)
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0);
}
