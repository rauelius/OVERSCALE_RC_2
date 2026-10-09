shader_type spatial;
// Open water (Long Island Sound): long soft swells from noise, not a
// repeating grid, lighter green-blue in the shallows near the shore and a
// deeper blue farther out, with glints of sun.

uniform vec3 shallow : source_color = vec3(0.24, 0.55, 0.56);
uniform vec3 deep : source_color = vec3(0.06, 0.26, 0.42);
uniform vec2 shore_point = vec2(150.0, 25.0);   // roughly where the beach is
uniform float rough = 0.12;   // (Dudleytown's marsh: duller, less sky in it)
uniform float spec = 0.6;

varying vec3 world_pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += noise2(p) * a;
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 drift = vec2(TIME * 0.6, TIME * 1.1);
	float h0 = fbm((p + drift) * 0.035);
	float hx = fbm((p + drift + vec2(1.5, 0.0)) * 0.035);
	float hz = fbm((p + drift + vec2(0.0, 1.5)) * 0.035);
	float fine = noise2((p - drift * 2.0) * 0.4) * 0.5 + noise2((p + drift * 1.3) * 0.9) * 0.5;
	float far = smoothstep(20.0, 260.0, distance(p, shore_point));
	vec3 col = mix(shallow, deep, clamp(far * 0.85 + (h0 - 0.5) * 0.4, 0.0, 1.0));
	col *= 0.92 + fine * 0.14;
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = spec;
	NORMAL_MAP = normalize(vec3(0.5 + (h0 - hx) * 3.0 + (fine - 0.5) * 0.08, 0.5 + (h0 - hz) * 3.0 + (fine - 0.5) * 0.08, 1.0));
}
