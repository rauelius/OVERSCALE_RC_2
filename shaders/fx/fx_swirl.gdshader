// A spinning swirl. Put it on a flat PlaneMesh or QuadMesh.
// Set `age` from 0 (opening) to 1 (gone) with set_instance_shader_parameter("age", x),
// or leave age at 0.5 for a swirl that stays.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

#include "fx_common.gdshaderinc"

instance uniform float age : hint_range(0.0, 1.0) = 0.5;
uniform vec3 color_inner : source_color = vec3(0.85, 1.0, 1.0);
uniform vec3 color_outer : source_color = vec3(0.15, 0.6, 1.0);
uniform float twist = 5.0;    // how much more the middle is turned than the rim
uniform float spin = 2.0;     // turning speed
uniform float arms = 5.0;     // whole number: arms of the swirl
uniform float glow = 1.0;      // keep at 1 on phones: brighter values wash the colours out there

void fragment() {
	// Centre the mapping so everything turns around the middle.
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	// A gradient that is 1 in the middle and 0 at the rim drives the turning,
	// so the middle is turned further than the rim. Time keeps it spinning.
	float turn = (1.0 - r) * twist + TIME * spin;
	vec2 q = fx_rotate(p, turn);
	float around = atan(q.y, q.x) / TAU + 0.5;

	float n = fx_noise_wrap(vec2(around * arms, r * 3.0 - TIME * 0.8), arms);
	// Open up from the middle, then close toward the rim at the end.
	float open = fx_ease_out(fx_window(age, 0.0, 0.35));
	float close = fx_window(age, 0.7, 1.0);
	float body = fx_mask(n, 0.42 + r * 0.25 + close * 0.6, 0.03);
	body *= 1.0 - fx_mask(r, open * 0.95, 0.03);   // nothing outside the opening
	float core = fx_mask(n, 0.62 + r * 0.5, 0.03);

	ALBEDO = mix(color_outer, color_inner, core) * glow;
	ALPHA = body * (1.0 - close);
}
