shader_type spatial;
// A soft wall of drifting fog (a quad): denser low down, thinning upward,
// gone at the edges of the quad, fading out close to the camera so you can
// drive into it. Used along the edges of the swampy tracks (track_kit
// _fog_curtains) where the fog also drags cars back (MudField.air_drag).
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform vec3 color : source_color = vec3(0.62, 0.66, 0.62);
uniform float density = 0.55;
uniform float near_fade = 6.0;
varying vec3 wp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV;
	float edge = smoothstep(0.0, 0.25, uv.x) * smoothstep(1.0, 0.75, uv.x);
	float h = 1.0 - uv.y;   // 0 at the bottom
	float vertical = smoothstep(0.0, 0.12, h) * (1.0 - smoothstep(0.35, 1.0, h));
	vec2 q = vec2(wp.x + wp.z, wp.y) * 0.12 + vec2(TIME * 0.05, TIME * 0.02);
	float n = noise(q) * 0.6 + noise(q * 2.7 + 3.0) * 0.4;
	float cam = length(wp - CAMERA_POSITION_WORLD);
	float near = smoothstep(near_fade * 0.4, near_fade, cam);
	ALBEDO = color * (0.9 + 0.2 * n);
	// Seen edge-on a quad reads as a pane of glass: fade those.
	float facing = smoothstep(0.15, 0.6, abs(dot(NORMAL, VIEW)));
	ALPHA = clamp(density * edge * vertical * (0.45 + 0.75 * n) * near * facing, 0.0, 0.9);
}
