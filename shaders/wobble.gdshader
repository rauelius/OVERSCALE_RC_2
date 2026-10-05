shader_type spatial;
// The product room's distortion: walls and shelves ripple and breathe and
// their colours drift. Visual only - the collision boxes don't move.
uniform vec4 albedo : source_color = vec4(0.7, 0.7, 0.7, 1.0);
uniform float amp = 0.25;
uniform float speed = 1.0;
uniform float hue_drift = 0.3;
uniform float glow = 0.0;

varying vec3 wpos;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(TIME * speed + w.y * 0.7 + w.z * 0.15) * cos(TIME * speed * 0.6 + w.x * 0.2);
	VERTEX += NORMAL * s * amp;
	VERTEX.y += sin(TIME * speed * 0.5 + w.x * 0.1) * amp * 0.6;
	wpos = w;
}

void fragment() {
	float t = TIME * 0.4;
	vec3 shift = vec3(sin(t + wpos.x * 0.05), sin(t * 1.3 + wpos.z * 0.05 + 2.0), sin(t * 0.7 + wpos.y * 0.2 + 4.0)) * 0.5 + 0.5;
	vec3 col = mix(albedo.rgb, albedo.rgb * shift * 1.6, hue_drift);
	ALBEDO = col;
	EMISSION = col * glow * (0.6 + 0.4 * sin(TIME * 1.7 + wpos.z * 0.3));
	ROUGHNESS = 0.7;
}
