shader_type spatial;
render_mode cull_disabled;
// A glove. Vertex color: shade, lace, binding, palm leather.
uniform vec3 leather : source_color = vec3(0.6, 0.33, 0.16);
uniform vec3 palm : source_color = vec3(0.5, 0.25, 0.12);
uniform vec3 lace : source_color = vec3(0.75, 0.55, 0.32);
uniform vec3 edge : source_color = vec3(0.1, 0.08, 0.07);
uniform sampler2D grain : hint_normal, repeat_enable;

void fragment() {
	vec3 color = mix(leather, palm, COLOR.a);
	color = mix(mix(color, lace, COLOR.g), edge, COLOR.b);
	ALBEDO = color * COLOR.r;
	ROUGHNESS = mix(0.50, 0.66, max(COLOR.a, COLOR.g));
	SPECULAR = 0.42;
	NORMAL_MAP = texture(grain, UV).rgb;
	NORMAL_MAP_DEPTH = 0.55 * (1.0 - COLOR.g);
	if (!FRONT_FACING) {
		ALBEDO *= 0.5;
	}
}
