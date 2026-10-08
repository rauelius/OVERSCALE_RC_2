shader_type spatial;
// Clipped topiary: deep green, clumpy (a bumpy normal and colour from 3D
// noise in world space), lighter on top. Instance colour tints it.
uniform vec3 leaf : source_color = vec3(0.2, 0.45, 0.16);
uniform vec3 tip : source_color = vec3(0.45, 0.68, 0.22);
varying vec3 wp;
varying vec3 tint;

float hash3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tint = COLOR.rgb;
}

void fragment() {
	vec3 p = wp * 3.2;
	float n = noise3(p) * 0.6 + noise3(p * 2.3) * 0.4;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float up = clamp(wn.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 col = mix(leaf * 0.7, tip, n * 0.7 + up * 0.35) * tint;
	ALBEDO = col;
	// Leafy bumps: nudge the normal by the noise's slope.
	float e = 0.15;
	vec3 g = vec3(noise3(p + vec3(e, 0, 0)) - n, noise3(p + vec3(0, e, 0)) - n, noise3(p + vec3(0, 0, e)) - n);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(g * 2.5, 0.0)).xyz);
	ROUGHNESS = 0.85;
	AO = mix(0.6, 1.0, n);
}
