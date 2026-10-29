shader_type spatial;
render_mode cull_disabled;
// Car body made by tools/convert_car.py: the region colors are painted into
// textures, and the base texture's alpha marks which parts are paint, so the
// paint color can be swapped without touching glass, trim or lights.
uniform sampler2D base_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D mr_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D emit_tex : source_color, hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
// (Oct 29) A Tripo body's normal map (Rauel's new cars); flat when there's none.
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 paint_color : source_color = vec4(0.95, 0.36, 0.07, 1.0);
uniform float paint_metallic : hint_range(0.0, 1.0) = 0.3;
uniform float paint_roughness : hint_range(0.0, 1.0) = 0.3;
uniform float glow = 1.5;
// The paint color the converter baked in. Swapping it out this way (rather than
// mixing by the mask) keeps the edges between paint and trim clean.
uniform vec4 bake_color : source_color = vec4(0.95, 0.36, 0.07, 1.0);

void fragment() {
	vec4 b = texture(base_tex, UV);
	vec3 mr = texture(mr_tex, UV).rgb;   // glTF layout: G = roughness, B = metallic
	float p = b.a;
	ALBEDO = clamp(b.rgb + p * (paint_color.rgb - bake_color.rgb), 0.0, 1.0);
	METALLIC = clamp(mr.b + p * (paint_metallic - 0.3), 0.0, 1.0);
	ROUGHNESS = clamp(mr.g + p * (paint_roughness - 0.3), 0.0, 1.0);
	CLEARCOAT = p * 0.7;
	CLEARCOAT_ROUGHNESS = 0.15;
	EMISSION = texture(emit_tex, UV).rgb * glow;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
}
