// One spark as a real 3D shape, for a particle system (CPUParticles3D or GPUParticles3D).
// Put it on a thin BoxMesh that is long along Y (for example 0.02 x 0.25 x 0.02) and turn on
// "align Y to velocity" in the particles, so each spark points the way it flies.
// Set `mesh_length` to the box's Y size. The spark's age comes from the particle itself.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 color_hot : source_color = vec3(1.0, 1.0, 0.8);
uniform vec3 color_mid : source_color = vec3(1.0, 0.6, 0.1);
uniform vec3 color_cool : source_color = vec3(0.9, 0.15, 0.05);
uniform float mesh_length = 0.25;
uniform float glow = 1.0;      // keep at 1 on phones: brighter values wash the colours out there

varying float v_age;    // 0 = just born, 1 = about to die
varying float v_along;  // 0 = tail, 1 = head

void vertex() {
	v_age = INSTANCE_CUSTOM.y;
	v_along = VERTEX.y / mesh_length + 0.5;
	// Thin tail, fat head; the whole spark thins as it ages.
	VERTEX.xz *= mix(0.1, 1.0, v_along) * (1.0 - v_age * 0.7);
}

void fragment() {
	// White-hot, then orange, then red as it cools (three flat steps for a toy look).
	vec3 col = mix(color_hot, color_mid, smoothstep(0.1, 0.3, v_age));
	col = mix(col, color_cool, smoothstep(0.55, 0.75, v_age));
	ALBEDO = col * glow * COLOR.rgb;
	ALPHA = mix(0.25, 1.0, v_along) * (1.0 - smoothstep(0.7, 1.0, v_age));
}
