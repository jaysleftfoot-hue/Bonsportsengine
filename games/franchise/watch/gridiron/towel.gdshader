shader_type spatial;
// A hand towel in the belt.
render_mode cull_disabled;

uniform vec3 color : source_color = vec3(0.89, 0.88, 0.85);

void fragment() {
	ALBEDO = color * COLOR.rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
