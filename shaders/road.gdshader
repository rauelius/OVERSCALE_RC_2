shader_type spatial;
render_mode cull_disabled;
// Road surface. UV.x goes 0..1 across the road, UV.y is distance along it,
// UV2.x is the road width, so markings are drawn in real units.
// style: 0 = asphalt, 1 = wooden plank top, 2 = magnetic, 3 = plank sides,
// 4 = packed dirt (stadium), 5 = dirt embankment sides, 6 = cracked asphalt,
// 7 = mountain gravel, 8 = castle stone, 9 = grass/dirt trail.

uniform int style = 0;
uniform vec3 asphalt : source_color = vec3(0.045, 0.045, 0.055);
uniform vec3 paint : source_color = vec3(0.93, 0.93, 0.9);
uniform vec3 wood : source_color = vec3(0.62, 0.42, 0.24);
uniform vec3 hazard : source_color = vec3(1.0, 0.78, 0.1);
uniform vec3 magnet : source_color = vec3(0.55, 0.3, 1.0);
uniform vec3 dirt : source_color = vec3(0.32, 0.2, 0.12);
uniform vec3 dirt_light : source_color = vec3(0.55, 0.4, 0.26);
uniform float edge_inset = 0.7;
uniform float line_width = 0.3;
uniform float lane_width = 7.0;
uniform float dash_length = 5.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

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
	} else if (style == 6) {
		// Old cracked asphalt: patchy, faded edge lines, dark crack lines.
		vec2 p = vec2(x, d);
		float n = noise2(p * 0.3);
		vec3 col = asphalt * 1.6 + vec3(0.05) * n + vec3(hash(floor(p * 3.0)) * 0.02);
		float cracks = 0.0;
		for (float k = 1.0; k < 4.0; k += 1.0) {
			float c = abs(noise2(p * 0.18 * k + k * 7.0) - 0.5);
			cracks = max(cracks, 1.0 - smoothstep(0.0, 0.025, c));
		}
		col = mix(col, vec3(0.015), cracks * 0.8);
		float lines = max(band(x, edge_inset, line_width * 0.5), band(x, w - edge_inset, line_width * 0.5)) * step(0.35, noise2(p * 0.5));
		ALBEDO = mix(col, paint * 0.7, lines);
		ROUGHNESS = 0.9;
	} else if (style == 7) {
		// Loose mountain gravel over dirt.
		vec2 p = vec2(x, d);
		float stones = hash(floor(p * 4.0));
		vec3 col = mix(vec3(0.36, 0.3, 0.24), vec3(0.55, 0.5, 0.44), stones);
		col = mix(col, vec3(0.3, 0.22, 0.15), noise2(p * 0.25) * 0.5);
		ALBEDO = col;
		ROUGHNESS = 0.98;
	} else if (style == 8) {
		// Castle stone: big worn flagstones.
		vec2 p = vec2(x, d) / vec2(1.6, 1.1);
		vec2 cell = floor(p + vec2(0.5 * mod(floor(p.y), 2.0), 0.0));
		vec2 f = fract(p + vec2(0.5 * mod(floor(p.y), 2.0), 0.0));
		float joint = 1.0 - smoothstep(0.0, 0.06, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
		vec3 col = vec3(0.47, 0.45, 0.42) * (0.85 + 0.3 * hash(cell));
		ALBEDO = mix(col, vec3(0.2, 0.19, 0.18), joint);
		ROUGHNESS = 0.9;
	} else if (style == 9) {
		// Island trail: worn dirt in the middle, grass creeping in at the edges.
		vec2 p = vec2(x, d);
		float n = noise2(p * 0.4) * 0.6 + hash(floor(p * 5.0)) * 0.4;
		vec3 dirt_col = mix(vec3(0.3, 0.22, 0.13), vec3(0.42, 0.32, 0.2), n);
		float edge = smoothstep(2.2, 0.3, min(x, w - x)) + (noise2(p * 0.7) - 0.5) * 0.6;
		vec3 grass = mix(vec3(0.2, 0.38, 0.12), vec3(0.32, 0.5, 0.18), n);
		ALBEDO = mix(dirt_col, grass, clamp(edge, 0.0, 1.0));
		ROUGHNESS = 0.95;
	} else if (style == 4 || style == 5) {
		// Dirt: dark churned middle, lighter packed edges, tyre ruts along it.
		vec2 p = vec2(x, d);
		float n = noise2(p * 0.35) * 0.6 + noise2(p * 1.7) * 0.3 + hash(floor(p * 6.0)) * 0.1;
		vec3 col = mix(dirt * 0.8, dirt * 1.25, n);
		if (style == 4) {
			float edge = smoothstep(2.5, 0.6, min(x, w - x));
			col = mix(col, dirt_light * (0.9 + 0.2 * n), edge * 0.8);
			float ruts = 0.0;
			float lanes = max(1.0, floor(w / 6.0));
			for (float k = 0.0; k < 8.0; k += 1.0) {
				if (k >= lanes) break;
				float c = (k + 0.5) * w / lanes;
				ruts += band(x, c - 0.9, 0.25) + band(x, c + 0.9, 0.25);
			}
			col *= 1.0 - 0.18 * clamp(ruts, 0.0, 1.0) * (0.6 + 0.4 * noise2(vec2(d * 0.2, x)));
		} else {
			col = mix(col, dirt_light * 0.8, 0.35);
		}
		ALBEDO = col;
		ROUGHNESS = 0.97;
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
