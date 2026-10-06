shader_type spatial;
// A running conveyor belt: rubber slats and yellow chevrons moving along
// `dir` at `speed` (world space, so any box works).
uniform vec3 dir = vec3(0.0, 0.0, -1.0);
uniform float speed = 8.0;
// Chevron colour (yellow by default; the silver factory's floor belts are
// green when they run with you, red when they run against you).
uniform vec3 tint : source_color = vec3(0.95, 0.72, 0.08);
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 d = normalize(vec3(dir.x, 0.0, dir.z));
	vec3 side = vec3(-d.z, 0.0, d.x);
	float s = dot(wpos, d) - TIME * speed;
	float u = dot(wpos, side);
	float slat = smoothstep(0.05, 0.0, abs(fract(s / 1.2) - 0.5) - 0.44);
	float chev = smoothstep(0.08, 0.0, abs(fract(s / 5.0 + abs(fract(u / 6.0) - 0.5) * 0.6) - 0.5) - 0.04);
	vec3 col = mix(vec3(0.09, 0.09, 0.1), vec3(0.2, 0.2, 0.21), slat);
	col = mix(col * mix(vec3(1.0), tint * 1.6, 0.25), tint, chev * 0.85);
	ALBEDO = col;
	EMISSION = tint * chev * 0.45;
	ROUGHNESS = 0.75;
}
