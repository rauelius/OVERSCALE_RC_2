shader_type spatial;
// The Soc-Car ball: pale grey-white panels with dark seams and a warm
// glowing band, so it reads from any angle and against any arena.
uniform vec3 panel_a : source_color = vec3(0.92, 0.92, 0.9);
uniform vec3 panel_b : source_color = vec3(0.7, 0.72, 0.76);
uniform vec3 seam : source_color = vec3(0.12, 0.12, 0.14);
uniform vec3 band : source_color = vec3(1.0, 0.62, 0.18);
varying vec3 lp;

void vertex() {
	lp = normalize(VERTEX);
}

void fragment() {
	// Hex-ish panels from the cube-face split, seams where they meet.
	vec3 a = abs(lp);
	float m = max(a.x, max(a.y, a.z));
	vec3 f = a / m;
	float edge = 1.0 - smoothstep(0.0, 0.035, min(min(abs(f.x - f.y), abs(f.y - f.z)), abs(f.z - f.x)));
	float face = (a.x >= a.y && a.x >= a.z) ? 0.0 : ((a.y >= a.z) ? 1.0 : 2.0);
	float sgn = (face == 0.0 ? sign(lp.x) : (face == 1.0 ? sign(lp.y) : sign(lp.z)));
	vec3 col = mix(panel_a, panel_b, step(0.0, sgn) * 0.5 + (face == 1.0 ? 0.25 : 0.0));
	col = mix(col, seam, edge);
	float b = 1.0 - smoothstep(0.03, 0.06, abs(lp.y));
	col = mix(col, band, b);
	ALBEDO = col;
	ROUGHNESS = 0.45;
	EMISSION = band * b * 1.4;
}
