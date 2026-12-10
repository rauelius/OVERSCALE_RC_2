shader_type spatial;
// (Dec 8, Rauel's quick-job answers Q5-Q12, Q33-Q38) The mud banks lying
// beside the roads on Dudleytown and Captain Kidd's (track_kit's
// _mud_banks; they were a flat glossy brown): real churned swamp mud in the
// banks' own colour, puddles, depth on PC (ground_mud.gdshaderinc).
render_mode cull_disabled;

uniform vec3 base_color : source_color = vec3(0.17, 0.105, 0.05);

varying vec3 world_pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

#include "res://shaders/ground_mud.gdshaderinc"

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	// (The banks' own darker and lighter stripes, a little brighter so the
	// mud's grain shows.)
	vec3 base = base_color * COLOR.rgb * 1.6;
	vec3 col = base;
	float rough = 0.9;
	float spec = 0.25;
	vec3 nv = NORMAL;
	ground_mud(p, base, 1.0, VIEW_MATRIX, col, rough, spec, nv);
	NORMAL = nv;
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
