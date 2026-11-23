shader_type spatial;
// Rustic fieldstone (Nov 22: the Hubbard Park band shell, 1956): rounded
// irregular stones of mixed browns, tans and greys set in pale mortar.
// Voronoi cells in world space, so any box can use it without UVs.

uniform vec3 stone_a : source_color = vec3(0.55, 0.44, 0.34);
uniform vec3 stone_b : source_color = vec3(0.42, 0.38, 0.35);
uniform vec3 stone_c : source_color = vec3(0.62, 0.52, 0.4);
uniform vec3 mortar : source_color = vec3(0.6, 0.57, 0.52);
uniform float size = 0.32;        // a stone's width
uniform float mortar_w = 0.07;

varying vec3 wpos;
varying vec3 wnrm;

vec2 hash22(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}
float hash12(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// x: distance to the nearest edge, yz: the cell id.
vec3 cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = 0.15 + 0.7 * hash22(i + g);
			vec2 r = g + o - f;
			r.y *= 1.35;   // stones a little wider than tall
			float d = dot(r, r);
			if (d < d1) { d2 = d1; d1 = d; id = i + g; }
			else if (d < d2) { d2 = d; }
		}
	}
	return vec3(sqrt(d2) - sqrt(d1), id);
}

void fragment() {
	vec3 n = abs(wnrm);
	vec2 p;
	if (n.y > 0.7) {
		p = wpos.xz;
	} else if (n.x > n.z) {
		p = vec2(wpos.z, wpos.y);
	} else {
		p = vec2(wpos.x, wpos.y);
	}
	vec3 c = cells(p / size);
	float h = hash12(c.yz);
	vec3 col = h < 0.4 ? mix(stone_a, stone_c, h / 0.4) : mix(stone_b, stone_a, (h - 0.4) / 0.6);
	col *= 0.85 + 0.25 * hash12(c.yz + 5.1);
	// A rounded face: darker toward each stone's edge.
	float edge = smoothstep(0.0, 0.35, c.x);
	col *= mix(0.7, 1.0, edge);
	float m = 1.0 - smoothstep(mortar_w * 0.6, mortar_w, c.x);
	ALBEDO = mix(col, mortar, m);
	ROUGHNESS = 0.95;
}
