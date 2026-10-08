shader_type spatial;
// Landscaping blocks (Backyard Canyon's concept, Oct 8): big sandstone
// blocks in staggered courses with dark joints, each block its own shade,
// a little weathering. World-space, so it works on any shape (road sides,
// pillars, walls) without UVs.

uniform vec3 stone_a : source_color = vec3(0.78, 0.66, 0.5);
uniform vec3 stone_b : source_color = vec3(0.62, 0.53, 0.42);
uniform vec3 joint : source_color = vec3(0.3, 0.26, 0.22);
uniform vec2 block = vec2(7.0, 3.2);     // block length, course height
uniform float joint_w = 0.18;

varying vec3 wpos;
varying vec3 wnrm;

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec4 courses(vec2 p) {
	float row = floor(p.y / block.y);
	float x = p.x / block.x + (mod(row, 2.0) * 0.5);
	float col = floor(x);
	vec2 f = vec2(fract(x) * block.x, fract(p.y / block.y) * block.y);
	float edge = min(min(f.x, block.x - f.x), min(f.y, block.y - f.y));
	return vec4(col, row, edge, 0.0);
}

void fragment() {
	vec3 n = abs(wnrm);
	vec2 p;
	if (n.y > 0.7) {
		p = wpos.xz;                       // tops: a paving grid
	} else if (n.x > n.z) {
		p = vec2(wpos.z, wpos.y);
	} else {
		p = vec2(wpos.x, wpos.y);
	}
	vec4 c = courses(p);
	float shade = hash2(c.xy + 3.7);
	vec3 col = mix(stone_a, stone_b, shade);
	// Weathering and a soft bevel toward each joint.
	float w = vnoise(p * 0.9) * 0.6 + vnoise(p * 3.1) * 0.4;
	col *= 0.86 + 0.22 * w;
	float bevel = smoothstep(0.0, 0.6, c.z);
	col *= mix(0.72, 1.0, bevel);
	float j = 1.0 - smoothstep(joint_w * 0.5, joint_w, c.z);
	ALBEDO = mix(col, joint, j);
	ROUGHNESS = 0.92;
}
