shader_type spatial;
// Landscaping blocks (Backyard Canyon's concept, Oct 8): big sandstone
// blocks in staggered courses with dark joints, each block its own shade,
// a little weathering. World-space, so it works on any shape (road sides,
// pillars, walls) without UVs.

uniform vec3 stone_a : source_color = vec3(0.78, 0.66, 0.5);
uniform vec3 stone_b : source_color = vec3(0.62, 0.53, 0.42);
uniform vec3 joint : source_color = vec3(0.3, 0.26, 0.22);
uniform vec2 block = vec2(7.0, 3.2);     // block length, course height
uniform float joint_w = 0.18;
// (Dec 8, Rauel's Dudleytown pass) An optional photo of real stone laid under
// the blocks: its light and dark relief (tinted by the block colours, so the
// track's palette stays) plus a bump worked out from it. photo_mix = 0 (the
// default) leaves every other track exactly as it was.
uniform sampler2D photo : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float photo_mix : hint_range(0.0, 1.0) = 0.0;
uniform float photo_tile = 2.2;     // world units one photo repeat covers (small = fine, toy-scale grain)
uniform float photo_bump = 0.0;     // 0 = no relief (phones)
uniform float photo_mean = 0.53;    // the photo's average light, so the stone keeps its brightness

varying vec3 wpos;
varying vec3 wnrm;

global uniform float g_ground_depth;
#include "res://shaders/wall_grain.gdshaderinc"

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec4 courses(vec2 p) {
	float row = floor(p.y / block.y);
	float x = p.x / block.x + (mod(row, 2.0) * 0.5);
	float col = floor(x);
	vec2 f = vec2(fract(x) * block.x, fract(p.y / block.y) * block.y);
	float edge = min(min(f.x, block.x - f.x), min(f.y, block.y - f.y));
	return vec4(col, row, edge, 0.0);
}

void fragment() {
	vec3 n = abs(wnrm);
	vec2 p;
	vec3 t1;
	vec3 t2;
	if (n.y > 0.7) {
		p = wpos.xz;                       // tops: a paving grid
		t1 = vec3(1.0, 0.0, 0.0);
		t2 = vec3(0.0, 0.0, 1.0);
	} else if (n.x > n.z) {
		p = vec2(wpos.z, wpos.y);
		t1 = vec3(0.0, 0.0, 1.0);
		t2 = vec3(0.0, 1.0, 0.0);
	} else {
		p = vec2(wpos.x, wpos.y);
		t1 = vec3(1.0, 0.0, 0.0);
		t2 = vec3(0.0, 1.0, 0.0);
	}
	vec4 c = courses(p);
	float shade = hash2(c.xy + 3.7);
	vec3 col = mix(stone_a, stone_b, shade);
	// Weathering and a soft bevel toward each joint.
	float w = vnoise(p * 0.9) * 0.6 + vnoise(p * 3.1) * 0.4;
	col *= 0.86 + 0.22 * w;
	float bevel = smoothstep(0.0, 0.6, c.z);
	col *= mix(0.72, 1.0, bevel);
	float j = 1.0 - smoothstep(joint_w * 0.5, joint_w, c.z);
	if (photo_mix > 0.0) {
		vec2 pu = p / photo_tile;
		vec3 ph = texture(photo, pu).rgb;
		float lum = dot(ph, vec3(0.299, 0.587, 0.114));
		// (Dec 8, Ultra pass: the cellar walls, a metre from the car, showed the photo's
		// texels as a rough speckle.) Close up, less of the photo's grain and a softer,
		// blurrier relief; from a few metres off it is exactly as before.
		float soft = smoothstep(1.0, 7.0, -VERTEX.z);
		col *= mix(1.0, lum / photo_mean, photo_mix * mix(0.6, 1.0, soft));
		if (photo_bump > 0.0) {
			// Bump from the photo's light and dark (no normal map needed).
			float hgt = dot(textureLod(photo, pu, mix(2.6, 1.5, soft)).rgb, vec3(0.299, 0.587, 0.114)) * (1.0 - j);
			vec3 dpx = dFdx(VERTEX);
			vec3 dpy = dFdy(VERTEX);
			vec3 r1 = cross(dpy, NORMAL);
			vec3 r2 = cross(NORMAL, dpx);
			float det = dot(dpx, r1);
			vec3 grad = sign(det) * (dFdx(hgt) * r1 + dFdy(hgt) * r2);
			NORMAL = normalize(abs(det) * NORMAL - photo_bump * mix(0.35, 1.0, soft) * grad);
		}
	}
	// (Dec 9, job 2) Real stone on each block (not in the joints).
	float rough = 0.92;
	vec3 nv = NORMAL;
	wall_grain(p, t1, t2, 2.4, 0.0, VIEW_MATRIX, col, rough, nv);
	NORMAL = mix(NORMAL, nv, 1.0 - j);
	ALBEDO = mix(col, joint, j);
	ROUGHNESS = rough;
}
