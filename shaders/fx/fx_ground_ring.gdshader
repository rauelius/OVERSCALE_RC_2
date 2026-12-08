// A shockwave ring lying on the ground. Put it on a flat PlaneMesh.
// Set `age` from 0 (start) to 1 (gone) with set_instance_shader_parameter("age", x).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

#include "fx_common.gdshaderinc"

instance uniform float age : hint_range(0.0, 1.0) = 0.0;
uniform vec3 color_hot : source_color = vec3(1.0, 0.95, 0.7);
uniform vec3 color_main : source_color = vec3(1.0, 0.5, 0.1);
uniform float thickness : hint_range(0.02, 0.6) = 0.28;
uniform float rough : hint_range(0.0, 1.0) = 0.45;   // how broken the edge is
uniform float teeth = 14.0;                          // whole number: pieces around the ring
uniform float glow = 1.0;      // keep at 1 on phones: brighter values wash the colours out there

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float around = atan(p.y, p.x) / TAU + 0.5;

	// Noise that goes once around the ring with no seam, drifting outward over time.
	float n = fx_noise_wrap(vec2(around * teeth, r * 4.0 - TIME * 1.5), teeth);

	// Timing: the ring grows fast then slows, and gets thinner as it ages.
	float radius = mix(0.08, 0.88, fx_ease_out(age));
	float thick = thickness * (1.0 - age * 0.75);

	// 1 in the middle of the band, 0 at its edges.
	float band = 1.0 - abs(r - radius) / max(thick, 0.001);

	// Sharp mask, with the noise eating into the band more and more as it ages.
	float body = fx_mask(band - n * rough * (0.5 + age * 2.0), 0.05, 0.03);
	float core = fx_mask(band - n * rough, 0.55, 0.03);

	ALBEDO = mix(color_main, color_hot, core) * glow;
	ALPHA = body * (1.0 - fx_window(age, 0.75, 1.0));
}
