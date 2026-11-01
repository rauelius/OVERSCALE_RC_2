shader_type spatial;
// The Music Lounge 3D stage's crowd (Nov 1, 2026): Wheel-Ball's block people
// (one coloured box each, no arms or legs: Rauel), drawn as one MultiMesh and
// hopping to the beat.
// Per person: COLOR = their colour, INSTANCE_CUSTOM.x = their timing (0-1),
// .z = how keen (0-1).
render_mode cull_back;

uniform float beat = 0.0;      // 0-1 through the current beat
uniform float energy = 0.3;    // 0 quiet, 1 wild
uniform float hype = 0.0;      // a burst (streaks, boost): everyone jumps higher

varying vec3 col;

void vertex() {
	col = COLOR.rgb;
	vec4 c = INSTANCE_CUSTOM;
	float keen = mix(0.4, 1.0, c.z);
	float ph = fract(beat + c.x * 0.35);
	float hop = pow(1.0 - abs(sin(ph * PI)), 2.0);
	VERTEX.y += hop * (0.06 + 0.12 * energy * keen + 0.12 * hype);
}

void fragment() {
	ALBEDO = col;
	ROUGHNESS = 0.8;
}
