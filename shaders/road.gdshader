shader_type spatial;
render_mode cull_disabled;
// Road surface. UV.x goes 0..1 across the road, UV.y is distance along it,
// UV2.x is the road width, so markings are drawn in real units.
// style: 0 = asphalt, 1 = wooden plank top, 2 = magnetic, 3 = plank sides.

uniform int style = 0;
uniform vec3 asphalt : source_color = vec3(0.045, 0.045, 0.055);
uniform vec3 paint : source_color = vec3(0.93, 0.93, 0.9);
uniform vec3 wood : source_color = vec3(0.62, 0.42, 0.24);
uniform vec3 hazard : source_color = vec3(1.0, 0.78, 0.1);
uniform vec3 magnet : source_color = vec3(0.55, 0.3, 1.0);
uniform float edge_inset = 0.7;
uniform float line_width = 0.3;
uniform float lane_width = 7.0;
uniform float dash_length = 5.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float band(float x, float center, float half_width) {
	float aa = fwidth(x) * 1.2;
	return 1.0 - smoothstep(half_width - aa, half_width + aa, abs(x - center));
}

void fragment() {
	float w = max(UV2.x, 1.0);
	float x = UV.x * w;
	float d = UV.y;
	if (style == 0 || style == 2) {
		vec3 base = style == 0 ? asphalt : magnet * 0.45;
		// Fine grain so the surface reads as asphalt at speed.
		float grain = hash(floor(vec2(x, d) * 3.0)) * 0.015;
		vec3 col = base + vec3(grain);
		float lines = max(band(x, edge_inset, line_width * 0.5), band(x, w - edge_inset, line_width * 0.5));
		float lanes = max(1.0, floor(w / lane_width + 0.5));
		float lw = w / lanes;
		float k = floor(x / lw + 0.5);
		float dash = step(mod(d, dash_length * 2.0), dash_length);
		if (k >= 1.0 && k <= lanes - 1.0) {
			lines = max(lines, band(x, k * lw, line_width * 0.5) * dash);
		}
		vec3 line_col = style == 0 ? paint : vec3(0.85, 0.75, 1.0);
		ALBEDO = mix(col, line_col, lines);
		ROUGHNESS = 0.85;
		if (style == 2) {
			EMISSION = magnet * 0.06;
		}
	} else {
		// Wooden planks laid across the road, with hazard-striped edges.
		float plank = floor(d / 1.6);
		float seam = band(fract(d / 1.6), 0.0, 0.02) + band(fract(d / 1.6), 1.0, 0.02);
		float tint = hash(vec2(plank, 3.0)) * 0.18 - 0.09;
		float grain = sin(x * 9.0 + hash(vec2(plank, 7.0)) * 30.0) * 0.03;
		vec3 col = wood * (1.0 + tint + grain);
		col = mix(col, col * 0.45, clamp(seam, 0.0, 1.0));
		if (style == 1) {
			float edge = step(x, 0.8) + step(w - 0.8, x);
			float stripe = step(0.5, fract((d + x) / 2.4));
			vec3 hz = mix(hazard, vec3(0.05), stripe);
			col = mix(col, hz, clamp(edge, 0.0, 1.0));
		}
		ALBEDO = col;
		ROUGHNESS = 0.9;
	}
}
