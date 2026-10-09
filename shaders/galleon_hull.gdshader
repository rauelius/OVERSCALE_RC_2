shader_type spatial;
render_mode cull_disabled;
// The galleon's hull (Captain Kidd's concept): brown planks running along
// the ship, a gold rail along the top, a gold stripe, a row of gun ports
// framed in gold, dark wet wood at the waterline. In the mesh's own space:
// x along the ship, y up (0 = the waterline), so it works tilted too.

uniform vec3 wood_a : source_color = vec3(0.42, 0.26, 0.14);
uniform vec3 wood_b : source_color = vec3(0.3, 0.18, 0.1);
uniform vec3 gold : source_color = vec3(0.95, 0.72, 0.28);
uniform float rail_y = 11.5;       // top of the hull
uniform float stripe_y = 7.2;
uniform float port_y = 4.6;        // centre of the gun ports
uniform float port_step = 8.0;
uniform float port_x0 = -9999.0;   // gun ports only between these
uniform float port_x1 = 9999.0;
uniform float plank = 0.55;

varying vec3 lpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float row = floor(lpos.y / plank);
	float seg = floor((lpos.x + hash(vec2(row, 3.0)) * 6.0) / 6.0);
	float shade = hash(vec2(row, seg));
	vec3 col = mix(wood_b, wood_a, 0.35 + shade * 0.65);
	float line = smoothstep(0.0, 0.05, fract(lpos.y / plank)) * smoothstep(0.0, 0.03, fract((lpos.x + hash(vec2(row, 3.0)) * 6.0) / 6.0));
	col *= mix(0.55, 1.0, line);
	float metal = 0.0;
	// gold rail and stripe
	float g = step(rail_y - 0.45, lpos.y) + (step(stripe_y - 0.22, lpos.y) - step(stripe_y + 0.22, lpos.y));
	// gun ports
	float px = mod(lpos.x + port_step * 0.5, port_step) - port_step * 0.5;
	float inside = step(abs(px), 0.8) * step(abs(lpos.y - port_y), 0.7) * step(port_x0, lpos.x) * step(lpos.x, port_x1);
	float frame = step(abs(px), 1.05) * step(abs(lpos.y - port_y), 0.95) * step(port_x0, lpos.x) * step(lpos.x, port_x1) - inside;
	g = clamp(g + frame, 0.0, 1.0);
	col = mix(col, gold, g);
	metal = g * 0.8;
	col = mix(col, vec3(0.03, 0.025, 0.02), inside);
	// wet at the waterline
	col *= mix(0.45, 1.0, smoothstep(0.0, 1.5, lpos.y));
	ALBEDO = col;
	METALLIC = metal;
	ROUGHNESS = mix(0.8, 0.35, g);
}
