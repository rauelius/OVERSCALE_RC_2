shader_type spatial;
render_mode unshaded;
// Music Mode: the slim rails along the highway's edges. A dark bar with a
// glowing line that brightens as the multiplier climbs (`glow`) and turns
// to `boost_color` while boosting. Soft light pulses run along it with the
// music's beat (`beat`, 0..1 just after a beat).
uniform vec3 line_color : source_color = vec3(1.0, 0.5, 0.15);
uniform float glow = 0.2;
uniform float beat = 0.0;
varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec3 c = vec3(0.12, 0.12, 0.14);
	// The bright line along the top inner edge.
	float top = smoothstep(0.0, 0.012, lp.y);
	float k = clamp(0.25 + glow + beat * 0.35, 0.0, 1.6);
	c = mix(c, line_color * k, top);
	ALBEDO = c;
}
