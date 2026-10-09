shader_type spatial;
// A tall arched factory window on a quad (Intl Silver): a stone-trimmed
// arch, a grid of small panes in dark iron, warm light glowing inside
// (some panes brighter, a few dark). `aspect` = height / width of the quad.
render_mode cull_back;
uniform float aspect = 2.0;
uniform vec3 trim : source_color = vec3(0.78, 0.7, 0.58);
uniform vec3 iron : source_color = vec3(0.1, 0.09, 0.08);
uniform vec3 warm : source_color = vec3(1.0, 0.72, 0.38);
uniform float glow = 1.6;
uniform float lit = 1.0;     // 0 = daylight glass (dark), 1 = lit inside
varying flat vec3 origin;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

void fragment() {
	float A = aspect * 2.0;
	vec2 p = vec2(UV.x * 2.0 - 1.0, (1.0 - UV.y) * A);
	float cy = A - 1.0;
	float d;   // distance inside the outline (positive inside)
	if (p.y <= cy) {
		d = min(1.0 - abs(p.x), p.y);
	} else {
		d = min(1.0 - length(vec2(p.x, p.y - cy)), p.y);
	}
	if (d < 0.0) {
		discard;
	}
	float fw = 0.14;
	vec3 col;
	vec3 emit = vec3(0.0);
	if (d < fw) {
		// the stone trim; a keystone at the top
		col = trim * (0.85 + 0.15 * hash(floor(p * 6.0)));
		if (p.y > cy + 0.75 && abs(p.x) < 0.12) {
			col = trim * 1.08;
		}
	} else {
		// panes: a grid below the springing line, spokes in the arch
		vec2 q = p;
		float bar;
		vec2 cell;
		if (p.y <= cy) {
			vec2 g = vec2((q.x + 1.0) * 3.0, q.y * 3.0);
			vec2 f = abs(fract(g) - 0.5);
			bar = 1.0 - smoothstep(0.38, 0.44, max(f.x, f.y));
			cell = floor(g);
		} else {
			vec2 r = vec2(q.x, q.y - cy);
			float ang = atan(r.y, r.x) / 3.14159 * 6.0;
			float rad = length(r) * 3.0;
			float fa = abs(fract(ang) - 0.5);
			float fr = abs(fract(rad) - 0.5);
			bar = 1.0 - smoothstep(0.38, 0.46, max(fa, fr));
			cell = vec2(floor(ang), floor(rad)) + 50.0;
		}
		float h = hash(cell + floor(origin.xz * 0.37) + floor(origin.y));
		vec3 pane = warm * mix(0.55, 1.15, h) * mix(0.8, 1.0, smoothstep(0.0, A, p.y));
		if (h < 0.08) {
			pane *= 0.25;
		}
		vec3 glass = vec3(0.16, 0.2, 0.24) + vec3(0.25, 0.3, 0.35) * smoothstep(cy * 0.5, A, p.y);
		vec3 inside = mix(glass, pane, lit);
		col = mix(inside, iron, bar);
		emit = inside * glow * lit * (1.0 - bar);
	}
	ALBEDO = col;
	EMISSION = emit;
	ROUGHNESS = 0.5;
}
