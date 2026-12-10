// (Dec 8, Rauel's quick-job answers Q5-Q13, Q33-Q38) Swamp mud on the
// ground beside the roads (terrain.gdshader's mud strip, mud_banks.gdshader):
// Poly Haven's Aerial Mud 1 turned two ways (churned, no tyre lines), in
// the ground's own colour made darker; damp when dry, wetter in the rain;
// a few puddles in the dips (fewer when dry) that mirror the sky on PC;
// the grooves catch light on PC, flat on phones (g_ground_depth). Needs
// noise2(vec2) defined before it is included.
global uniform float g_wet;
global uniform sampler2D g_ground_mud_mat : filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_ground_mud_nrm : filter_linear_mipmap, repeat_enable;
global uniform float g_ground_depth;

vec2 gm_turn(vec2 p, float a) {
	return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}

// p: world xz. base: the ground's colour here. amount: 0..1 how much mud.
// Bends the view-space normal itself (works without mesh tangents).
void ground_mud(vec2 p, vec3 base, float amount, mat4 view, inout vec3 albedo, inout float rough, inout float spec, inout vec3 normal_v) {
	if (amount <= 0.001) {
		return;
	}
	vec2 u1 = gm_turn(p, 0.6) / 5.0;
	vec2 u2 = gm_turn(p, -1.1) / 4.3 + vec2(0.21, 0.53);
	vec4 m1 = texture(g_ground_mud_mat, u1);
	vec4 m2 = texture(g_ground_mud_mat, u2);
	float mr = mix(m1.r, m2.r, 0.5);
	float h = mix(m1.g, m2.g, 0.5);
	vec3 mud = base * mix(vec3(0.9, 0.84, 0.76), vec3(0.72, 0.64, 0.56), g_wet) * mix(1.0, mr * 2.0, 0.9);
	float spots = smoothstep(0.5, 0.68, noise2(p * 0.11 + vec2(3.0, 9.0)));
	float level = mix(0.15, 0.25, g_wet);
	float pud = (1.0 - smoothstep(level - 0.05, level + 0.02, h)) * spots * step(0.5, amount);
	albedo = mix(albedo, mix(mud, mud * 0.4, pud), amount);
	rough = mix(rough, mix(mix(0.9, 0.86, g_wet), mix(0.3, 0.03, g_ground_depth), pud), amount);
	spec = mix(spec, mix(0.28, 0.6, pud), amount);
	vec3 n1 = texture(g_ground_mud_nrm, u1).rgb * 2.0 - 1.0;
	vec3 n2 = texture(g_ground_mud_nrm, u2).rgb * 2.0 - 1.0;
	vec2 t = (n1.xy + n2.xy) * 0.5 * (1.0 - pud) * amount * 1.2 * g_ground_depth;
	normal_v = normalize(normal_v + (view * vec4(t.x, 0.0, t.y, 0.0)).xyz);
}
