shader_type spatial;
// A lit shop window on a quad (UV 0..1): warm light inside, racks of
// clothes, shelves or a display, bronze mullions, a sheen on the glass.
// Each window picks its own shop from where it stands.
uniform vec3 frame_col : source_color = vec3(0.42, 0.32, 0.2);
uniform vec3 warm : source_color = vec3(1.0, 0.82, 0.55);
uniform float glow = 1.25;
varying flat vec3 origin;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

vec3 palette(float h) {
	vec3 a[6] = vec3[6](vec3(0.85, 0.3, 0.3), vec3(0.25, 0.45, 0.8), vec3(0.95, 0.8, 0.3), vec3(0.35, 0.7, 0.45), vec3(0.8, 0.5, 0.75), vec3(0.95, 0.55, 0.25));
	return a[int(h * 5.99)];
}

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);   // y up
	float seed = hash(floor(origin.xz * 0.5 + 0.5) * 0.37 + floor(origin.y * 0.2));
	int kind = int(seed * 3.0);
	// The room behind the glass: bright near the ceiling lights, warmer down.
	vec3 room = warm * mix(0.32, 0.75, smoothstep(0.0, 0.95, uv.y));
	room *= 0.8 + 0.2 * smoothstep(0.05, 0.0, abs(fract(uv.x * 3.0) - 0.5) - 0.3);
	vec3 col = room;
	float lit = 1.0;
	if (kind == 0) {
		// Clothes on rails: a row of hanging garments, a second row behind.
		for (int r = 0; r < 2; r++) {
			float y0 = r == 0 ? 0.18 : 0.42;
			float y1 = y0 + 0.28;
			float n = r == 0 ? 11.0 : 15.0;
			float cell = floor(uv.x * n);
			float fx = fract(uv.x * n);
			float h = hash(vec2(cell, float(r) + seed * 9.0));
			float len = mix(0.6, 1.0, hash(vec2(cell, 4.0 + float(r))));
			float on = step(0.12, fx) * step(fx, 0.9) * step(y1 - (y1 - y0) * len, uv.y) * step(uv.y, y1) * step(0.18, h);
			col = mix(col, palette(h) * (r == 0 ? 1.0 : 0.75), on);
			float rail = step(abs(uv.y - y1 - 0.01), 0.006);
			col = mix(col, vec3(0.2), rail);
		}
	} else if (kind == 1) {
		// Shelves of boxes and goods.
		for (int r = 0; r < 4; r++) {
			float y0 = 0.12 + float(r) * 0.18;
			float shelf = step(abs(uv.y - y0), 0.008);
			float cell = floor(uv.x * 13.0);
			float h = hash(vec2(cell, float(r) * 3.0 + seed * 7.0));
			float tall = mix(0.06, 0.15, hash(vec2(cell, float(r) + 11.0)));
			float on = step(y0, uv.y) * step(uv.y, y0 + tall) * step(0.12, fract(uv.x * 13.0)) * step(fract(uv.x * 13.0), 0.92) * step(0.25, h);
			col = mix(col, palette(h), on);
			col = mix(col, vec3(0.35, 0.27, 0.2), shelf);
		}
	} else {
		// A display: mannequins on a plinth, a big coloured poster behind.
		float poster = step(0.55, uv.y) * step(uv.y, 0.85) * step(0.15, uv.x) * step(uv.x, 0.85);
		col = mix(col, palette(seed) * 1.1, poster * 0.85);
		for (int m = 0; m < 3; m++) {
			float cx = 0.25 + float(m) * 0.25;
			float body = step(abs(uv.x - cx), 0.035) * step(0.1, uv.y) * step(uv.y, 0.45);
			float head = step(length(vec2((uv.x - cx) * 3.0, uv.y - 0.49)), 0.04);
			vec3 outfit = palette(hash(vec2(seed, float(m))));
			col = mix(col, outfit, body);
			col = mix(col, vec3(0.92, 0.86, 0.8), head);
		}
		col = mix(col, vec3(0.6, 0.5, 0.4), step(uv.y, 0.1) * 0.8);
	}
	// The mullions and the transom.
	float fw = 0.012;
	float fr = step(min(uv.x, 1.0 - uv.x), fw) + step(abs(fract(uv.x * 3.0) - 0.5), 0.5) * 0.0
		+ step(abs(uv.x - 0.333), fw * 0.6) + step(abs(uv.x - 0.667), fw * 0.6)
		+ step(min(uv.y, 1.0 - uv.y), fw * 2.0) + step(abs(uv.y - 0.88), fw * 1.2);
	fr = clamp(fr, 0.0, 1.0);
	// The glass: a diagonal sheen.
	float sheen = smoothstep(0.08, 0.0, abs(fract((uv.x + uv.y * 0.6) * 1.3 + seed) - 0.5)) * 0.18;
	ALBEDO = mix(col * 0.35 + vec3(sheen), frame_col, fr);
	EMISSION = col * glow * (1.0 - fr) * lit;
	ROUGHNESS = mix(0.05, 0.5, fr);
	METALLIC = fr * 0.6;
}
