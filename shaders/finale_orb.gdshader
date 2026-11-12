shader_type spatial;
// The Finale's great orb in heaven (Nov 12, Rauel: "it's grey, instead of a
// blinding golden/white"). Brighter than white (so the glow blooms), white
// hot in the middle and golden round the rim, no fog on it. Seen from
// inside, it's a white-gold light all round the road.
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;

uniform vec3 core : source_color = vec3(1.0, 0.94, 0.78);
uniform vec3 rim : source_color = vec3(1.0, 0.78, 0.3);
uniform float energy = 3.2;
uniform float alpha = 0.96;

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float edge = pow(1.0 - facing, 2.0);
	float shimmer = 0.92 + 0.08 * sin(TIME * 1.7 + UV.y * 40.0);
	ALBEDO = mix(core, rim, edge) * energy * shimmer;
	ALPHA = alpha;
}
