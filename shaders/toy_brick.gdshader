shader_type spatial;
// (Dec 9, Rauel's textures job 2, Q7-Q9, Q23, Q34, Q37) Brick on plain
// painted building and town walls: Poly Haven's Medieval Red Brick or
// Yellow Bricks, tinted to the wall's own paint colour (the town keeps its
// colours; you see bricks and mortar). Toy-chunky: a brick about a car
// wheel long. Projected from the wall's sides in world space, so any box
// works. Chunky bump on PC; colour only on phones; today's flat paint on
// Entry Phone and outside the gameplay scenes (g_wall_on).
// scripts/surface_dress.gd puts it on.

uniform sampler2D mat_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D nrm_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.7, 0.4, 0.3);
uniform float tile = 6.0;     // metres per repeat of the picture
global uniform float g_ground_depth;
global uniform float g_wall_on;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (g_wall_on < 0.5) {
		ALBEDO = tint;
		ROUGHNESS = 0.9;
	} else {
		vec3 an = abs(wnrm);
		vec2 p;
		vec3 t1;
		vec3 t2;
		if (an.y > 0.7) {
			p = wpos.xz;
			t1 = vec3(1.0, 0.0, 0.0);
			t2 = vec3(0.0, 0.0, 1.0);
		} else if (an.x > an.z) {
			p = vec2(wpos.z, -wpos.y);
			t1 = vec3(0.0, 0.0, 1.0);
			t2 = vec3(0.0, -1.0, 0.0);
		} else {
			p = vec2(wpos.x, -wpos.y);
			t1 = vec3(1.0, 0.0, 0.0);
			t2 = vec3(0.0, -1.0, 0.0);
		}
		vec4 m = texture(mat_tex, p / tile);
		ALBEDO = tint * mix(1.0, m.r * 2.0, 0.85);
		ROUGHNESS = mix(0.9, m.b, 0.6);
		if (g_ground_depth > 0.0) {
			vec3 n = texture(nrm_tex, p / tile).rgb * 2.0 - 1.0;
			vec3 off = (t1 * n.x - t2 * n.y) * 1.2 * g_ground_depth;
			NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(off, 0.0)).xyz);
		}
	}
}
