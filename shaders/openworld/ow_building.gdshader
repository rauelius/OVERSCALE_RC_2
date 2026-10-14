shader_type spatial;
// The open world's placeholder town blocks (tools/openworld/build_town.gd):
// one unit box per block, stretched by its instance transform, coloured per
// instance. Drawn as a building: rows of windows a storey apart (3 m at 1/18),
// shop windows on the ground floor, a cornice band and a darker flat roof.
// The bottom BURY units of each block are underground.

const float BURY = 1.5;
const float STOREY = 1.27;
const float BAY = 1.15;

varying vec3 lp;      // position on the block (units from its centre)
varying vec3 sz;      // the block's size (units)
varying vec3 ln;      // the face's normal on the unit box

void vertex() {
	sz = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * sz;
	ln = NORMAL;
}

void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec3 col = base;
	float rough = 0.9;
	float metal = 0.0;
	float top = sz.y * 0.5 - lp.y;           // down from the roof line
	if (ln.y > 0.5) {
		// The roof: tar inside a parapet the colour of the walls.
		float edge = min(sz.x * 0.5 - abs(lp.x), sz.z * 0.5 - abs(lp.z));
		col = edge < 0.22 ? base * 0.85 : vec3(0.09, 0.09, 0.1);
	} else if (ln.y > -0.5) {
		float u = abs(ln.x) > 0.5 ? lp.z : lp.x;
		float w = abs(ln.x) > 0.5 ? sz.z : sz.x;
		float y = lp.y + sz.y * 0.5 - BURY;  // up from the ground
		// Bays centred on the face, so the windows sit evenly.
		float bays = max(floor(w / BAY), 1.0);
		float fx = fract((u / w + 0.5) * bays);
		float edge_u = w * 0.5 - abs(u);
		if (top < 0.28) {
			col = base * 0.72;                    // cornice
		} else if (y < STOREY) {
			// Ground floor: wide shop windows and a dark base course.
			bool shop = fx > 0.1 && fx < 0.9 && y > 0.22 && y < STOREY * 0.8 && edge_u > 0.25;
			if (y < 0.12) {
				col = base * 0.45;
			} else if (shop) {
				col = vec3(0.06, 0.08, 0.1);
				rough = 0.15;
				metal = 0.4;
			}
		} else {
			float fy = fract(y / STOREY);
			bool win = fx > 0.24 && fx < 0.76 && fy > 0.28 && fy < 0.82 && edge_u > 0.25 && top > 0.45;
			if (fy < 0.06) {
				col = base * 0.82;                // floor band
			} else if (win) {
				// Glass: a dark blue-grey, a little lighter toward the top.
				col = mix(vec3(0.05, 0.07, 0.1), vec3(0.16, 0.2, 0.26), smoothstep(0.28, 0.82, fy));
				rough = 0.12;
				metal = 0.5;
			}
		}
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
}
