shader_type spatial;
render_mode cull_disabled;
// Road surface. UV.x goes 0..1 across the road, UV.y is distance along it,
// UV2.x is the road width, so markings are drawn in real units.
// style: 0 = asphalt, 1 = wooden plank top, 2 = magnetic, 3 = plank sides,
// 4 = packed dirt (stadium), 5 = dirt embankment sides, 6 = cracked asphalt,
// 7 = mountain gravel, 8 = castle stone, 9 = grass/dirt trail,
// 10 = mall tile, 11 = marble, 12 = carpet, 13 = concrete, 14 = wet sand,
// 15 = soft sand, 16 = mud, 17 = escalator steel, 18 = shallow water,
// 19/20 = shore, 22 = pinball playfield, 23 = arcade carpet,
// 24 = steel deck plate (hazard-striped edges), 25 = steel grating,
// 26 = casino carpet with lit edge strips, 27 = aquarium floor with
// moving water light, 28 = the cosmic ribbon (glowing, flowing),
// 35 = indoor raceway (polished charcoal, yellow edge lines, white dashes;
// a mall floor, so it drives like tile).

uniform int style = 0;
uniform vec3 asphalt : source_color = vec3(0.045, 0.045, 0.055);
// Multiplies the asphalt styles (0, 6) only, not the paint: tracks with the
// newer warm lighting cool the road so it stays charcoal, not tan.
uniform vec3 asphalt_tint : source_color = vec3(1.0);
uniform float asphalt_gain = 1.0;
uniform vec3 paint : source_color = vec3(0.93, 0.93, 0.9);
uniform vec3 wood : source_color = vec3(0.62, 0.42, 0.24);
uniform vec3 hazard : source_color = vec3(1.0, 0.78, 0.1);
uniform vec3 hazard_b : source_color = vec3(0.05);   // the plank edge's other stripe
uniform vec3 magnet : source_color = vec3(0.55, 0.3, 1.0);
uniform vec3 dirt : source_color = vec3(0.32, 0.2, 0.12);
uniform vec3 dirt_light : source_color = vec3(0.55, 0.4, 0.26);
// Surface detail (Poly Haven, CC0; tools/make_detail_textures.py): grey grain
// centred on 50% (multiplied in x2, so the colours stay the game's own) and
// a normal map, per surface family. Set by RoadPath.
uniform sampler2D det_asphalt : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D nrm_asphalt : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D det_planks : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D nrm_planks : hint_normal, filter_linear_mipmap, repeat_enable;
// (Dec 8) How many road units one plank texture covers (a track can ask for finer grain: Dudleytown's toy-scale wood).
uniform float plank_tile = 2.4;
uniform sampler2D det_sand : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D nrm_sand : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D det_snow : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D nrm_snow : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D det_stone : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D nrm_stone : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_detail = false;
// (Dec 7) A picked Rainy or Storm (RaceWeather): a wet road, darker and
// shinier (0 = dry). Phones keep it at 0.
global uniform float g_wet;
// (Dec 8, Rauel's mud answers, game-answers-dec8-mud-textures-40q.md) Real
// dirt, mud and gravel: Poly Haven's Dirt Floor, Aerial Mud 1 and Forest
// Ground 04 (CC0; tools/make_ground_textures.py). _mat: R the grain (x2
// into each track's own colour, Q4), G height (0 = ruts and dips, where the
// puddles sit), B roughness. g_ground_depth: 1 on PC (the grooves catch
// light and shadow), 0 on phones (flat, Q14/Q16).
global uniform sampler2D g_ground_mud_mat : filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_ground_mud_nrm : filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_ground_dirt_mat : filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_ground_dirt_nrm : filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_ground_gravel_mat : filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_ground_gravel_nrm : filter_linear_mipmap, repeat_enable;
global uniform float g_ground_depth;
#include "res://shaders/ground_grass.gdshaderinc"
// (Q27/Q29/Q30) Where this stretch of road meets a dirt stretch (distances
// along the road, from RoadPath): mud smears in the rain, a dusty fringe
// when dry, fading out over about a car length.
uniform float spill_at[8];
// (Dec 8, quick-job answers Q2/Q4) A dirt road's sloped banks: churned dirt
// and mud, no tyre ruts, no puddles.
uniform bool is_bank = false;
uniform int spill_count = 0;
uniform float edge_inset = 0.7;
uniform float line_width = 0.3;
uniform float lane_width = 7.0;
uniform float dash_length = 5.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float band(float x, float center, float half_width) {
	float aa = fwidth(x) * 1.2;
	return 1.0 - smoothstep(half_width - aa, half_width + aa, abs(x - center));
}

// (Q26) Two sizes of the same picture, so a long road shows no repeat.
vec4 ground(sampler2D t, vec2 u) {
	vec4 a = texture(t, u);
	vec4 b = texture(t, u * 0.29 + vec2(0.37, 0.71));
	return vec4(mix(a.r, b.r, 0.3), a.g, mix(a.b, b.b, 0.3), 1.0);
}

void fragment() {
	float w = max(UV2.x, 1.0);
	float x = UV.x * w;
	float d = UV.y;
	if (style == 0 || style == 2) {
		vec3 base = style == 0 ? asphalt : magnet * 0.45;
		// Fine grain so the surface reads as asphalt at speed.
		float grain = use_detail ? 0.0 : hash(floor(vec2(x, d) * 3.0)) * 0.015;
		vec3 col = base + vec3(grain);
		if (style == 0) {
			col *= asphalt_tint * asphalt_gain;
		}
		float lines = max(band(x, edge_inset, line_width * 0.5), band(x, w - edge_inset, line_width * 0.5));
		float lanes = max(1.0, floor(w / lane_width + 0.5));
		float lw = w / lanes;
		float k = floor(x / lw + 0.5);
		float dash = step(mod(d, dash_length * 2.0), dash_length);
		if (k >= 1.0 && k <= lanes - 1.0) {
			lines = max(lines, band(x, k * lw, line_width * 0.5) * dash);
		}
		vec3 line_col = style == 0 ? paint : vec3(0.85, 0.75, 1.0);
		ALBEDO = mix(col, line_col, lines);
		ROUGHNESS = 0.85;
		if (style == 2) {
			EMISSION = magnet * 0.06;
		}
	} else if (style == 6) {
		// Old cracked asphalt: patchy, faded edge lines, dark crack lines.
		vec2 p = vec2(x, d);
		float n = noise2(p * 0.3);
		vec3 col = asphalt * 1.6 + vec3(0.05) * n + (use_detail ? vec3(0.01) : vec3(hash(floor(p * 3.0)) * 0.02));
		float cracks = 0.0;
		for (float k = 1.0; k < 4.0; k += 1.0) {
			float c = abs(noise2(p * 0.18 * k + k * 7.0) - 0.5);
			cracks = max(cracks, 1.0 - smoothstep(0.0, 0.025, c));
		}
		col = mix(col, vec3(0.015), cracks * 0.8);
		col *= asphalt_tint * asphalt_gain;
		float lines = max(band(x, edge_inset, line_width * 0.5), band(x, w - edge_inset, line_width * 0.5)) * step(0.35, noise2(p * 0.5));
		ALBEDO = mix(col, paint * 0.7, lines);
		ROUGHNESS = 0.9;
	} else if (style == 7) {
		// Loose mountain gravel over dirt.
		vec2 p = vec2(x, d);
		float stones = use_detail ? noise2(p * 3.0) : hash(floor(p * 4.0));
		vec3 col = mix(vec3(0.36, 0.3, 0.24), vec3(0.55, 0.5, 0.44), stones);
		col = mix(col, vec3(0.3, 0.22, 0.15), noise2(p * 0.25) * 0.5);
		ALBEDO = col;
		ROUGHNESS = 0.98;
	} else if (style == 8) {
		// Castle stone: big worn flagstones.
		vec2 p = vec2(x, d) / vec2(1.6, 1.1);
		vec2 cell = floor(p + vec2(0.5 * mod(floor(p.y), 2.0), 0.0));
		vec2 f = fract(p + vec2(0.5 * mod(floor(p.y), 2.0), 0.0));
		float joint = 1.0 - smoothstep(0.0, 0.06, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
		vec3 col = vec3(0.47, 0.45, 0.42) * (0.85 + 0.3 * hash(cell));
		ALBEDO = mix(col, vec3(0.2, 0.19, 0.18), joint);
		ROUGHNESS = 0.9;
	} else if (style == 9) {
		// Island trail: worn dirt in the middle, grass creeping in at the edges.
		vec2 p = vec2(x, d);
		float n = noise2(p * 0.4) * 0.6 + hash(floor(p * 5.0)) * 0.4;
		vec3 dirt_col = mix(vec3(0.3, 0.22, 0.13), vec3(0.42, 0.32, 0.2), n);
		float edge = smoothstep(2.2, 0.3, min(x, w - x)) + (noise2(p * 0.7) - 0.5) * 0.6;
		vec3 grass = mix(vec3(0.2, 0.38, 0.12), vec3(0.32, 0.5, 0.18), n);
		ALBEDO = mix(dirt_col, grass, clamp(edge, 0.0, 1.0));
		ROUGHNESS = 0.95;
	} else if (style == 10) {
		// Old mall tile: big squares, worn grout, a faded accent row.
		vec2 p = vec2(x, d) / 1.2;
		vec2 f = fract(p);
		float joint = 1.0 - smoothstep(0.0, 0.05, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
		vec2 cell = floor(p);
		float accent = step(0.5, mod(cell.x + cell.y, 2.0)) * step(mod(cell.y, 9.0), 1.0);
		vec3 col = mix(vec3(0.78, 0.74, 0.64), vec3(0.62, 0.48, 0.38), accent) * (0.9 + 0.15 * hash(cell));
		ALBEDO = mix(col, vec3(0.4, 0.38, 0.34), joint);
		ROUGHNESS = 0.25;
		SPECULAR = 0.6;
	} else if (style == 11) {
		// Polished marble: pale slabs with grey veins.
		vec2 p = vec2(x, d);
		float vein = 1.0 - smoothstep(0.0, 0.04, abs(noise2(p * 0.35 + noise2(p * 0.9) * 1.5) - 0.5));
		vec2 f = fract(p / 3.0);
		float joint = 1.0 - smoothstep(0.0, 0.015, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
		vec3 col = mix(vec3(0.9, 0.88, 0.84), vec3(0.55, 0.55, 0.56), vein * 0.6);
		ALBEDO = mix(col, vec3(0.6, 0.58, 0.55), joint);
		ROUGHNESS = 0.08;
		SPECULAR = 0.8;
	} else if (style == 12) {
		// Library carpet: deep red with a small repeating pattern.
		vec2 p = vec2(x, d);
		float pat = step(0.7, abs(sin(p.x * 2.1) * sin(p.y * 2.1)));
		vec3 col = mix(vec3(0.42, 0.1, 0.1), vec3(0.6, 0.45, 0.2), pat * 0.5) * (0.9 + 0.1 * hash(floor(p * 8.0)));
		ALBEDO = col;
		ROUGHNESS = 1.0;
	} else if (style == 13) {
		// Concrete: grey with expansion joints and stains, yellow edge lines.
		vec2 p = vec2(x, d);
		float joint = band(fract(d / 6.0), 0.0, 0.006) + band(fract(d / 6.0), 1.0, 0.006);
		vec3 col = vec3(0.52, 0.52, 0.5) * (0.85 + 0.2 * noise2(p * 0.4)) - vec3(0.12) * smoothstep(0.6, 0.9, noise2(p * 0.15));
		col = mix(col, vec3(0.3), clamp(joint, 0.0, 1.0));
		float lines = max(band(x, edge_inset, line_width * 0.6), band(x, w - edge_inset, line_width * 0.6));
		ALBEDO = mix(col, hazard, lines);
		ROUGHNESS = 0.85;
	} else if (style == 14) {
		// Wet sand at the waterline: dark, smooth and shiny (fast).
		vec2 p = vec2(x, d);
		vec3 col = mix(vec3(0.42, 0.37, 0.3), vec3(0.5, 0.45, 0.36), noise2(p * 0.3));
		ALBEDO = col;
		ROUGHNESS = 0.25;
		SPECULAR = 0.7;
	} else if (style == 19 || style == 20) {
		// The shore: wet packed sand on the water side (dark, shiny, fast),
		// soft dry sand inland (pale, rippled, slow). Same line as
		// RoadPath.shore_wet_fraction.
		vec2 p = vec2(x, d);
		float u = style == 20 ? UV.x : 1.0 - UV.x;
		float edge = 1.0 - (0.42 + 0.07 * sin(d * 0.045) + 0.03 * sin(d * 0.13 + 1.0));
		float wob = (noise2(p * 0.35) - 0.5) * 0.03;
		float wet = smoothstep(edge - 0.015, edge + 0.015, u + wob);
		float rip = sin(d * 1.3 + noise2(p * 0.2) * 6.0) * 0.5 + 0.5;
		vec3 dry = mix(vec3(0.6, 0.51, 0.36), vec3(0.67, 0.58, 0.42), rip * 0.6 + (use_detail ? 0.1 : hash(floor(p * 7.0)) * 0.2));
		vec3 damp = mix(vec3(0.3, 0.24, 0.17), vec3(0.36, 0.29, 0.21), noise2(p * 0.3));
		// A thin line of shell and wrack where the tide stopped.
		float wrack = (1.0 - smoothstep(0.0, 0.012, abs(u + wob - edge + 0.02))) * 0.7;
		vec3 col = mix(dry, damp, wet);
		col = mix(col, vec3(0.35, 0.3, 0.22), wrack);
		ALBEDO = col;
		ROUGHNESS = mix(1.0, 0.7, wet);
		SPECULAR = mix(0.15, 0.2, wet);
	} else if (style == 15) {
		// Dry soft sand: pale, rippled, footprints (slow).
		vec2 p = vec2(x, d);
		float rip = sin(d * 1.3 + noise2(p * 0.2) * 6.0) * 0.5 + 0.5;
		vec3 col = mix(vec3(0.82, 0.74, 0.56), vec3(0.9, 0.84, 0.66), rip * 0.6 + (use_detail ? 0.1 : hash(floor(p * 7.0)) * 0.2));
		ALBEDO = col;
		ROUGHNESS = 1.0;
	} else if (style == 16) {
		// Mud: dark brown with glossy wet patches.
		vec2 p = vec2(x, d);
		float wet = smoothstep(0.55, 0.7, noise2(p * 0.25));
		vec3 col = mix(vec3(0.22, 0.15, 0.09), vec3(0.3, 0.21, 0.12), noise2(p * 1.2));
		ALBEDO = mix(col, vec3(0.15, 0.12, 0.09), wet);
		ROUGHNESS = mix(0.95, 0.15, wet);
	} else if (style == 17) {
		// A dead escalator: steel steps with ribs, yellow step edges.
		float step_f = fract(d / 0.9);
		float rib = step(0.5, fract(x * 6.0));
		vec3 col = mix(vec3(0.45, 0.46, 0.48), vec3(0.62, 0.63, 0.65), rib);
		col = mix(col, hazard, step(0.88, step_f));
		ALBEDO = col;
		METALLIC = 0.7;
		ROUGHNESS = 0.35;
	} else if (style == 18) {
		// Shallow water over stone: dark, reflective, rippling.
		vec2 p = vec2(x, d);
		float rip = noise2(p * 0.8 + vec2(TIME * 0.4, TIME * 0.3));
		ALBEDO = mix(vec3(0.08, 0.1, 0.11), vec3(0.15, 0.18, 0.2), rip);
		ROUGHNESS = 0.05;
		SPECULAR = 0.9;
	} else if (style == 22) {
		// A giant pinball playfield: glossy printed art, star speckle,
		// chasing arrow inserts down the middle and white lane edges.
		vec2 p = vec2(x, d);
		vec3 base = mix(vec3(0.06, 0.1, 0.32), vec3(0.2, 0.05, 0.3), noise2(p * 0.05));
		float stars = step(0.94, hash(floor(p * 0.7)));
		float ax = abs(x - w * 0.5);
		float ad = mod(d, 10.0);
		float arrow = step(ad, 4.0) * step(ax, 2.2 - ad * 0.55);
		float chase = step(0.5, fract(TIME * 1.5 - d * 0.05));
		vec3 col = base + vec3(0.9, 0.8, 0.3) * stars * 0.35;
		col = mix(col, vec3(1.0, 0.3, 0.15), arrow);
		float lines = max(band(x, 0.6, 0.12), band(x, w - 0.6, 0.12));
		col = mix(col, vec3(0.95), lines);
		ALBEDO = col;
		EMISSION = vec3(1.0, 0.3, 0.15) * arrow * chase * 1.5;
		ROUGHNESS = 0.12;
		SPECULAR = 0.8;
	} else if (style == 23) {
		// Black arcade carpet with neon squiggles and confetti triangles.
		vec2 p = vec2(x, d);
		float s1 = band(fract(p.x * 0.3 + sin(p.y * 0.45) * 0.5), 0.5, 0.05);
		float s2 = band(fract(p.y * 0.2 + sin(p.x * 0.7) * 0.35), 0.5, 0.035);
		vec2 c = floor(p / 1.7);
		vec2 f = fract(p / 1.7);
		float tri = step(0.8, hash(c)) * step(f.x + f.y, 0.65);
		vec3 col = vec3(0.03, 0.025, 0.04) * (0.85 + 0.3 * hash(floor(p * 8.0)));
		col = mix(col, vec3(0.1, 0.85, 0.95) * 0.6, s1);
		col = mix(col, vec3(0.95, 0.2, 0.75) * 0.6, s2);
		col = mix(col, vec3(0.95, 0.85, 0.15) * 0.5, tri);
		ALBEDO = col;
		EMISSION = (vec3(0.1, 0.85, 0.95) * s1 + vec3(0.95, 0.2, 0.75) * s2) * 0.25;
		ROUGHNESS = 1.0;
	} else if (style == 24) {
		// Steel deck plate: diamond tread, panel seams, yellow/black edges.
		vec2 p = vec2(x, d);
		vec2 q = vec2(p.x + p.y, p.x - p.y) * 2.2;
		float tread = step(0.8, abs(sin(q.x)) * abs(sin(q.y)));
		float seam = band(fract(d / 8.0), 0.0, 0.004) + band(fract(d / 8.0), 1.0, 0.004);
		vec3 col = vec3(0.42, 0.43, 0.45) * (0.9 + 0.15 * noise2(p * 0.2)) + vec3(0.06) * tread;
		col = mix(col, vec3(0.22), clamp(seam, 0.0, 1.0));
		float edge = 1.0 - step(0.9, min(x, w - x));
		float stripe = step(0.5, fract((d + x) * 0.5));
		col = mix(col, mix(vec3(0.05), vec3(0.95, 0.75, 0.1), stripe), edge);
		ALBEDO = col;
		METALLIC = 0.6;
		ROUGHNESS = 0.45;
	} else if (style == 25) {
		// Steel grating on the connectors: a dark open grid.
		vec2 p = vec2(x, d);
		float gx = band(fract(p.x / 0.6), 0.5, 0.12);
		float gy = band(fract(p.y / 0.6), 0.5, 0.12);
		float bars = max(gx, gy);
		vec3 col = mix(vec3(0.05, 0.05, 0.06), vec3(0.5, 0.52, 0.55), bars);
		float edge = 1.0 - step(0.6, min(x, w - x));
		col = mix(col, vec3(0.95, 0.75, 0.1), edge);
		ALBEDO = col;
		METALLIC = 0.5;
		ROUGHNESS = 0.5;
	} else if (style == 26) {
		// Casino carpet: wine red with gold scrolls and stars, and bright
		// LED strips along both edges so the line reads in the glare.
		vec2 p = vec2(x, d);
		float scroll = band(fract(length(fract(p / 3.0) - 0.5) * 3.0 + noise2(p * 0.3) * 0.3), 0.5, 0.06);
		float star = step(0.9, hash(floor(p * 0.9))) * step(length(fract(p * 0.9) - 0.5), 0.18);
		vec3 col = vec3(0.32, 0.04, 0.08) * (0.85 + 0.25 * noise2(p * 0.5));
		col = mix(col, vec3(0.75, 0.55, 0.15), scroll * 0.7);
		col = mix(col, vec3(0.95, 0.85, 0.4), star);
		float led = 1.0 - step(0.45, min(x, w - x));
		float chase = 0.6 + 0.4 * step(0.5, fract(TIME * 2.0 - d * 0.1));
		col = mix(col, vec3(0.2, 0.95, 1.0), led);
		ALBEDO = col;
		EMISSION = vec3(0.2, 0.95, 1.0) * led * chase * 2.5 + vec3(0.75, 0.55, 0.15) * scroll * 0.08;
		ROUGHNESS = 1.0;
	} else if (style == 27) {
		// Aquarium floor: dark blue terrazzo, cyan edge lines, and moving
		// rippled light as if from the tanks above.
		vec2 p = vec2(x, d);
		float c1 = noise2(p * 0.35 + vec2(TIME * 0.35, TIME * 0.2));
		float c2 = noise2(p * 0.5 - vec2(TIME * 0.25, -TIME * 0.3));
		float caustic = pow(1.0 - abs(c1 - c2), 8.0);
		vec3 col = vec3(0.1, 0.16, 0.24) * (0.9 + 0.2 * hash(floor(p * 5.0)));
		col += vec3(0.3, 0.6, 0.75) * caustic * 0.6;
		float lines = max(band(x, 0.5, 0.12), band(x, w - 0.5, 0.12));
		col = mix(col, vec3(0.4, 0.9, 1.0), lines);
		ALBEDO = col;
		EMISSION = vec3(0.3, 0.7, 0.9) * (caustic * 0.25 + lines * 0.8);
		ROUGHNESS = 0.2;
		SPECULAR = 0.7;
	} else if (style == 28) {
		// The ribbon through the void: deep violet glass with glowing edges
		// and pulses of light running along it.
		vec2 p = vec2(x, d);
		float edge = 1.0 - smoothstep(0.0, 0.9, min(x, w - x));
		float pulse = pow(0.5 + 0.5 * sin(d * 0.15 - TIME * 6.0), 12.0);
		float grid = max(band(fract(d / 4.0), 0.5, 0.01), band(fract(x / 4.0), 0.5, 0.012)) * 0.4;
		vec3 core = mix(vec3(0.08, 0.03, 0.18), vec3(0.15, 0.05, 0.3), noise2(p * 0.08 + vec2(0.0, TIME * 0.1)));
		vec3 edge_col = mix(vec3(0.3, 0.9, 1.0), vec3(1.0, 0.35, 0.9), 0.5 + 0.5 * sin(d * 0.02));
		vec3 col = core + edge_col * (grid * 0.5);
		col = mix(col, edge_col, edge);
		ALBEDO = col;
		EMISSION = edge_col * (edge * 2.5 + pulse * 0.6 + grid * 0.6);
		ROUGHNESS = 0.2;
	} else if (style == 29) {
		// A giant leaf: deep green with the central vein, side veins
		// running out to the edges, a faint glow along the veins.
		float c = abs(x - w * 0.5);
		float vein = 1.0 - smoothstep(0.15, 0.55, c);
		float side_v = band(fract((d - c * 0.9) / 5.0), 0.5, 0.04) * smoothstep(0.6, 1.2, c);
		float n = noise2(vec2(x, d) * 0.3) * 0.5 + noise2(vec2(x, d) * 1.6) * 0.2;
		vec3 leaf = mix(vec3(0.24, 0.5, 0.13), vec3(0.36, 0.62, 0.19), n);
		leaf = mix(leaf, vec3(0.14, 0.36, 0.09), smoothstep(w * 0.32, w * 0.5, c));
		vec3 vein_col = vec3(0.74, 0.9, 0.48);
		vec3 col = mix(leaf, vein_col, max(vein, side_v * 0.7));
		ALBEDO = col;
		EMISSION = vein_col * (vein * 0.35 + side_v * 0.25) * (0.7 + 0.3 * sin(TIME * 1.5 + d * 0.05));
		ROUGHNESS = 0.55;
	} else if (style == 30 || style == 31 || style == 32) {
		// Snow: groomed corduroy (30), blue ice (31), loose powder (32).
		vec2 p = vec2(x, d);
		float n = noise2(p * 0.25) * 0.6 + noise2(p * 1.3) * 0.3;
		float sparkle = step(0.985, hash(floor(p * 9.0))) * 0.6;
		if (style == 30) {
			float cord = band(fract(x / 0.7), 0.5, 0.18) * 0.06;
			vec3 col = mix(vec3(0.86, 0.9, 0.96), vec3(0.95, 0.97, 1.0), n) - vec3(cord);
			float edge = smoothstep(1.2, 0.0, min(x, w - x));
			col = mix(col, vec3(0.75, 0.82, 0.92), edge * 0.5);
			ALBEDO = col + vec3(sparkle);
			ROUGHNESS = 0.75;
		} else if (style == 31) {
			float cracks = band(fract(noise2(p * 0.15) * 6.0), 0.5, 0.04) * 0.25;
			vec3 col = mix(vec3(0.6, 0.78, 0.92), vec3(0.78, 0.9, 0.98), n) - vec3(cracks);
			ALBEDO = col;
			ROUGHNESS = 0.08;
			METALLIC = 0.1;
		} else {
			float lumps = noise2(p * 0.6) * 0.5 + noise2(p * 2.4) * 0.2;
			vec3 col = mix(vec3(0.92, 0.94, 0.98), vec3(1.0), lumps);
			ALBEDO = col + vec3(sparkle * 0.5);
			ROUGHNESS = 0.95;
		}
	} else if (style == 33) {
		// A conveyor belt: dark rubber slats running along, steel side rails.
		float slats = band(fract((d - TIME * 8.0) / 1.2), 0.5, 0.06);
		float rail = 1.0 - smoothstep(0.3, 0.6, min(x, w - x));
		vec3 col = mix(vec3(0.1, 0.1, 0.11), vec3(0.2, 0.2, 0.21), slats);
		col = mix(col, vec3(0.55, 0.56, 0.58), rail);
		float chevron = band(fract((d - TIME * 8.0) / 6.0 + abs(x - w * 0.5) * 0.08), 0.5, 0.05) * (1.0 - rail);
		col = mix(col, vec3(0.95, 0.75, 0.1), chevron * 0.8);
		ALBEDO = col;
		ROUGHNESS = 0.7;
		METALLIC = rail * 0.7;
	} else if (style == 34) {
		// Polishing-wing floor: concrete under a film of fine silver dust.
		vec2 p = vec2(x, d);
		float n = noise2(p * 0.4) * 0.6 + noise2(p * 2.0) * 0.3;
		float glint = step(0.97, hash(floor(p * 12.0)));
		vec3 col = mix(vec3(0.5, 0.52, 0.55), vec3(0.72, 0.74, 0.78), n) + vec3(glint * 0.4);
		ALBEDO = col;
		ROUGHNESS = 0.3;
		METALLIC = 0.45;
	} else if (style == 36) {
		// Plowed mountain road (Powder Ridge's concept): asphalt with white
		// edge lines and centre dashes, snow dusted in from the edges and in
		// drifts here and there. Drives as groomed snow (30).
		vec2 p = vec2(x, d);
		vec3 col = asphalt * asphalt_tint + vec3(use_detail ? 0.0 : hash(floor(p * 3.0)) * 0.015);
		float lines = max(band(x, edge_inset + 0.3, line_width * 0.5), band(x, w - edge_inset - 0.3, line_width * 0.5));
		float lanes = max(1.0, floor(w / lane_width + 0.5));
		float lw = w / lanes;
		float k = floor(x / lw + 0.5);
		float dash = step(mod(d, dash_length * 2.0), dash_length);
		if (k >= 1.0 && k <= lanes - 1.0) {
			lines = max(lines, band(x, k * lw, line_width * 0.5) * dash);
		}
		col = mix(col, paint, lines * 0.9);
		float n = noise2(p * 0.18) * 0.6 + noise2(p * 0.9) * 0.4;
		float edge = min(x, w - x);
		float dust = smoothstep(1.3 + n * 1.2, 0.2, edge) + smoothstep(0.78, 0.92, noise2(p * vec2(0.08, 0.03))) * 0.55;
		col = mix(col, vec3(0.9, 0.93, 0.98), clamp(dust, 0.0, 1.0));
		ALBEDO = col;
		ROUGHNESS = mix(0.8, 0.7, dust);
	} else if (style == 35) {
		// Indoor raceway laid over a mall floor: polished charcoal with a
		// soft sheen, yellow edge lines, white centre dashes.
		vec3 col = asphalt * asphalt_tint * 1.1 + vec3(use_detail ? 0.0 : hash(floor(vec2(x, d) * 3.0)) * 0.015);
		float edge = max(band(x, edge_inset + 0.15, line_width * 0.6), band(x, w - edge_inset - 0.15, line_width * 0.6));
		float lanes = max(1.0, floor(w / lane_width + 0.5));
		float lw = w / lanes;
		float k = floor(x / lw + 0.5);
		float dash = step(mod(d, 6.0), 2.4);
		float centre = (k >= 1.0 && k <= lanes - 1.0) ? band(x, k * lw, line_width * 0.5) * dash : 0.0;
		col = mix(col, vec3(0.95, 0.72, 0.12), edge);
		col = mix(col, vec3(0.92, 0.92, 0.88), centre);
		ALBEDO = col;
		ROUGHNESS = 0.38;
		SPECULAR = 0.6;
	} else if (style == 4 || style == 5) {
		// Dirt: dark churned middle, lighter packed edges, tyre ruts along it.
		vec2 p = vec2(x, d);
		float n = noise2(p * 0.35) * 0.6 + noise2(p * 1.7) * 0.3 + hash(floor(p * 6.0)) * 0.1;
		vec3 col = mix(dirt * 0.8, dirt * 1.25, n);
		if (style == 4) {
			float edge = smoothstep(2.5, 0.6, min(x, w - x));
			col = mix(col, dirt_light * (0.9 + 0.2 * n), edge * 0.8);
			float ruts = 0.0;
			float lanes = max(1.0, floor(w / 6.0));
			for (float k = 0.0; k < 8.0; k += 1.0) {
				if (k >= lanes) break;
				float c = (k + 0.5) * w / lanes;
				ruts += band(x, c - 0.9, 0.25) + band(x, c + 0.9, 0.25);
			}
			col *= 1.0 - 0.18 * clamp(ruts, 0.0, 1.0) * (0.6 + 0.4 * noise2(vec2(d * 0.2, x)));
		} else {
			col = mix(col, dirt_light * 0.8, 0.35);
		}
		ALBEDO = col;
		ROUGHNESS = 0.97;
	} else {
		// Wooden planks laid across the road, with hazard-striped edges.
		float plank = floor(d / 1.6);
		float seam = band(fract(d / 1.6), 0.0, 0.02) + band(fract(d / 1.6), 1.0, 0.02);
		float tint = hash(vec2(plank, 3.0)) * 0.18 - 0.09;
		float grain = sin(x * 9.0 + hash(vec2(plank, 7.0)) * 30.0) * 0.03;
		vec3 col = wood * (1.0 + tint + grain);
		col = mix(col, col * 0.45, clamp(seam, 0.0, 1.0));
		if (style == 1) {
			float edge = step(x, 0.8) + step(w - 0.8, x);
			float stripe = step(0.5, fract((d + x) / 2.4));
			vec3 hz = mix(hazard, hazard_b, stripe);
			col = mix(col, hz, clamp(edge, 0.0, 1.0));
		}
		ALBEDO = col;
		ROUGHNESS = 0.9;
	}

	// Surface detail by family (see the det_ / nrm_ uniforms).
	int fam = (style == 0 || style == 6 || style == 13 || style == 35 || style == 36) ? 1
		: (style == 1 || style == 3) ? 2
		: (style == 14 || style == 15 || style == 19 || style == 20) ? 3
		: (style >= 30 && style <= 32) ? 4
		: (style == 8 || (style == 7 && !use_detail)) ? 5 : 0;
	if (use_detail && fam > 0) {
		vec2 pd = vec2(x, d);
		if (fam == 2) {
			pd = pd.yx;   // planks run across the road
		}
		float tile = fam == 1 ? 3.2 : (fam == 2 ? plank_tile : (fam == 4 ? 4.5 : 3.4));
		vec2 u1 = pd / tile;
		vec2 u2 = u1 * 0.27 + vec2(0.37, 0.71);
		float dt = 0.5;
		vec3 nm = vec3(0.5, 0.5, 1.0);
		float k = 0.8;
		float depth = 0.6;
		if (fam == 1) { dt = texture(det_asphalt, u1).r * 0.7 + texture(det_asphalt, u2).r * 0.3; nm = texture(nrm_asphalt, u1).rgb; k = 0.9; depth = 0.6; }
		else if (fam == 2) { dt = texture(det_planks, u1).r * 0.8 + texture(det_planks, u2).r * 0.2; nm = texture(nrm_planks, u1).rgb; k = 0.8; depth = 0.9; }
		else if (fam == 3) { dt = texture(det_sand, u1).r * 0.7 + texture(det_sand, u2).r * 0.3; nm = texture(nrm_sand, u1).rgb; k = 0.7; depth = 0.5; }
		else if (fam == 4) { dt = texture(det_snow, u1).r * 0.7 + texture(det_snow, u2).r * 0.3; nm = texture(nrm_snow, u1).rgb; k = 0.45; depth = 0.4; }
		else { dt = texture(det_stone, u1).r * 0.7 + texture(det_stone, u2).r * 0.3; nm = texture(nrm_stone, u1).rgb; k = 0.7; depth = 0.8; }
		ALBEDO *= mix(1.0, dt * 2.0, k);
		NORMAL_MAP = nm;
		NORMAL_MAP_DEPTH = depth;
	}
	// (Dec 8, Rauel's mud answers) Dirt, trails and mud roads: the Dirt Floor
	// grain when dry; in the rain (and always on mud roads, a bit drier
	// when it isn't raining, Q12) proper mud: dark, matte, rutted along
	// the road at toy-car size (Q5-Q8), with small puddles in the ruts here
	// and there that mirror the sky and lamps on PC (Q19/Q20/Q37). Trails
	// keep their grass edges, darker in rain, the mud creeping in (Q11).
	// Gravel keeps its own colour with Forest Ground 04's stones; in the
	// rain it darkens, mud fills between the stones, their tops glisten a
	// little, a few small puddles (Q10/Q22). Slow colour patches break the
	// repeat (Q26). Entry Phone (no detail) keeps the old look (Q31).
	bool ground_done = false;
	if (use_detail && (style == 4 || style == 5 || style == 9 || style == 16 || style == 7)) {
		ground_done = true;
		vec2 p = vec2(x, d);
		float patch = noise2(p * 0.06) * 0.5 + noise2(p * 0.17 + 5.0) * 0.5;
		vec3 base = ALBEDO * (0.86 + 0.28 * patch);
		// Puddles only where this set pattern allows (a few, here and there).
		float spots = smoothstep(0.5, 0.68, noise2(p * 0.11 + vec2(3.0, 9.0)));
		float shiny = mix(0.3, 0.03, g_ground_depth);   // (phones: plain dark puddles)
		if (style == 7) {
			vec2 ug = p / 3.2;
			vec4 gg = ground(g_ground_gravel_mat, ug);
			vec3 col = base * mix(1.0, gg.r * 2.0, 0.9);
			float h = gg.g;
			float wet = g_wet;
			float between = 1.0 - smoothstep(0.3, 0.55, h);
			col = mix(col, col * vec3(0.62, 0.55, 0.48), wet);
			col = mix(col, base * vec3(0.42, 0.35, 0.28), between * wet * 0.75);
			float rough = mix(0.97, mix(0.88, 0.4, smoothstep(0.6, 0.85, h)), wet);
			float pud = (1.0 - smoothstep(0.06, 0.1, h)) * spots * wet;
			ALBEDO = mix(col, base * 0.22, pud);
			ROUGHNESS = mix(rough, shiny, pud);
			SPECULAR = mix(mix(0.3, 0.45, wet), 0.6, pud);
			NORMAL_MAP = mix(texture(g_ground_gravel_nrm, ug).rgb, vec3(0.5, 0.5, 1.0), pud);
			NORMAL_MAP_DEPTH = 1.1 * g_ground_depth;
		} else {
			vec2 ud = p / 3.0;
			vec4 dg = ground(g_ground_dirt_mat, ud);
			// The mud photo's ruts run along its x: along the road (Q7).
			vec2 um = is_bank ? vec2(d * 0.6 + x * 0.8, x * 0.6 - d * 0.8) / 4.0 : vec2(d, x) / 5.0;
			vec4 mg = ground(g_ground_mud_mat, um);
			vec3 mn = texture(g_ground_mud_nrm, um).rgb;
			mn = vec3(mn.g, mn.r, mn.b);   // (the picture is turned: swap its x and y)
			float mk = style == 16 ? mix(0.75, 1.0, g_wet) : g_wet;
			float grass = 0.0;
			if (style == 9) {
				float edge = smoothstep(2.2, 0.3, min(x, w - x)) + (noise2(p * 0.7) - 0.5) * 0.6;
				grass = clamp(edge - 0.35 * g_wet, 0.0, 1.0);   // (the mud creeps into the edges)
			}
			float m = mk * (1.0 - grass);
			vec3 dry = base * mix(1.0, dg.r * 2.0, 0.85 * (1.0 - grass));
			dry = mix(dry, grass_grain(p, dry), grass);   // (Dec 9, job 2: blades on the trail's grass edges)
			// (Mud roads are already mud-coloured: only a little darker.)
			vec3 mud = base * (style == 16 ? mix(vec3(1.35, 1.22, 1.08), vec3(1.0, 0.92, 0.84), g_wet) : vec3(0.46, 0.37, 0.29)) * mix(1.0, mg.r * 2.0, 0.9);
			mud = mix(mud, vec3(dot(mud, vec3(0.333))), 0.15);   // (wet mud: browner, less orange)
			vec3 col = mix(dry, mud, m);
			col = mix(col, col * 0.72, grass * g_wet);   // (wet grass: darker, no shine)
			float level = style == 16 ? mix(0.12, 0.2, g_wet) : 0.2;   // (drier mud roads: smaller puddles)
			float pud = (1.0 - smoothstep(level - 0.05, level + 0.02, mg.g)) * spots * step(0.5, m) * (is_bank ? 0.0 : 1.0);
			ALBEDO = mix(col, mud * 0.4, pud);
			ROUGHNESS = mix(mix(0.96, 0.9, m), shiny, pud);
			SPECULAR = mix(mix(0.3, 0.25, m), 0.6, pud);
			NORMAL_MAP = mix(mix(texture(g_ground_dirt_nrm, ud).rgb, mn, m), vec3(0.5, 0.5, 1.0), pud);
			NORMAL_MAP_DEPTH = mix(0.8, 1.3, m) * g_ground_depth;
		}
	}
	// (Dec 8, Rauel's rain-fix answers Q9-Q16) Each surface wets its own way:
	// indoor floors, water and snow stay as they are; dirt, gravel, trails
	// and mud go a darker, richer brown with a dull damp sheen (no shine);
	// sand goes darker and damp; wood darker with a soft sheen; asphalt,
	// concrete, stone and metal keep the shiny wet look.
	if (g_wet > 0.0) {
		bool wet_dry = style == 10 || style == 11 || style == 12 || style == 17 || style == 18
			|| style == 22 || style == 23 || style == 26 || style == 27 || style == 28
			|| style == 35 || style == 2 || (style >= 30 && style <= 32);
		bool wet_mud = style == 4 || style == 5 || style == 7 || style == 9 || style == 16;
		bool wet_sand = style == 14 || style == 15 || style == 19 || style == 20;
		bool wet_wood = style == 1 || style == 3;
		if (wet_dry) {
		} else if (wet_mud) {
			if (!ground_done) {
				ALBEDO = mix(ALBEDO, ALBEDO * vec3(0.62, 0.5, 0.4), g_wet);
				ROUGHNESS = mix(ROUGHNESS, 0.62, g_wet);
				SPECULAR = mix(0.5, 0.32, g_wet);
			}
		} else if (wet_sand) {
			ALBEDO *= mix(1.0, 0.66, g_wet);
			ROUGHNESS = mix(ROUGHNESS, 0.85, g_wet);
		} else if (wet_wood) {
			ALBEDO *= mix(1.0, 0.7, g_wet);
			ROUGHNESS = mix(ROUGHNESS, 0.45, g_wet);
			SPECULAR = mix(0.5, 0.55, g_wet);
		} else {
			ALBEDO *= mix(1.0, 0.6, g_wet);
			ROUGHNESS = mix(ROUGHNESS, 0.16, g_wet);
			SPECULAR = mix(0.5, 0.85, g_wet);
		}
	}
	// (Q27/Q29/Q30) Mud (rain) or dust (dry) spilling over from a dirt
	// stretch next to this one, fading over about a car length.
	if (spill_count > 0 && !ground_done) {
		float sp = 0.0;
		for (int i = 0; i < 8; i++) {
			if (i >= spill_count) break;
			sp = max(sp, 1.0 - smoothstep(0.0, 2.0, abs(d - spill_at[i])));
		}
		vec2 p = vec2(x, d);
		sp *= smoothstep(0.25, 0.65, noise2(p * 0.9) * 0.6 + noise2(p * 2.7) * 0.4 + sp * 0.35);
		vec3 smear = mix(dirt_light * 0.95, dirt * 0.45, g_wet);
		ALBEDO = mix(ALBEDO, smear, sp * mix(0.45, 0.85, g_wet));
		ROUGHNESS = mix(ROUGHNESS, 0.92, sp);
		SPECULAR = mix(SPECULAR, 0.3, sp);
	}
}
