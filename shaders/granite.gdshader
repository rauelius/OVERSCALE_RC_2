shader_type spatial;
// Granite boulders and cliffs (Captain Kidd's concept): warm light grey
// with speckles and a little colour drift, moss and grass on the tops,
// darker and wet just above the water. World-space: any shape, no UVs.

uniform vec3 light_col : source_color = vec3(0.66, 0.64, 0.6);
uniform vec3 dark_col : source_color = vec3(0.42, 0.41, 0.4);
uniform vec3 moss : source_color = vec3(0.34, 0.45, 0.2);
uniform float moss_amount = 0.6;
uniform float moss_lo = 0.62;      // (snow on the tops: lower these, moss = white)
uniform float moss_hi = 0.86;
uniform float wet_y = -0.3;        // the sea level (wet band just above it)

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
	float big = noise(wpos * 0.12);
	float mid = noise(wpos * 0.6);
	float fine = noise(wpos * 3.1) * 0.6 + noise(wpos * 7.3) * 0.4;
	vec3 col = mix(dark_col, light_col, clamp(big * 0.6 + mid * 0.35 + 0.1, 0.0, 1.0));
	col *= 0.9 + 0.18 * fine;
	// the odd crack: a thin dark line
	float vein = abs(noise(wpos * vec3(0.18, 0.5, 0.18)) - 0.5);
	col *= mix(0.72, 1.0, smoothstep(0.0, 0.012, vein));
	// moss on the tops
	float up = wnrm.y + (mid - 0.5) * 0.5;
	col = mix(col, moss * (0.8 + 0.4 * big), smoothstep(moss_lo, moss_hi, up) * moss_amount);
	// wet and dark just above the waterline
	col *= mix(0.55, 1.0, smoothstep(wet_y + 0.2, wet_y + 1.4, wpos.y));
	ALBEDO = col;
	ROUGHNESS = mix(0.5, 0.92, smoothstep(wet_y + 0.2, wet_y + 1.4, wpos.y));
	SPECULAR = 0.3;
}
