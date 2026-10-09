shader_type spatial;
// The safety enclosure: clear panels with a faint hex pattern and frame
// lines, catching the light at glancing angles. Fades out right in front
// of the camera so it never blocks the view.
render_mode cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.75, 0.88, 1.0);
uniform float base_alpha = 0.06;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hexline(vec2 p) {
	p /= 3.0;
	vec2 r = vec2(1.0, 1.732);
	vec2 h = r * 0.5;
	vec2 a = mod(p, r) - h;
	vec2 b = mod(p - h, r) - h;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	vec2 q = abs(g);
	float d = max(q.x * 0.866 + q.y * 0.5, q.y);
	return smoothstep(0.43, 0.48, d);
}

void fragment() {
	vec2 p = abs(NORMAL.y) > 0.7 ? wp.xz : vec2(wp.x + wp.z, wp.y);
	float h = hexline(p);
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	float frame = 1.0 - smoothstep(0.0, 0.08, abs(fract(p.x / 12.0) - 0.5) - 0.48);
	float near = smoothstep(4.0, 14.0, length(wp - CAMERA_POSITION_WORLD));
	ALBEDO = tint;
	EMISSION = tint * (h * 0.08 + frame * 0.2);
	ROUGHNESS = 0.05;
	ALPHA = clamp(base_alpha + h * 0.03 + rim * 0.18 + frame * 0.22, 0.0, 0.5) * near;
}
