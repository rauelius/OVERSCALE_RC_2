shader_type spatial;
// (Dec 8, Rauel Q26) Water streaks: thin see-through streaks, lit by the
// scene. Each particle is a quad stretched along its own Y axis (the
// particles' "align Y to velocity" flag points it where it's flying) and
// turned round that axis to face the camera.
render_mode blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.85, 0.92, 1.0, 0.7);
uniform float width = 0.05;
uniform float streak_length = 0.45;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 axis = MODEL_MATRIX[1].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 ax = length(axis) > 0.0001 ? normalize(axis) : vec3(0.0, 1.0, 0.0);
	vec3 to_cam = normalize(CAMERA_POSITION_WORLD - center);
	vec3 side = cross(ax, to_cam);
	side = length(side) > 0.0001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	// (A QuadMesh of size 1: VERTEX runs -0.5..0.5.)
	vec3 w = center + side * VERTEX.x * width * s * 2.0 + ax * VERTEX.y * streak_length * s * 2.0;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(to_cam, 0.0)).xyz);
}

void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = tint.rgb * COLOR.rgb;
	ROUGHNESS = 0.15;
	SPECULAR = 0.6;
	EMISSION = tint.rgb * 0.35;   // (water catching the light, even in the dark)
	ALPHA = clamp(t.a * tint.a * COLOR.a * 1.4, 0.0, 1.0);
}
