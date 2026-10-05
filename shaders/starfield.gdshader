shader_type spatial;
render_mode unshaded, cull_front, fog_disabled;
// The inside of a huge sphere round the Wadsworth's void: stars, a band
// of galaxy, drifting nebula colour. Purely by direction.

float hash3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n = mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
	return n;
}

varying vec3 dir;
void vertex() {
	dir = normalize(VERTEX);
}

void fragment() {
	vec3 d = normalize(dir);
	float s = step(0.9965, hash3(floor(d * 380.0)));
	float s2 = step(0.999, hash3(floor(d * 120.0)));
	float band = exp(-pow(d.y * 3.5 + 0.4 * sin(d.x * 3.0), 2.0));
	float neb = noise3(d * 3.0 + vec3(TIME * 0.01)) * noise3(d * 7.0);
	vec3 col = vec3(0.01, 0.0, 0.03);
	col += mix(vec3(0.25, 0.05, 0.4), vec3(0.05, 0.25, 0.45), noise3(d * 2.0)) * neb * 1.4;
	col += vec3(0.5, 0.45, 0.6) * band * 0.15 * (0.5 + noise3(d * 20.0));
	col += vec3(1.0) * s * (0.6 + 0.4 * sin(TIME * 3.0 + hash3(floor(d * 380.0)) * 40.0)) + vec3(0.9, 0.95, 1.0) * s2 * 1.5;
	ALBEDO = col;
}
