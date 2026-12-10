shader_type spatial;
// Packed dirt for the stadium floor between the roads: lighter, compacted
// earth with faint drag marks. World-space so it tiles seamlessly.
// (Dec 8, Rauel's mud answers Q3/Q25/Q38) With Poly Haven's Dirt Floor grain
// (every level using this floor), and in the rain churned mud from Aerial
// Mud 1 (turned two ways, so no clear tyre lines) with a few puddles that
// mirror the sky on PC. Each level keeps its own colours (Q4).

uniform vec3 base_color : source_color = vec3(0.5, 0.36, 0.23);
uniform vec3 dark_color : source_color = vec3(0.33, 0.22, 0.13);

varying vec3 world_pos;
global uniform float g_wet;
global uniform sampler2D g_ground_mud_mat : filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_ground_mud_nrm : filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_ground_dirt_mat : filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_ground_dirt_nrm : filter_linear_mipmap, repeat_enable;
global uniform float g_ground_depth;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 turn(vec2 p, float a) {
	return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}

void fragment() {
	vec2 p = world_pos.xz;
	float n = noise2(p * 0.05) * 0.55 + noise2(p * 0.4) * 0.3 + noise2(p * 2.0) * 0.15;
	float drag = noise2(vec2(p.x * 0.02, p.y * 0.6)) * 0.15;
	vec3 base = mix(dark_color, base_color, clamp(n + drag, 0.0, 1.0));
	vec2 ud = p / 3.0;
	vec4 dg = texture(g_ground_dirt_mat, ud);
	float dg2 = texture(g_ground_dirt_mat, ud * 0.29 + vec2(0.37, 0.71)).r;
	vec3 dry = base * mix(1.0, mix(dg.r, dg2, 0.3) * 2.0, 0.85);
	ALBEDO = dry;
	ROUGHNESS = 0.97;
	NORMAL_MAP = texture(g_ground_dirt_nrm, ud).rgb;
	NORMAL_MAP_DEPTH = 0.8 * g_ground_depth;
	if (g_wet > 0.0) {
		vec2 u1 = turn(p, 0.6) / 5.0;
		vec2 u2 = turn(p, -1.1) / 4.3 + vec2(0.21, 0.53);
		vec4 m1 = texture(g_ground_mud_mat, u1);
		vec4 m2 = texture(g_ground_mud_mat, u2);
		float mr = mix(m1.r, m2.r, 0.5);
		float h = mix(m1.g, m2.g, 0.5);
		vec3 mud = base * vec3(0.46, 0.37, 0.29) * mix(1.0, mr * 2.0, 0.9);
		mud = mix(mud, vec3(dot(mud, vec3(0.333))), 0.15);
		vec3 col = mix(dry, mud, g_wet);
		float spots = smoothstep(0.5, 0.68, noise2(p * 0.11 + vec2(3.0, 9.0)));
		float pud = (1.0 - smoothstep(0.24, 0.3, h)) * spots * g_wet;
		ALBEDO = mix(col, mud * 0.4, pud);
		ROUGHNESS = mix(mix(0.97, 0.9, g_wet), mix(0.3, 0.03, g_ground_depth), pud);
		SPECULAR = mix(0.28, 0.6, pud);
		vec3 mn = normalize(mix(texture(g_ground_mud_nrm, u1).rgb, texture(g_ground_mud_nrm, u2).rgb, 0.5) * 2.0 - 1.0) * 0.5 + 0.5;
		NORMAL_MAP = mix(mix(NORMAL_MAP, mn, g_wet), vec3(0.5, 0.5, 1.0), pud);
		NORMAL_MAP_DEPTH = mix(0.8, 1.3, g_wet) * g_ground_depth;
	}
}
