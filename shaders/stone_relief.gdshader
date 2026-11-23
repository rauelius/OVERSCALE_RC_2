shader_type spatial;
// (Nov 22) A carved stone relief from a portrait: the picture's light and
// dark become raised and sunken stone, inside a round medallion on a plain
// stone square (Orangeside Community College's plaques).

uniform sampler2D sheet : filter_linear_mipmap;
uniform vec4 rect = vec4(0.0, 0.0, 1.0, 1.0);   // uv x, y, w, h of the face
uniform vec3 stone : source_color = vec3(0.72, 0.68, 0.6);
uniform float depth = 6.0;

float h(vec2 uv) {
	vec3 c = textureLod(sheet, rect.xy + uv * rect.zw, 1.5).rgb;
	return dot(c, vec3(0.3, 0.55, 0.15));
}

void fragment() {
	vec2 uv = UV;
	float r = length(uv - 0.5);
	float inside = 1.0 - smoothstep(0.4, 0.42, r);
	float rim = smoothstep(0.4, 0.42, r) * (1.0 - smoothstep(0.44, 0.47, r));
	vec2 e = vec2(0.006, 0.0);
	float dx = (h(uv + e.xy) - h(uv - e.xy)) * inside;
	float dy = (h(uv + e.yx) - h(uv - e.yx)) * inside;
	vec3 n = normalize(vec3(-dx * depth, -dy * depth, 1.0));
	// The rim: a raised ring round the medallion.
	float rn = (r - 0.435) * 30.0 * (rim > 0.0 ? 1.0 : 0.0);
	n = normalize(n + vec3((uv - 0.5) / max(r, 0.001) * rn * 0.4, 0.0));
	NORMAL_MAP = n * 0.5 + 0.5;
	float grain = fract(sin(dot(floor(uv * 180.0), vec2(12.9898, 78.233))) * 43758.5453);
	ALBEDO = stone * (0.92 + 0.08 * grain) * mix(1.0, 0.86 + 0.28 * h(uv), inside * 0.5);
	ROUGHNESS = 0.9;
}
