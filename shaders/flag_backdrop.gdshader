shader_type canvas_item;
// (Nov 16, Rauel) The Android main menu's background: an orange and black
// checkered flag waving in the wind, sweeping across the screen in front
// of a dim checker wall that scrolls slower behind it (parallax). 2D only,
// so it costs the phone next to nothing. See scripts/ui/flag_backdrop.gd.

uniform vec4 orange : source_color = vec4(1.0, 0.46, 0.07, 1.0);
uniform vec4 dark : source_color = vec4(0.035, 0.03, 0.03, 1.0);
uniform float aspect = 1.7778;     // width / height, set by the script
uniform float speed = 1.0;
// (Nov 28, Rauel) Each mode recolours the flag's orange: the new colour
// sweeps across the screen with the ripple as `progress` runs 0 -> 1.
uniform vec4 to_color : source_color = vec4(1.0, 0.46, 0.07, 1.0);
uniform float progress = 1.0;

// A checkerboard with soft edges (no shimmering when the squares move).
float checker(vec2 p) {
	vec2 w = max(fwidth(p), vec2(1e-4));
	vec2 i = 2.0 * (abs(fract((p - 0.5 * w) * 0.5) - 0.5) - abs(fract((p + 0.5 * w) * 0.5) - 0.5)) / w;
	return 0.5 - 0.5 * i.x * i.y;
}

vec2 rot(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

void fragment() {
	float t = TIME * speed;
	vec2 uv = vec2(UV.x * aspect, UV.y);           // height = 1
	// The colour wave: a soft front crossing left to right, bent by a ripple.
	float front = mix(-0.6, aspect + 0.6, progress);
	float along = uv.x + sin(uv.y * 6.0 + t * 3.0) * 0.12 + (uv.y - 0.5) * 0.35;
	float k = 1.0 - smoothstep(front - 0.35, front + 0.35, along);
	vec3 accent = mix(orange.rgb, to_color.rgb, k);

	// --- Far layer: a dim checker wall, small squares, drifting slowly.
	vec2 fp = rot(uv, 0.22) * 9.0 + vec2(t * 0.35, t * 0.08);
	fp.y += sin(fp.x * 0.35 + t * 0.6) * 0.25;
	float fc = checker(fp);
	vec3 col = mix(dark.rgb, accent * 0.16, fc);
	// a warm glow low on the right, like light behind the flag
	float glow = exp(-2.6 * length(uv - vec2(aspect * 0.78, 0.92)));
	col += accent * 0.22 * glow;

	// --- Near layer: the flag, a wide band across the screen, rising to
	// the right, waving and scrolling faster (the parallax).
	vec2 q = rot(uv - vec2(aspect * 0.5, 0.55), 0.30);   // q.x along the flag, q.y across
	// The wave travels along the flag: two ripples, the second smaller.
	float ph1 = q.x * 3.2 - t * 2.4;
	float ph2 = q.x * 7.5 + q.y * 1.5 - t * 3.6;
	float wave = sin(ph1) * 0.055 + sin(ph2) * 0.018;
	float slope = cos(ph1) * 3.2 * 0.055 + cos(ph2) * 7.5 * 0.018;
	float half_w = 0.30 + sin(q.x * 1.3 - t * 0.9) * 0.02;
	float y = q.y - wave;
	float inside = 1.0 - smoothstep(half_w - 0.006, half_w + 0.006, abs(y));
	// the squares, stretched a little where the cloth folds
	vec2 np = vec2(q.x * 7.0 + t * 1.1, y * 7.0);
	float nc = checker(np);
	vec3 flag = mix(dark.rgb * 1.4, accent * 0.72, nc);   // gentle: kept below full brightness
	// folds: lit where the cloth faces up, shaded where it turns away
	float light = clamp(0.80 + slope * 2.2, 0.45, 1.30);
	flag *= light;
	// a soft sheen running along the crests
	flag += accent * 0.12 * pow(max(slope, 0.0) * 2.2, 3.0) * nc;
	flag += vec3(0.05) * pow(max(slope, 0.0) * 2.2, 3.0) * (1.0 - nc);
	// shadow the flag casts on the wall below it
	float shadow = 1.0 - 0.55 * (1.0 - smoothstep(half_w, half_w + 0.12, abs(y + 0.05))) * (1.0 - inside);
	col *= shadow;
	col = mix(col, flag, inside);

	// --- Finish: a gentle vignette.
	vec2 c = UV - 0.5;
	col *= 1.0 - 0.55 * dot(c, c) * 1.6;
	COLOR = vec4(col, 1.0);
}
