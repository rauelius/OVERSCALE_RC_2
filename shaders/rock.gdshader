shader_type spatial;
render_mode cull_disabled;
// Sandstone: colored layers by world height (like canyon strata) with a
// little noise so it isn't too clean. Works on any shape, no UVs needed.

uniform vec3 deep : source_color = vec3(0.42, 0.17, 0.09);
uniform vec3 burnt : source_color = vec3(0.72, 0.33, 0.15);
uniform vec3 bright : source_color = vec3(0.92, 0.52, 0.22);
uniform vec3 gold : source_color = vec3(0.98, 0.74, 0.42);
uniform float layer_size = 2.2;
// (Dec 9, Rauel's textures job 2, Q39) 1 on Gillette Castle's walls: the
// grey castle stone (with its own stones and joints) on top, keeping the
// wall's shape and colour.
uniform float castle_grain = 0.0;

varying vec3 world_pos;
varying vec3 world_n;

global uniform float g_ground_depth;
#include "res://shaders/wall_grain.gdshaderinc"

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float n = noise(world_pos * 0.35) * 0.6 + noise(world_pos * 1.3) * 0.25;
	float layer = fract(world_pos.y / layer_size + n * 0.6);
	vec3 col = mix(burnt, bright, smoothstep(0.2, 0.6, layer));
	col = mix(col, gold, smoothstep(0.85, 0.95, layer) * 0.7);
	col = mix(col, deep, smoothstep(0.55, 0.0, n) * 0.5);
	float rough = 0.95;
	if (castle_grain > 0.5) {
		vec3 an = abs(world_n);
		vec2 p = an.y > 0.7 ? world_pos.xz : (an.x > an.z ? world_pos.zy : world_pos.xy);
		vec3 t1 = an.y > 0.7 ? vec3(1.0, 0.0, 0.0) : (an.x > an.z ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0));
		vec3 t2 = an.y > 0.7 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
		vec3 nv = NORMAL;
		wall_grain(p, t1, t2, 3.2, 1.0, VIEW_MATRIX, col, rough, nv);
		NORMAL = nv;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
}
