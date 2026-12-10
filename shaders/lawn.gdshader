shader_type spatial;
// A mown lawn: soft light and dark patches and faint mowing stripes, with
// a little clover-coloured variation. World-space.

uniform vec3 grass_a : source_color = vec3(0.36, 0.6, 0.2);
uniform vec3 grass_b : source_color = vec3(0.24, 0.46, 0.13);
uniform float stripe = 22.0;

varying vec3 wpos;

global uniform float g_ground_depth;
#include "res://shaders/ground_grass.gdshaderinc"

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float big = vnoise(p * 0.012) * 0.6 + vnoise(p * 0.05) * 0.4;
	float fine = vnoise(p * 0.9) * 0.5 + vnoise(p * 3.7) * 0.5;
	float s = step(0.5, fract(p.x / stripe)) * 0.08;
	vec3 col = mix(grass_b, grass_a, clamp(big + s, 0.0, 1.0));
	col *= 0.9 + 0.18 * fine;
	// (Dec 9, job 2) Blades, in the lawn's own colours.
	col = grass_grain(p, col);
	vec3 gn = NORMAL;
	grass_bump(p, 1.0, VIEW_MATRIX, gn);
	NORMAL = gn;
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
