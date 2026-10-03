shader_type canvas_item;
// Menu background: desert dusk gradient with soft mesa silhouettes.

uniform vec3 sky_top : source_color = vec3(0.16, 0.12, 0.32);
uniform vec3 sky_mid : source_color = vec3(0.85, 0.4, 0.25);
uniform vec3 sky_low : source_color = vec3(1.0, 0.75, 0.45);
uniform vec3 rock : source_color = vec3(0.32, 0.12, 0.08);

float mesa(float x, float seed) {
	float h = 0.0;
	h += step(0.08, fract(x * 1.3 + seed)) * step(fract(x * 1.3 + seed), 0.34) * 0.12;
	h += step(0.55, fract(x * 0.9 + seed * 2.0)) * step(fract(x * 0.9 + seed * 2.0), 0.8) * 0.18;
	h += sin(x * 23.0 + seed) * 0.006;
	return h;
}

void fragment() {
	float y = UV.y;
	vec3 sky = mix(sky_top, sky_mid, smoothstep(0.0, 0.62, y));
	sky = mix(sky, sky_low, smoothstep(0.55, 0.78, y));
	float ground = 0.78 - mesa(UV.x, 0.17);
	float far_ground = 0.72 - mesa(UV.x * 0.7 + 0.3, 0.61) * 0.7;
	vec3 col = sky;
	col = mix(col, mix(rock, sky_mid, 0.45), step(far_ground, y));
	col = mix(col, rock, step(ground, y));
	COLOR = vec4(col, 1.0);
}
