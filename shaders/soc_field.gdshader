shader_type spatial;
render_mode cull_disabled;
// The Soc-Car mat (world space, metres; field 100 x 84): Trinity's blue
// synthetic with mown-style bands, pale lines (centre line and circle, the
// boxes in front of each goal, a perimeter line), a plain centre emblem,
// a faint team tint on each half and a little wear.
uniform vec3 mat_a : source_color = vec3(0.15, 0.38, 0.74);
uniform vec3 mat_b : source_color = vec3(0.17, 0.42, 0.8);
uniform vec3 line : source_color = vec3(0.86, 0.9, 0.95);
uniform vec3 blue_tint : source_color = vec3(0.3, 0.55, 1.0);
uniform vec3 orange_tint : source_color = vec3(1.0, 0.55, 0.2);
uniform float half_l = 50.0;
uniform float half_w = 42.0;
varying vec3 wp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float stroke(float d, float w) { return 1.0 - smoothstep(w * 0.5 - 0.04, w * 0.5 + 0.04, abs(d)); }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	float band = step(0.5, fract(p.x / 10.0));
	vec3 col = mix(mat_a, mat_b, band);
	col *= 0.94 + 0.08 * noise(p * 0.7) + 0.04 * noise(p * 6.0);
	// A whisper of each team's colour on its half.
	col = mix(col, p.x < 0.0 ? blue_tint * 0.5 : orange_tint * 0.45, 0.08 * smoothstep(0.0, 20.0, abs(p.x)));
	float l = 0.0;
	l = max(l, stroke(p.x, 0.5));
	l = max(l, stroke(length(p) - 12.0, 0.5));
	l = max(l, 1.0 - smoothstep(1.4, 1.5, length(p)));
	// The boxes in front of each goal.
	float ax = abs(p.x);
	float bx = half_l - 14.0;
	l = max(l, stroke(ax - bx, 0.5) * step(abs(p.y), 20.0));
	l = max(l, stroke(abs(p.y) - 20.0, 0.5) * step(bx, ax) * step(ax, half_l));
	// A perimeter line, set in from the walls.
	l = max(l, stroke(abs(p.y) - (half_w - 7.0), 0.4) * step(ax, half_l - 12.0));
	col = mix(col, line, l * 0.85);
	// Tyre wear: soft darker smudges, never sharp.
	col *= 1.0 - 0.06 * smoothstep(0.6, 0.9, noise(p * 0.18 + 3.0));
	ALBEDO = col;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
}
