shader_type spatial;
// (Dec 8, Rauel Q30/Q31 and the rain-fixes Q20-Q28) Muddy cars: a brown,
// blotchy layer painted over the car (an overlay pass) that rises from the
// bottom of the wheels up the body as `mud` goes 0..1, and fully cakes it at
// 1. `dust`: a lighter, paler tan film from dry dirt. Lit by the scene.
render_mode blend_mix, depth_draw_never, cull_back;

uniform mat4 car_inv;          // world -> the car's own space (set each frame)
uniform float base = 0.0;      // the bottom of the wheels, car space
uniform float height = 1.0;    // wheels to roof
uniform float mud : hint_range(0.0, 1.0) = 0.0;
uniform float dust : hint_range(0.0, 1.0) = 0.0;
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform vec3 mud_color : source_color = vec3(0.23, 0.15, 0.08);
uniform vec3 dust_color : source_color = vec3(0.66, 0.56, 0.41);

varying vec3 car_pos;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	car_pos = (car_inv * (MODEL_MATRIX * vec4(VERTEX, 1.0))).xyz;
}

void fragment() {
	float h = (car_pos.y - base) / max(height, 0.01);
	vec3 q = car_pos / max(height, 0.01);
	float n = noise(q * 6.0) * 0.6 + noise(q * 17.0) * 0.4;
	// The mud line: wavy, blotchy, with splashes flung above it.
	// (Rises slowly at first: wheels and sills, then up the doors, then the roof.)
	float line = pow(mud, 1.4) * 1.2 - 0.05;
	float body = 1.0 - smoothstep(line - 0.06, line + 0.06, h + (n - 0.5) * 0.35);
	float flecks = step(0.78 - mud * 0.25, noise(q * 26.0 + 3.1)) * (1.0 - smoothstep(line, line + 0.35, h)) * step(0.02, mud);
	float m = clamp(max(body * (0.82 + 0.18 * n), flecks * 0.85), 0.0, 1.0) * step(0.001, mud);
	float dline = dust * 1.1;
	float d = (1.0 - smoothstep(dline - 0.15, dline + 0.1, h + (n - 0.5) * 0.25)) * dust * 0.55;
	vec3 mc = mud_color * (0.75 + 0.5 * noise(q * 11.0));
	vec3 dc = dust_color * (0.85 + 0.3 * n);
	ALBEDO = mix(dc, mc, m);
	ROUGHNESS = mix(0.95, mix(0.9, 0.45, wet), m);
	SPECULAR = mix(0.2, mix(0.25, 0.5, wet), m);
	ALPHA = clamp(m * 0.95 + d * (1.0 - m), 0.0, 1.0);
}
