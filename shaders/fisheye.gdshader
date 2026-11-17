shader_type canvas_item;
// Hyper boost: the whole view bulges like a fisheye lens, with a touch of
// colour fringing at the edges and a cool vignette. `amount` 0..1.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float amount = 0.0;
uniform float aspect = 1.7778;
uniform float strength = 0.42;
// (Nov 17) How much of the colour fringe and blue vignette to add: the close
// race camera's steady slight bend has none; hyper boost has it all.
uniform float tint = 1.0;

vec2 bulge(vec2 uv, float k) {
	vec2 p = uv - 0.5;
	p.x *= aspect;
	float r2 = dot(p, p) / (0.25 * (aspect * aspect + 1.0));   // 1 at the corners
	// Centre magnified, edges squeezed in: straight lines bow outward.
	p *= (1.0 - k) + k * r2;
	p.x /= aspect;
	return p + 0.5;
}

void fragment() {
	float k = strength * amount;
	vec2 uv = SCREEN_UV;
	vec2 c = bulge(uv, k);
	vec2 fringe = (c - 0.5) * 0.012 * amount * tint;
	vec3 col;
	col.r = texture(screen, c + fringe).r;
	col.g = texture(screen, c).g;
	col.b = texture(screen, c - fringe).b;
	vec2 d = (uv - 0.5) * vec2(aspect, 1.0);
	float vig = smoothstep(0.55, 1.15, length(d));
	col = mix(col, col * vec3(0.55, 0.65, 1.0), vig * 0.6 * amount * tint);
	COLOR = vec4(col, 1.0);
}
