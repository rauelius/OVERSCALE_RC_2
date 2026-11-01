shader_type spatial;
// The Music Lounge 3D stage's crowd (Nov 1, 2026): simple people drawn as
// one MultiMesh, bouncing and lifting their arms to the beat.
// The mesh (RhythmShow3D._person_mesh): UV2.x = 1 on the arms, UV2.y = 1
// on the right arm, UV.x = 1 on the head.
// Per person: COLOR = their shirt (the instance colour), INSTANCE_CUSTOM =
// (phase 0-1, skin 0-1, how keen 0-1, arm style 0-1).
render_mode cull_back;

uniform float beat = 0.0;      // 0-1 through the current beat
uniform float energy = 0.3;    // 0 quiet, 1 wild
uniform float hype = 0.0;      // a burst (streaks, boost): everyone's arms up

varying vec3 shirt;
varying float is_head;
varying float skin;

void vertex() {
	shirt = COLOR.rgb;
	vec4 c = INSTANCE_CUSTOM;
	float keen = mix(0.4, 1.0, c.z);
	float ph = fract(beat + c.x * 0.35);
	float bounce = pow(1.0 - abs(sin(ph * PI)), 2.0);
	float lift = clamp(energy * keen * (0.55 + 0.45 * sin(TIME * (1.5 + c.w * 2.0) + c.x * 6.28)) + hype, 0.0, 1.0);
	is_head = UV.x;
	skin = c.y;
	float arm = UV2.x;
	float right = UV2.y;
	if (arm > 0.5) {
		float side = right > 0.5 ? 1.0 : -1.0;
		vec3 shoulder = vec3(0.19 * side, 1.38, 0.0);
		float a = mix(0.15, 2.7, lift) * side * (c.w > 0.5 ? 1.0 : (0.7 + 0.3 * sin(TIME * 6.0 + c.x * 9.0)));
		vec3 p = VERTEX - shoulder;
		float cs = cos(a);
		float sn = sin(a);
		p = vec3(p.x * cs - p.y * sn, p.x * sn + p.y * cs, p.z);
		VERTEX = shoulder + p;
		NORMAL = vec3(NORMAL.x * cs - NORMAL.y * sn, NORMAL.x * sn + NORMAL.y * cs, NORMAL.z);
	}
	VERTEX.y += bounce * 0.11 * (0.3 + energy * keen);
}

void fragment() {
	vec3 skins[4] = vec3[4](vec3(0.93, 0.74, 0.6), vec3(0.78, 0.55, 0.38), vec3(0.55, 0.36, 0.24), vec3(0.36, 0.23, 0.15));
	vec3 sk = skins[int(clamp(skin * 4.0, 0.0, 3.0))];
	ALBEDO = mix(shirt, sk, is_head);
	ROUGHNESS = 0.8;
}
