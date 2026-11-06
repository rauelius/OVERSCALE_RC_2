shader_type canvas_item;
// Music Mode: fades the far end of the highway into the background.
// (Nov 6, Music Battles) `wave`: hills and valleys rolling down the highway
// (attack level 3); `grey`: black and white (attack level 4).
uniform float fade_top = 0.2;
uniform float fade_bottom = 0.46;
uniform float wave = 0.0;
uniform float grey = 0.0;

void fragment() {
	vec2 uv = UV;
	uv.y += sin(UV.y * 22.0 - TIME * 5.0) * 0.03 * wave * smoothstep(0.15, 0.6, UV.y);
	vec4 c = texture(TEXTURE, uv);
	c.a *= smoothstep(fade_top, fade_bottom, uv.y);
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	c.rgb = mix(c.rgb, vec3(l), grey);
	COLOR = c;
}
