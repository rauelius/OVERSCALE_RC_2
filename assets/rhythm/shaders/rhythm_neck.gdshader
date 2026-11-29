shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Music Mode's highway (Oct 16, 2026 redesign, Rauel: "easier on the
// eyes"): a calm dark neck with thin lane dividers, a soft glow of each
// lane's colour near the fret buttons, darker edges, and a faint tint from
// the song's place. Unshaded, so it looks the same on every PC.
//
// Optional picture (`image`, `has_image`): a highway image that tiles
// along the road, the way custom highways work in other games. UV.x goes
// 0..1 across; UV.y is distance in metres (it scrolls with the notes);
// `image_metres` is how long one copy of the picture is.

uniform vec3 base : source_color = vec3(0.045, 0.045, 0.06);
uniform vec3 tint : source_color = vec3(0.5);
uniform float tint_amount = 0.22;
uniform bool has_image = false;
uniform sampler2D image : source_color, filter_linear_mipmap, repeat_enable;
uniform float image_metres = 13.0;
uniform float image_brightness = 0.8;
uniform float lines = 1.0;          // lane dividers' strength (0 = none)
uniform vec3 lane_colors[5] : source_color;
uniform float lane_glow = 0.35;
uniform float hit_m = 0.0;          // the hit line's distance (UV.y there), set every frame
uniform float boost = 0.0;
uniform vec3 boost_color : source_color = vec3(0.3, 0.75, 1.0);
uniform float opacity = 0.6;   // (Nov 28, Rauel Q28: 40% see-through; was 0.94)

void fragment() {
	float x = UV.x;
	float d = UV.y;
	vec3 col = mix(base, tint * 0.18 + base, tint_amount);
	if (has_image) {
		vec3 img = texture(image, vec2(x, d / image_metres)).rgb;
		col = img * image_brightness;
	}
	// Darker towards the edges, a touch lighter down the middle.
	float edge = smoothstep(0.0, 0.5, 0.5 - abs(x - 0.5));
	col *= 0.7 + 0.45 * edge;
	// Thin lane dividers, steady (no dashes to shimmer).
	float lx = x * 5.0;
	float fw = fwidth(lx) * 1.5;
	float divider = 0.0;
	for (int k = 1; k < 5; k++) {
		divider = max(divider, 1.0 - smoothstep(0.012, 0.012 + fw, abs(lx - float(k))));
	}
	col = mix(col, vec3(0.62, 0.64, 0.72), divider * 0.35 * lines);
	// Each lane's colour glowing softly up from the fret buttons.
	int lane = clamp(int(floor(lx)), 0, 4);
	float from_hit = d - hit_m;                   // metres up the road from the hit line
	float near_glow = exp(-max(from_hit, 0.0) * 0.18) * smoothstep(-2.0, 0.0, from_hit);
	float lane_mid = 1.0 - smoothstep(0.0, 0.5, abs(fract(lx) - 0.5));
	col += lane_colors[lane] * near_glow * lane_glow * (0.35 + 0.65 * lane_mid) * 0.5;
	// Boost: a cool wash.
	col = mix(col, col * 0.6 + boost_color * 0.25, boost);
	ALBEDO = col;
	ALPHA = opacity;
}
