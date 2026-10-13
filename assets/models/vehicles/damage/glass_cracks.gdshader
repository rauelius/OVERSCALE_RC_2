shader_type spatial;
render_mode blend_mix,cull_disabled;
uniform sampler2D cracked_glass : source_color;
uniform float damage_amount : hint_range(0.0,1.0) = 1.0;
void fragment(){
 vec4 cracks=texture(cracked_glass,UV);
 ALBEDO=mix(vec3(0.65,0.78,0.83),cracks.rgb,cracks.a*damage_amount);
 ALPHA=max(0.15,cracks.a*damage_amount);
 ROUGHNESS=0.10+0.20*cracks.a*damage_amount;
}
