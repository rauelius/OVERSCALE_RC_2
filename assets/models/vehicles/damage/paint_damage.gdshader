shader_type spatial;
render_mode diffuse_burley;
uniform vec4 paint_color : source_color = vec4(1.0,0.78,0.02,1.0);
uniform sampler2D damage_mask : filter_linear_mipmap;
uniform float damage_amount : hint_range(0.0,1.0) = 0.0;
void fragment(){
 float mask=texture(damage_mask,UV).r;
 float wear=mask*damage_amount;
 vec3 primer=vec3(0.045,0.050,0.060);
 vec3 metal=vec3(0.43,0.45,0.47);
 ALBEDO=mix(paint_color.rgb,mix(primer,metal,smoothstep(0.80,0.98,mask)),wear);
 METALLIC=mix(0.12,0.75,wear*smoothstep(0.80,0.98,mask));
 ROUGHNESS=mix(0.28,0.70,wear);
}
