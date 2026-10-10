shader_type spatial;
// Gym-class rubber dodgeball, with fine pebbling and a moulded equator seam.
uniform vec3 rubber : source_color = vec3(0.95, 0.24, 0.055);
uniform vec3 seam : source_color = vec3(0.55, 0.09, 0.025);
varying vec3 lp;

void vertex() {
	lp = normalize(VERTEX);
}

void fragment() {
	vec3 p = normalize(lp);
	float grain = sin(p.x * 180.0) * sin(p.y * 180.0) * sin(p.z * 180.0);
	float edge = 1.0 - smoothstep(0.008, 0.016, abs(p.y));
	ALBEDO = mix(rubber * (0.96 + grain * 0.04), seam, edge * 0.65);
	ROUGHNESS = 0.82;
	EMISSION = rubber * 0.035; // slight lift for readability in dark arenas
}
