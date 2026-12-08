// A boost flame as a real 3D shape. Put it on a CylinderMesh used as a cone
// (top radius 0, caps off): the wide end is the nozzle, the point is the flame's tip.
// Set `mesh_height` to the mesh's height. Set `power` (0 = off, 1 = full boost) with
// set_instance_shader_parameter("power", x).
shader_type spatial;
// Solid, not see-through: the mask is sharp, so the flame is cut out (alpha scissor). That lets the
// front of the flame cover its inside, so the inside colour only shows through the gaps.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "fx_common.gdshaderinc"

instance uniform float power : hint_range(0.0, 1.0) = 1.0;
uniform vec3 color_core : source_color = vec3(1.0, 1.0, 0.85);
uniform vec3 color_main : source_color = vec3(1.0, 0.55, 0.1);
uniform vec3 color_back : source_color = vec3(0.2, 0.45, 1.0);  // seen through the flame
uniform float mesh_height = 1.0;
uniform float speed = 4.0;     // how fast the flame streams
uniform float tongues = 6.0;   // whole number: flame tongues around the cone
uniform float wobble = 0.03;
uniform float glow = 1.0;      // keep at 1 on phones: brighter values wash the colours out there

varying float v_along;   // 0 at the nozzle, 1 at the tip
varying float v_around;  // 0..1 once around

void vertex() {
	v_along = VERTEX.y / mesh_height + 0.5;
	v_around = atan(VERTEX.z, VERTEX.x) / TAU + 0.5;
	// The flame gets longer with power, and its tip shakes.
	float len = mix(0.25, 1.0, power);
	VERTEX.y = (v_along * len - 0.5) * mesh_height;
	VERTEX.x += sin(TIME * 31.0 + v_along * 9.0) * wobble * v_along;
	VERTEX.z += cos(TIME * 27.0 + v_along * 7.0) * wobble * v_along;
}

void fragment() {
	// Noise streaming from the nozzle to the tip (moving the mapping, as the tutorial does).
	float n = fx_noise_wrap(vec2(v_around * tongues, v_along * 3.0 - TIME * speed), tongues);
	// Solid at the nozzle, broken into tongues toward the tip.
	float body = fx_mask(n, v_along * 1.05 - 0.08, 0.03);
	float core = fx_mask(n, v_along * 1.5 + 0.42, 0.03);

	vec3 front = mix(color_main, color_core, core);
	ALBEDO = (FRONT_FACING ? front : color_back) * glow;
	ALPHA = body * step(0.02, power);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
