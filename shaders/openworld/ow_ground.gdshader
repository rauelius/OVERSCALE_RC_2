shader_type spatial;
// The open-world test map's ground (Oct 14): the chunk's vertex colours
// (grass, rock on steep slopes, sand at the shore, sea floor) broken up by
// two layers of world-space noise. The noise repeats every 2048 units, a
// whole number of world shifts (OWWorld.SHIFT_STEP), so it doesn't jump when
// the world moves back under the car.
render_mode cull_disabled;

varying vec3 wpos;

float hash(vec2 p) {
	p = mod(p, 256.0);
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = noise(wpos.xz * 0.125) * 0.6 + noise(wpos.xz * 1.0) * 0.4;
	// (The vertex colours are written as sRGB: to linear.)
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * (0.78 + 0.36 * n);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
