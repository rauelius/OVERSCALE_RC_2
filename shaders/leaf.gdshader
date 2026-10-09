shader_type spatial;
// A big leaf (Zen Leaf): UV.x across the blade (0.5 = the midrib), UV.y
// along it. Light yellow-green with darker edges, a pale midrib and side
// veins sweeping out towards the tip, a little mottling and sheen.
// Optional glow along the veins (the cave).
render_mode cull_disabled;
uniform vec3 base : source_color = vec3(0.34, 0.6, 0.18);
uniform vec3 dark : source_color = vec3(0.14, 0.36, 0.09);
uniform vec3 vein : source_color = vec3(0.74, 0.9, 0.48);
uniform float veins = 9.0;
uniform float glow = 0.0;
uniform vec3 glow_col : source_color = vec3(0.45, 1.0, 0.3);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float u = abs(UV.x - 0.5) * 2.0;
	float v = UV.y;
	float mid = 1.0 - smoothstep(0.012, 0.045, u);
	float s = fract(v * veins - u * 1.4);
	float side = (1.0 - smoothstep(0.0, 0.05, abs(s - 0.5))) * smoothstep(0.04, 0.12, u) * (1.0 - smoothstep(0.8, 0.98, u));
	float n = noise(UV * vec2(14.0, 40.0)) * 0.6 + noise(UV * vec2(40.0, 110.0)) * 0.4;
	vec3 col = mix(base, dark, clamp(smoothstep(0.45, 1.0, u) * 0.75 + (n - 0.5) * 0.25, 0.0, 1.0));
	// between the veins the blade puffs up a touch lighter
	col = mix(col, base * 1.15, (1.0 - abs(s - 0.5) * 2.0) * 0.15);
	col = mix(col, vein, max(mid, side * 0.7));
	ALBEDO = col;
	ROUGHNESS = 0.5;
	SPECULAR = 0.45;
	EMISSION = glow_col * glow * (max(mid, side) * 0.9 + 0.15);
}
