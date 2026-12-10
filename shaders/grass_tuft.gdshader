shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// (Dec 9, Rauel's textures job 2, Q4/Q13-Q19) Grass tufts along road
// edges: crossed cards with one of four clumps baked from Poly Haven's
// Grass Bermuda 01 (tools/bake_tuft_card.gd), tinted to the ground's grass,
// swaying gently. INSTANCE_CUSTOM.x picks the clump (0-3), .y a phase.

uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(0.3, 0.5, 0.18);
// (Dec 9, T1/T2/T14/T34) Rauel's cartoon tufts: the picture's light and
// dark blades in the ground's grass colour; darker in the rain; fade out
// past about 80 m.
uniform bool toy = true;
global uniform float g_wet;
varying float dist;

void vertex() {
	float cell = floor(INSTANCE_CUSTOM.x * 4.0 + 0.5);
	vec2 off = vec2(mod(cell, 2.0), floor(cell / 2.0)) * 0.5;
	float up = 1.0 - UV.y;   // (0 at the root, 1 at the tips)
	UV = UV * 0.5 + off;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 1.6 + w.x * 0.35 + w.z * 0.27 + INSTANCE_CUSTOM.y * 6.28) * 0.05 * up * up;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.6;
	// Lit like the ground under it (cards facing up), so they don't flicker.
	NORMAL = (inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	vec4 t = texture(sheet, UV);
	// (Past ~80 m: thinned out with a dither, then gone.)
	float fade = 1.0 - smoothstep(65.0, 80.0, dist);
	float dither = fract(dot(FRAGCOORD.xy, vec2(0.5, 0.25)) + 0.125 * mod(FRAGCOORD.y, 2.0));
	if (t.a < 0.5 || dither > fade) {
		discard;
	}
	float lum = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	vec3 col = toy ? tint * clamp(lum / 0.55, 0.6, 1.45) : tint * clamp(lum * 1.7, 0.45, 1.15);
	ALBEDO = mix(col, col * 0.72, g_wet);
	ROUGHNESS = 0.9;
}
