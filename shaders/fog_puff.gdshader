shader_type spatial;
// A puff of low fog (Oct 23, Rauel: Dudleytown's fog "looks like translucent
// sheets, can you make it look more like actual fog?"). Each puff is a quad
// that always turns to face the camera (so it never shows an edge), round
// and soft with drifting wisps, fading where it meets the ground or a wall
// (soft particles: no hard line where it cuts into the scene) and when the
// camera is close (you drive into it, not through a pane). Many overlap into
// a bank. Used by track_kit _fog_banks.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix, fog_disabled;
uniform vec3 color : source_color = vec3(0.5, 0.52, 0.52);
uniform float density = 0.35;
uniform float near_fade = 7.0;
uniform float soft = 2.5;          // metres over which it fades into the ground
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec3 wp;
varying float seed;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	// Turn to the camera round the vertical only (it stays upright and low),
	// keeping the instance's size.
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 to_cam = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	to_cam.y = 0.0;
	to_cam = length(to_cam) > 0.001 ? normalize(to_cam) : vec3(0.0, 0.0, 1.0);
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to_cam));
	vec3 world = MODEL_MATRIX[3].xyz + right * VERTEX.x * sc.x + vec3(0.0, 1.0, 0.0) * VERTEX.y * sc.y;
	wp = world;
	seed = hash(MODEL_MATRIX[3].xz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * sc.x, 0.0), vec4(0.0, sc.y, 0.0, 0.0), vec4(to_cam, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	vec2 q = vec2(wp.x + wp.z, wp.y) * 0.18 + vec2(TIME * 0.04 + seed * 7.0, TIME * 0.015);
	float n = noise(q) * 0.55 + noise(q * 2.3 + 5.0) * 0.3 + noise(q * 5.1 + 9.0) * 0.15;
	// A soft round blob with a ragged outline (no straight edges: the
	// quad's own edges never show).
	float r = length(c) + (n - 0.5) * 0.45;
	float blob = 1.0 - smoothstep(0.1, 0.78, r);
	float wisps = smoothstep(0.2, 0.85, n);
	// Soft against whatever is behind it.
	float d = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 sp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
#else
	vec4 sp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
#endif
	float scene_z = -sp.z / sp.w;
	float edge = clamp((scene_z + VERTEX.z) / soft, 0.0, 1.0);
	float cam = length(wp - CAMERA_POSITION_WORLD);
	float near = smoothstep(near_fade * 0.35, near_fade, cam);
	ALBEDO = color * (0.92 + 0.16 * n);
	ALPHA = clamp(density * blob * (0.35 + 0.9 * wisps) * edge * near, 0.0, 0.85);
}
