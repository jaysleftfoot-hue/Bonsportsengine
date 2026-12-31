shader_type spatial;
render_mode cull_disabled;
// Helmets, pads and masks. Vertex color: shade, second color, dark, how hard it is. Second and dark together are steel.
uniform vec3 main : source_color = vec3(0.1, 0.2, 0.5);
uniform vec3 second : source_color = vec3(0.8, 0.1, 0.1);
uniform vec3 dark : source_color = vec3(0.025, 0.026, 0.03);
uniform vec3 steel : source_color = vec3(0.62, 0.64, 0.66);
uniform float metal = 1.0;
uniform sampler2D grain : hint_normal, repeat_enable;

void fragment() {
	float bare = min(COLOR.g, COLOR.b);
	vec3 color = mix(mix(main, second, COLOR.g), dark, COLOR.b);
	color = mix(color, steel, bare);
	ALBEDO = color * COLOR.r * (FRONT_FACING ? 1.0 : 0.5);
	ROUGHNESS = mix(mix(0.86, 0.24, COLOR.a), 0.34, bare);
	METALLIC = bare * metal * 0.7;
	SPECULAR = mix(0.28, 0.5, COLOR.a);
	NORMAL_MAP = texture(grain, UV * 1.6).rgb;
	NORMAL_MAP_DEPTH = 0.45 * (1.0 - smoothstep(0.1, 0.6, COLOR.a)) * (1.0 - bare);
}
