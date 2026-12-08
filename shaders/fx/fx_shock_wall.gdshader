// A shockwave you can see from the side: a ring-shaped wall that bursts outward.
// Put it on a CylinderMesh with both caps turned off. Set `mesh_height` to the mesh's height.
// Set `age` from 0 (start) to 1 (gone) with set_instance_shader_parameter("age", x).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

#include "fx_common.gdshaderinc"

instance uniform float age : hint_range(0.0, 1.0) = 0.0;
uniform vec3 color_hot : source_color = vec3(1.0, 0.95, 0.7);
uniform vec3 color_main : source_color = vec3(1.0, 0.5, 0.1);
uniform vec3 color_back : source_color = vec3(0.75, 0.12, 0.3);  // the inside of the wall
uniform float mesh_height = 1.0;
uniform float start_size : hint_range(0.0, 1.0) = 0.1;  // how small it starts
uniform float teeth = 16.0;                               // whole number: flames around the wall
uniform float glow = 1.0;      // keep at 1 on phones: brighter values wash the colours out there

varying float v_up;      // 0 at the ground, 1 at the top
varying float v_around;  // 0..1 once around

void vertex() {
	v_up = VERTEX.y / mesh_height + 0.5;
	v_around = atan(VERTEX.z, VERTEX.x) / TAU + 0.5;
	// Grow outward fast, then slow; sink back toward the ground as it ages.
	VERTEX.xz *= mix(start_size, 1.0, fx_ease_out(age));
	VERTEX.y = (v_up * (1.0 - age * 0.6) - 0.5) * mesh_height;
}

void fragment() {
	// Noise that scrolls upward, with no seam around the wall.
	float n = fx_noise_wrap(vec2(v_around * teeth, v_up * 2.5 - TIME * 2.5), teeth);
	// Solid at the ground, torn into teeth at the top; more torn as it ages.
	float body = fx_mask(n, v_up * (0.75 + age * 0.9) + age * 0.25, 0.03);
	float core = fx_mask(n, v_up * 1.6 + 0.25 + age * 0.4, 0.03);

	vec3 front = mix(color_main, color_hot, core);
	ALBEDO = (FRONT_FACING ? front : color_back) * glow;
	ALPHA = body * (1.0 - fx_window(age, 0.8, 1.0));
}
