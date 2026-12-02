// (Dec 2, Rauel's replay-realism document, section 4) The RC tires' rubber
// squashing under load and shearing sideways and fore-aft, looks only.
// The same textures and settings as the Tripo wheels' own material
// (RCRig copies them in); only the tread moves: everything inside
// `rim_frac` of the radius (the rim) stays solid.
// Per wheel (instance uniforms, set by RCRig each tick near a camera):
//   flex_down.xyz  world "down" for this wheel (toward the ground)
//   flex_down.w    squash, as a fraction of the tire's radius
//   flex_shear.xyz where the contact patch is pushed (world units)
shader_type spatial;
render_mode world_vertex_coords, blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_normal = false;
uniform float normal_scale = 1.0;
uniform sampler2D texture_normal : hint_roughness_normal, filter_linear_mipmap, repeat_enable;
uniform float roughness : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D texture_roughness : hint_roughness_g, filter_linear_mipmap, repeat_enable;
uniform vec4 roughness_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D texture_metallic : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 metallic_channel = vec4(0.0, 0.0, 1.0, 0.0);
uniform float specular : hint_range(0.0, 1.0) = 0.5;
uniform float rim_frac = 0.62;

instance uniform vec4 flex_down = vec4(0.0, -1.0, 0.0, 0.0);
instance uniform vec4 flex_shear = vec4(0.0);

void vertex() {
	float sq = flex_down.w;
	if (sq > 0.0001 || dot(flex_shear.xyz, flex_shear.xyz) > 1e-10) {
		vec3 c = MODEL_MATRIX[3].xyz;
		vec3 axle = normalize(MODEL_MATRIX[0].xyz);
		float R = length(MODEL_MATRIX[1].xyz);
		vec3 d = VERTEX - c;
		vec3 radial = d - axle * dot(d, axle);
		float tread = smoothstep(rim_frac, 1.0, length(radial) / R);
		float h = dot(d, flex_down.xyz) / R;          // 1 at the contact point
		// Flatten the tread below the squash line (the patch on the ground)...
		float pen = h - (1.0 - sq);
		if (pen > 0.0) {
			VERTEX -= flex_down.xyz * pen * R * tread;
		}
		// ...and bulge the sidewalls a little beside it.
		float near_patch = smoothstep(1.0 - 3.0 * sq, 1.0, h);
		float side = dot(d, axle);
		VERTEX += axle * sign(side) * sq * 0.35 * R * tread * near_patch;
		// The patch pushed sideways / fore-aft, the top of the tire staying put.
		VERTEX += flex_shear.xyz * tread * clamp(h, 0.0, 1.0);
	}
}

void fragment() {
	ALBEDO = albedo.rgb * texture(texture_albedo, UV).rgb;
	METALLIC = metallic * dot(texture(texture_metallic, UV), metallic_channel);
	ROUGHNESS = roughness * dot(texture(texture_roughness, UV), roughness_channel);
	SPECULAR = specular;
	if (use_normal) {
		NORMAL_MAP = texture(texture_normal, UV).rgb;
		NORMAL_MAP_DEPTH = normal_scale;
	}
}
