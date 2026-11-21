shader_type canvas_item;
// The boost meter's lit segments, clipped to the boost value along the
// slant of the segments, with brightness, a flowing sheen while boosting and
// a light streak (sweep) across the bar.
uniform float value = 0.0;          // 0..1
uniform float bright = 1.0;
uniform float flow = 0.0;           // 1 = sheen moving through the lit part
uniform float sweep = -1.0;         // 0..1.3 streak position, < 0 = none
uniform vec4 track = vec4(0.177, 0.895, 0.557, 0.105);  // x0, x1, y centre, slant (all in UV)
// (Nov 20) Another colour for the same gauge (BattlesVille's health, special,
// target): rgb the colour, a how much (0 = the racing orange).
uniform vec4 tint = vec4(1.0, 1.0, 1.0, 0.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float xs = UV.x + (UV.y - track.z) * track.w;     // along the segments' slant
	float t = (xs - track.x) / (track.y - track.x);   // 0 at the start, 1 at the end
	float lit = 1.0 - smoothstep(value - 0.012, value + 0.004, t);
	if (value <= 0.001) lit = 0.0;
	vec3 rgb = c.rgb * bright;
	// The leading edge burns a little hotter.
	rgb += vec3(1.0, 0.75, 0.3) * 0.5 * (1.0 - smoothstep(0.0, 0.04, abs(t - value + 0.01))) * step(0.01, value);
	// Flowing sheen while boosting.
	float sheen = pow(0.5 + 0.5 * sin((t * 9.0 - TIME * 6.0)), 6.0) * flow;
	rgb += vec3(1.0, 0.9, 0.6) * sheen * 0.35;
	// The light streak.
	if (sweep >= 0.0) {
		float s = 1.0 - smoothstep(0.0, 0.07, abs(t - (sweep * 1.2 - 0.1)));
		rgb += vec3(1.0, 0.95, 0.8) * s * 0.9;
	}
	if (tint.a > 0.0) {
		float lum = dot(rgb, vec3(0.3, 0.55, 0.15));
		rgb = mix(rgb, tint.rgb * lum * 1.7, tint.a);
	}
	COLOR = vec4(rgb, c.a * lit);
}
