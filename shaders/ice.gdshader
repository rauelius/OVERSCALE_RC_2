shader_type spatial;
render_mode cull_disabled;
// Glacier ice (Powder Ridge's tunnel): deep blue, lighter and glowing at
// grazing angles, cloudy streaks and cracks, a cold glow from inside.
// World-space: any shape, no UVs.

uniform vec3 deep : source_color = vec3(0.12, 0.42, 0.75);
uniform vec3 light : source_color = vec3(0.62, 0.88, 1.0);
uniform float glow = 0.55;

varying vec3 wpos;
varying vec3 wnrm;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float n = noise(wpos * vec3(0.25, 0.08, 0.25)) * 0.6 + noise(wpos * 0.9) * 0.4;
	float streak = noise(vec3(wpos.x * 0.6, wpos.y * 3.5, wpos.z * 0.6));
	float crack = 1.0 - smoothstep(0.0, 0.02, abs(noise(wpos * 0.45) - 0.5));
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	vec3 col = mix(deep, light, clamp(n * 0.7 + streak * 0.3 + fres * 0.6, 0.0, 1.0));
	col = mix(col, vec3(0.92, 0.97, 1.0), crack * 0.6);
	ALBEDO = col;
	ROUGHNESS = 0.18;
	SPECULAR = 0.7;
	EMISSION = mix(deep, light, n) * glow * (0.6 + 0.4 * streak);
}
