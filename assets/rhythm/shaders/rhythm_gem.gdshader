shader_type spatial;
render_mode unshaded;
// Music Mode notes and fret buttons, drawn as little toy wheels: a treaded
// tyre, a coloured hub with five spokes and a chrome centre cap. Made for a
// CylinderMesh (top face up). Unshaded with its own simple shading, so the
// lane colours read the same on every PC (Oct 16: lit, they washed out).
//
// mode 0 = notes in a MultiMesh: INSTANCE_CUSTOM.x = lane (0-4),
//          .y = state (0 normal, 1 boost note, 2 missed).
// mode 1 = a fret button: `lane`, and `lit` (0..1) while it's pressed.

uniform int mode = 0;
uniform vec3 lane_colors[5] : source_color;
uniform int lane = 0;
uniform float lit = 0.0;
uniform float radius = 0.36;
uniform float time = 0.0;
uniform vec3 boost_color : source_color = vec3(0.45, 0.9, 1.0);

varying vec3 lp;
varying vec3 ln;
varying float v_lane;
varying float v_state;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	if (mode == 0) {
		v_lane = INSTANCE_CUSTOM.x;
		v_state = INSTANCE_CUSTOM.y;
	} else {
		v_lane = float(lane);
		v_state = 0.0;
	}
}

void fragment() {
	int li = clamp(int(v_lane + 0.5), 0, 4);
	vec3 c = lane_colors[li];
	float r = length(lp.xz) / radius;
	float a = atan(lp.z, lp.x);
	float tread = step(0.5, fract(a * 16.0 / TAU));
	vec3 rubber = mix(vec3(0.05), vec3(0.11), tread);
	vec3 col = rubber;
	bool boost = v_state > 0.5 && v_state < 1.5;
	bool missed = v_state > 1.5;
	if (boost) {
		c = mix(vec3(0.85, 0.93, 1.0), boost_color, 0.35 + 0.15 * sin(time * 10.0));
	}
	if (ln.y > 0.5) {
		if (mode == 0) {
			if (r < 0.26) {
				col = vec3(0.92);                                 // chrome cap
			} else if (r < 0.70) {
				float spoke = smoothstep(0.06, 0.0, abs(fract(a * 5.0 / TAU + 0.25) - 0.5) - 0.38);
				col = mix(c, c * 0.5, spoke);
				col *= 0.85 + 0.25 * (1.0 - r);                   // a little rounder
			} else if (r < 0.80) {
				col = mix(c, vec3(1.0), 0.45);                    // bright rim edge
			}
		} else {
			if (r < 0.62) {
				col = mix(c * 0.18, c, lit);                      // the centre lights when held
			} else if (r < 0.84) {
				col = c * (0.8 + 0.2 * lit);                      // coloured rim
			}
		}
	} else {
		col *= 0.8;                                               // the tyre's side
	}
	if (missed) {
		float g = dot(col, vec3(0.3, 0.59, 0.11));
		col = vec3(g * 0.35);
	}
	ALBEDO = col;
}
