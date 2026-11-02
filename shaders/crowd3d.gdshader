shader_type spatial;
// The Music Lounge 3D stage's crowd (Nov 1, 2026): a block body and a round
// head each (Rauel), drawn as one MultiMesh; the ones standing hop to the beat.
// UV.x = 1 on the head. Per person: COLOR = their clothes, INSTANCE_CUSTOM =
// (timing 0-1, skin 0-1, how keen 0-1, walking: 1 = no hop).
render_mode cull_back;

uniform float beat = 0.0;      // 0-1 through the current beat
uniform float energy = 0.3;    // 0 quiet, 1 wild
uniform float hype = 0.0;      // a burst (streaks, boost): everyone jumps higher

varying vec3 col;
varying float is_head;
varying float skin;

void vertex() {
	col = COLOR.rgb;
	is_head = UV.x;
	vec4 c = INSTANCE_CUSTOM;
	skin = c.y;
	float keen = mix(0.4, 1.0, c.z);
	float ph = fract(beat + c.x * 0.35);
	float hop = pow(1.0 - abs(sin(ph * PI)), 2.0);
	VERTEX.y += hop * (0.04 + 0.1 * energy * keen + 0.1 * hype) * (1.0 - c.w);
}

void fragment() {
	vec3 skins[4] = vec3[4](vec3(0.93, 0.74, 0.6), vec3(0.78, 0.55, 0.38), vec3(0.55, 0.36, 0.24), vec3(0.36, 0.23, 0.15));
	ALBEDO = mix(col, skins[int(clamp(skin * 4.0, 0.0, 3.0))], is_head);
	ROUGHNESS = 0.8;
}
