// (Dec 9, Rauel's textures job 2, Q1-Q3, Q12, Q31-Q33) Grass grain from
// Rauel's ChatGPT grass (tools/make_grass_textures.py) on the code-drawn
// grass: lawns, the grassy ground, trail edges. The tracks keep their own
// greens; the photo adds the blades (x2 of a 50%-centred picture), about
// every 2 m, mixed with a second, turned copy so it doesn't look tiled.
// scripts/ground_grain.gd picks green, dry or dark per scene and turns it
// off where it doesn't belong (menus, the open world, Entry Phone).
// Blades catch the light on PC only (g_ground_depth). Needs g_ground_depth
// declared before it is included.
global uniform sampler2D g_grass_mat : source_color, filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_grass_nrm : filter_linear_mipmap, repeat_enable;
global uniform float g_grass_on;

vec2 gg_turn(vec2 p, float a) {
	return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}

// p: world xz (metres). c: the grass colour here. Returns it with blades.
vec3 grass_grain(vec2 p, vec3 c) {
	if (g_grass_on < 0.5) {
		return c;
	}
	vec3 a = texture(g_grass_mat, p / 2.0).rgb;
	vec3 b = texture(g_grass_mat, gg_turn(p, 0.9) / 2.7 + vec2(0.37, 0.61)).rgb;
	vec3 r = mix(a, b, 0.4) * 2.0;
	return c * mix(vec3(1.0), r, 0.85);
}

// Bends the view-space normal by the blades (works without mesh tangents).
// amount: 0..1 how much of this spot is grass.
void grass_bump(vec2 p, float amount, mat4 view, inout vec3 normal_v) {
	if (g_grass_on < 0.5 || g_ground_depth <= 0.0 || amount <= 0.001) {
		return;
	}
	vec3 n1 = texture(g_grass_nrm, p / 2.0).rgb * 2.0 - 1.0;
	vec3 n2 = texture(g_grass_nrm, gg_turn(p, 0.9) / 2.7 + vec2(0.37, 0.61)).rgb * 2.0 - 1.0;
	vec2 t = mix(n1.xy, n2.xy, 0.4) * amount * 0.9 * g_ground_depth;
	normal_v = normalize(normal_v + (view * vec4(t.x, 0.0, t.y, 0.0)).xyz);
}
