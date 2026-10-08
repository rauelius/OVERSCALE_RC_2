shader_type spatial;
// Meriden Square's floor: polished cream tiles with a scatter of coloured
// ones (coral, teal, mustard, blue), laid in world space so every floor slab
// lines up. From Rauel's level concept.
uniform float tile = 2.0;
uniform vec3 base : source_color = vec3(0.88, 0.82, 0.7);
uniform vec3 c1 : source_color = vec3(0.9, 0.48, 0.34);
uniform vec3 c2 : source_color = vec3(0.26, 0.62, 0.64);
uniform vec3 c3 : source_color = vec3(0.96, 0.76, 0.3);
uniform vec3 c4 : source_color = vec3(0.45, 0.62, 0.88);
uniform vec3 grout : source_color = vec3(0.62, 0.56, 0.48);
uniform float coloured = 0.3;
varying vec3 wp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz / tile;
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec3 col = base * (0.95 + 0.07 * hash(cell + 3.1));
	float pick = hash(cell * 1.7 + 0.3) / coloured;
	if (pick < 0.3) { col = c1; }
	else if (pick < 0.55) { col = c2; }
	else if (pick < 0.8) { col = c3; }
	else if (pick < 1.0) { col = c4; }
	// A soft cloud in the stone, and the grout.
	col *= 0.93 + 0.09 * hash(floor(p * 5.0));
	float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float aa = fwidth(p.x) * 1.5;
	float joint = 1.0 - smoothstep(0.02, 0.02 + aa + 0.01, e);
	ALBEDO = mix(col, grout, joint);
	ROUGHNESS = mix(0.14, 0.7, joint);
	SPECULAR = 0.65;
}
