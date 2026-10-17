shader_type spatial;
// Music Mode: the checkered strip where notes are hit.
uniform float cells_across = 26.0;
uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0, 0.5, 0.1);

void fragment() {
	vec2 cell = floor(vec2(UV.x * cells_across, UV.y * 2.0));
	float k = mod(cell.x + cell.y, 2.0);
	vec3 c = mix(vec3(0.06), vec3(0.92), k);
	ALBEDO = c;
	ROUGHNESS = 0.5;
	EMISSION = c * 0.25 + flash_color * flash;
}
