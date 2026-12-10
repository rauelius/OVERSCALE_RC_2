shader_type spatial;
// Hubbard Park ground: park grass low down, sand at the lake shore, rock on
// steep slopes and up high, dark ash near the volcano. World-space so the
// big terrain mesh needs no UV layout.

uniform vec2 volcano = vec2(0.0, 0.0);
uniform vec3 lake = vec3(0.0, 0.0, 0.0);   // centre x, z and radius
uniform vec4 gravel_zone = vec4(0.0);      // x0, z0, x1, z1: bare quarry ground
uniform float sea_level = -999.0;            // coastal tracks: sand at the waterline
uniform vec4 dune_zone = vec4(0.0);         // x0, z0, x1, z1: sand dunes
uniform vec4 marsh_zone = vec4(0.0);        // x0, z0, x1, z1: salt marsh
uniform vec3 marsh : source_color = vec3(0.36, 0.38, 0.2);
uniform vec3 gravel : source_color = vec3(0.42, 0.39, 0.35);
uniform vec3 grass_a : source_color = vec3(0.30, 0.52, 0.18);
uniform vec3 grass_b : source_color = vec3(0.22, 0.40, 0.13);
uniform vec3 sand : source_color = vec3(0.78, 0.70, 0.50);
uniform vec3 rock_a : source_color = vec3(0.47, 0.44, 0.40);
uniform vec3 rock_b : source_color = vec3(0.33, 0.31, 0.29);
uniform vec3 ash : source_color = vec3(0.16, 0.13, 0.12);
uniform vec3 lava_glow : source_color = vec3(1.0, 0.35, 0.05);
// (Dec 9, Rauel's textures job 2, Q10/Q35) Cobble areas (x0, z0, x1, z1;
// zero = none), set by scripts/surface_dress.gd: Poly Haven's Cobblestone
// Floor 001, toy-chunky, on flat ground only.
uniform vec4 cobble_a = vec4(0.0);
uniform vec4 cobble_b = vec4(0.0);
global uniform sampler2D g_cobble_mat : filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_cobble_nrm : filter_linear_mipmap, repeat_enable;
global uniform float g_wall_on;

// Ground detail (Poly Haven, CC0): grey grain centred on 50%, multiplied in
// x2 so the colours stay the game's. Project-wide (project.godot
// shader_globals), so every track's terrain picks them up.
global uniform sampler2D g_det_stone : hint_default_white, filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_det_sand : hint_default_white, filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_det_snow : hint_default_white, filter_linear_mipmap, repeat_enable;
// (Dec 8, Rauel's quick-job answers Q5-Q13) The swamp mud strip beside the
// roads, where MudField's mud is (Jeremy Swamp, Dudleytown, Captain Kidd):
// a top-down mask MudField paints from the roads (mud_rect: x0, z0, size x,
// size z). Off everywhere else, and on Entry Phone (Q35).
uniform bool mud_on = false;
uniform sampler2D mud_mask : filter_linear, repeat_disable;
uniform vec4 mud_rect = vec4(0.0, 0.0, 1.0, 1.0);

varying vec3 world_pos;
varying vec3 world_n;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

#include "res://shaders/ground_mud.gdshaderinc"
#include "res://shaders/ground_grass.gdshaderinc"

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = world_pos.xz;
	float h = world_pos.y;
	// (Smooth noise only: the old per-cell hash read as blocky squares up close.)
	float n = noise2(p * 0.03) * 0.6 + noise2(p * 0.25) * 0.3 + noise2(p * 1.7) * 0.1;
	vec3 grass = mix(grass_b, grass_a, n);
	vec3 rock = mix(rock_b, rock_a, noise2(p * 0.12 + vec2(h * 0.1)) * 0.8 + noise2(p * 1.3) * 0.2);
	float rd = texture(g_det_stone, p / 3.5).r * 0.7 + texture(g_det_stone, p / 13.0 + 0.3).r * 0.3;
	rock *= mix(1.0, rd * 2.0, 0.75);
	// Snowy ground (Powder Ridge sets near-white grass colours): snow grain.
	float snowy = smoothstep(0.6, 0.75, dot(grass_a, vec3(0.3333)));
	float sd = texture(g_det_snow, p / 4.5).r * 0.7 + texture(g_det_snow, p / 17.0 + 0.6).r * 0.3;
	grass *= mix(1.0, sd * 2.0, 0.45 * snowy);
	// (Dec 9, job 2) Blades on the grass; none on snow (Q31).
	grass = mix(grass_grain(p, grass), grass, snowy);
	float slope = 1.0 - clamp(world_n.y, 0.0, 1.0);
	// More rock the higher and steeper it gets.
	float rocky = smoothstep(0.28, 0.5, slope + n * 0.12) ;
	rocky = max(rocky, smoothstep(70.0, 100.0, h + n * 12.0) * 0.75);
	vec3 col = mix(grass, rock, rocky);
	float gw = (1.0 - rocky) * (1.0 - snowy);   // (how much of this spot is grass, for the blades' bump)
	float sdd = texture(g_det_sand, p / 3.4).r * 0.7 + texture(g_det_sand, p / 12.0 + 0.2).r * 0.3;
	vec3 sand_t = sand * mix(1.0, sdd * 2.0, 0.6);
	// Lake shore sand.
	float ld = distance(p, lake.xy);
	float near_lake = 1.0 - smoothstep(lake.z - 10.0, lake.z + 6.0, ld + n * 6.0);
	float shore = (1.0 - smoothstep(1.0, 3.5, h + n * 0.8)) * near_lake;
	col = mix(col, sand_t, shore);
	gw *= 1.0 - shore;
	// The sea shore: sand just above the water, dark wet sand below it.
	if (sea_level > -900.0) {
		float beach = 1.0 - smoothstep(sea_level + 0.55, sea_level + 1.05, h + n * 0.3);
		col = mix(col, sand_t, beach);
		gw *= 1.0 - beach;
		col = mix(col, sand_t * 0.62, 1.0 - smoothstep(sea_level - 0.4, sea_level + 0.15, h));
	}
	if (dune_zone.z > dune_zone.x) {
		vec2 lo = dune_zone.xy;
		vec2 hi = dune_zone.zw;
		float inx = smoothstep(lo.x - 10.0, lo.x + 10.0, p.x) * (1.0 - smoothstep(hi.x - 10.0, hi.x + 10.0, p.x));
		float inz = smoothstep(lo.y - 10.0, lo.y + 10.0, p.y) * (1.0 - smoothstep(hi.y - 10.0, hi.y + 10.0, p.y));
		float tuft = smoothstep(0.55, 0.75, noise2(p * 0.18));
		col = mix(col, mix(sand_t * (0.95 + 0.1 * n), grass_b * 1.1, tuft * 0.6), inx * inz);
		gw *= 1.0 - inx * inz;
	}
	if (marsh_zone.z > marsh_zone.x) {
		vec2 lo = marsh_zone.xy;
		vec2 hi = marsh_zone.zw;
		float inx = smoothstep(lo.x - 14.0, lo.x + 6.0, p.x) * (1.0 - smoothstep(hi.x - 6.0, hi.x + 14.0, p.x));
		float inz = smoothstep(lo.y - 14.0, lo.y + 6.0, p.y) * (1.0 - smoothstep(hi.y - 6.0, hi.y + 14.0, p.y));
		vec3 m = mix(marsh * 0.8, marsh * 1.15, n);
		m = mix(m, vec3(0.2, 0.16, 0.1), 1.0 - smoothstep(-0.6, 0.1, h));
		col = mix(col, m, inx * inz);
		gw *= 1.0 - inx * inz;
	}
	// Bare gravel and rock in the quarry.
	if (gravel_zone.z > gravel_zone.x) {
		vec2 lo = gravel_zone.xy;
		vec2 hi = gravel_zone.zw;
		float inx = smoothstep(lo.x - 12.0, lo.x + 4.0, p.x) * (1.0 - smoothstep(hi.x - 4.0, hi.x + 12.0, p.x));
		float inz = smoothstep(lo.y - 12.0, lo.y + 4.0, p.y) * (1.0 - smoothstep(hi.y - 4.0, hi.y + 12.0, p.y));
		vec3 g = gravel * (0.8 + 0.35 * n);
		col = mix(col, mix(g, rock, rocky), inx * inz);
		gw *= 1.0 - inx * inz;
	}
	// Volcano ash and glowing cracks.
	float vd = distance(p, volcano);
	float burnt = 1.0 - smoothstep(55.0, 120.0, vd + n * 20.0);
	col = mix(col, ash, burnt);
	gw *= 1.0 - burnt;
	float crack = smoothstep(0.93, 1.0, noise2(p * 0.35)) * (1.0 - smoothstep(20.0, 70.0, vd));
	float rough = mix(0.95, 0.85, rocky);
	float spec = 0.15;
	float cb = 0.0;
	if (g_wall_on > 0.5 && (cobble_a.z > cobble_a.x || cobble_b.z > cobble_b.x)) {
		float wob = (noise2(p * 0.4) - 0.5) * 2.0;
		for (int i = 0; i < 2; i++) {
			vec4 r = i == 0 ? cobble_a : cobble_b;
			if (r.z > r.x) {
				float inx = smoothstep(r.x - 1.5, r.x + 1.5, p.x + wob) * (1.0 - smoothstep(r.z - 1.5, r.z + 1.5, p.x + wob));
				float inz = smoothstep(r.y - 1.5, r.y + 1.5, p.y + wob) * (1.0 - smoothstep(r.w - 1.5, r.w + 1.5, p.y + wob));
				cb = max(cb, inx * inz);
			}
		}
		cb *= smoothstep(0.85, 0.95, world_n.y);
		if (cb > 0.001) {
			vec2 cu = p / 4.5;
			vec4 cm = texture(g_cobble_mat, cu);
			vec3 cc = vec3(0.52, 0.49, 0.45) * (0.9 + 0.2 * n) * mix(1.0, cm.r * 2.0, 0.9);
			col = mix(col, cc, cb);
			rough = mix(rough, cm.b, cb);
			gw *= 1.0 - cb;
			if (g_ground_depth > 0.0) {
				vec3 cn = texture(g_cobble_nrm, cu).rgb * 2.0 - 1.0;
				vec3 off = (vec3(1.0, 0.0, 0.0) * cn.x - vec3(0.0, 0.0, 1.0) * cn.y) * 1.2 * cb * g_ground_depth;
				NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(off, 0.0)).xyz);
			}
		}
	}
	if (mud_on) {
		vec2 mu = (p - mud_rect.xy) / mud_rect.zw;
		float mk = texture(mud_mask, mu).r;
		// (Q34) A soft, wavy edge where it meets the plain ground.
		float amt = smoothstep(0.35, 0.65, mk + (noise2(p * 0.3) - 0.5) * 0.45 + (noise2(p * 1.1) - 0.5) * 0.15) * (1.0 - rocky);
		// (Q33) The ground's own colour, browner and darker.
		vec3 base = mix(col, vec3(0.3, 0.22, 0.13), 0.4) * 0.8;
		vec3 nv = NORMAL;
		ground_mud(p, base, amt, VIEW_MATRIX, col, rough, spec, nv);
		NORMAL = nv;
		gw *= 1.0 - amt;   // (the mud stays on top, Q32)
	}
	vec3 gn = NORMAL;
	grass_bump(p, gw, VIEW_MATRIX, gn);
	NORMAL = gn;
	ALBEDO = col;
	EMISSION = lava_glow * crack * 1.5;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
