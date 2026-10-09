shader_type spatial;
// The giant pinball playfield's printed art (Jester's Courtyard): a deep
// blue-violet field, sunburst rays fanning up from the flippers, rings of
// colour round the bumper nests, scattered stars, glossy under the lights.
// From world x/z, so it lines up across the tilted deck.
uniform vec2 burst = vec2(-90.0, -232.0);      // where the rays come from
uniform vec4 ring_a = vec4(-150.0, -262.0, 26.0, 0.0);   // x, z, radius
uniform vec4 ring_b = vec4(-205.0, -200.0, 20.0, 0.0);
uniform vec4 ring_c = vec4(-120.0, -190.0, 16.0, 0.0);
varying vec3 wp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float star5(vec2 p, float r, float rf) {
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-0.809016994375, -0.587785252292);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

float ring(vec2 p, vec4 r, float w) {
	float d = abs(length(p - r.xy) - r.z);
	return 1.0 - smoothstep(w * 0.8, w, d);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	vec3 col = mix(vec3(0.05, 0.06, 0.26), vec3(0.22, 0.05, 0.3), smoothstep(-260.0, -80.0, p.x));
	// Rays.
	vec2 v = p - burst;
	float a = atan(v.y, v.x);
	float rays = step(0.5, fract(a * 18.0 / 6.2832)) * smoothstep(8.0, 30.0, length(v)) * (1.0 - smoothstep(90.0, 160.0, length(v)));
	col = mix(col, vec3(0.32, 0.1, 0.45), rays * 0.6);
	// Rings round the bumper nests: red, yellow, cyan.
	float r1 = ring(p, ring_a, 1.4);
	float r1b = ring(p, ring_a + vec4(0.0, 0.0, -4.0, 0.0), 0.7);
	float r2 = ring(p, ring_b, 1.2);
	float r3 = ring(p, ring_c, 1.0);
	col = mix(col, vec3(0.9, 0.15, 0.12), r1);
	col = mix(col, vec3(1.0, 0.8, 0.15), r1b + r2);
	col = mix(col, vec3(0.15, 0.75, 0.95), r3);
	// Stars, a few to a 12 m cell.
	vec2 c = floor(p / 12.0);
	vec2 o = vec2(hash(c), hash(c + 7.1)) * 8.0 + 2.0;
	float s = hash(c + 3.3);
	float st = step(star5((p - c * 12.0 - o) * vec2(1.0, -1.0), 1.0 + s * 1.6, 0.45), 0.0) * step(0.35, s);
	vec3 sc = s > 0.7 ? vec3(1.0, 0.85, 0.2) : vec3(0.95, 0.35, 0.75);
	col = mix(col, sc, st);
	ALBEDO = col;
	EMISSION = (vec3(0.9, 0.15, 0.12) * r1 + vec3(1.0, 0.8, 0.15) * (r1b + r2) + vec3(0.15, 0.75, 0.95) * r3 + sc * st) * 0.35;
	ROUGHNESS = 0.14;
	SPECULAR = 0.8;
}
