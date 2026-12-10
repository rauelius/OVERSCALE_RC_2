// (Dec 9, Rauel's textures job 2, Q5/Q6/Q23/Q39) Real stone in the
// code-drawn walls: Poly Haven's Medieval Blocks 03 (or Stone Brick Wall
// 001 on castles; scripts/ground_grain.gd picks per scene) as grain and
// bump on top of the wall's own blocks and colours. The photo's own joints
// are mostly evened out (the wall shader draws its own). Chunky bump on PC
// (g_ground_depth), colour only on phones, nothing on Entry Phone or
// outside the gameplay scenes (g_wall_on). Needs g_ground_depth declared
// before it is included.
global uniform sampler2D g_wall_mat : filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_wall_nrm : filter_linear_mipmap, repeat_enable;
global uniform float g_wall_on;

// p: the wall's own 2D position (metres) on the face; t1/t2: the world
// directions p.x and p.y run along. Changes col and the view normal.
void wall_grain(vec2 p, vec3 t1, vec3 t2, float tile, float joints, mat4 view, inout vec3 col, inout float rough, inout vec3 normal_v) {
	if (g_wall_on < 0.5) {
		return;
	}
	vec2 u = p / tile;
	vec4 m = texture(g_wall_mat, u);
	// (joints 0..1: how much of the photo's own joint lines to keep)
	float g = mix(clamp(m.r, 0.47, 0.6), m.r, joints);
	col *= mix(1.0, g * 2.0, 0.75);
	rough = mix(rough, m.b, 0.5);
	if (g_ground_depth > 0.0) {
		vec3 n = texture(g_wall_nrm, u).rgb * 2.0 - 1.0;
		float keep = mix(smoothstep(0.42, 0.6, m.g) * smoothstep(0.4, 0.5, m.r), 1.0, joints);
		// (Blurred a little: its sharp joint edges otherwise read as small blocks.)
		vec3 nb = textureLod(g_wall_nrm, u, 3.0).rgb * 2.0 - 1.0;
		n = mix(nb, n, keep);
		vec3 off = (t1 * n.x - t2 * n.y) * 1.1 * mix(0.35, 1.0, joints) * g_ground_depth;
		normal_v = normalize(normal_v + (view * vec4(off, 0.0)).xyz);
	}
}
