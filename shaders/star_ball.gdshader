shader_type spatial;
// A big toy ball (Jester's Courtyard): yellow, a blue band round the
// middle and a red star on each half. Drawn from the sphere's own
// directions, so any sphere mesh works.
uniform vec3 top_color : source_color = vec3(0.98, 0.78, 0.15);
uniform vec3 band_color : source_color = vec3(0.12, 0.3, 0.8);
uniform vec3 star_color : source_color = vec3(0.85, 0.12, 0.12);
varying vec3 n;

float star5(vec2 p, float r, float rf) {
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-0.809016994375, -0.587785252292);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

void vertex() {
	n = normalize(VERTEX);
}

void fragment() {
	vec3 col = top_color;
	if (abs(n.y) < 0.27) {
		col = band_color;
	}
	for (int i = 0; i < 2; i++) {
		vec3 c = normalize(vec3(0.0, 0.62, 0.78)) * (i == 0 ? 1.0 : -1.0);
		if (dot(n, c) > 0.5) {
			vec3 t = normalize(cross(c, vec3(1.0, 0.0, 0.0)));
			vec3 b = cross(c, t);
			vec2 q = vec2(dot(n, t), dot(n, b));
			if (star5(q.yx * vec2(1.0, -1.0), 0.34, 0.45) < 0.0) {
				col = star_color;
			}
		}
	}
	ALBEDO = col;
	ROUGHNESS = 0.32;
	SPECULAR = 0.6;
}
