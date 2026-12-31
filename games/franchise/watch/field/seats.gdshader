shader_type spatial;
// A row of folding seats seen as one long strip: backs with a gap between them.
render_mode cull_disabled;
uniform vec3 color : source_color = vec3(0.03, 0.12, 0.10);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
void fragment() {
	float x = UV.x / 0.52;
	float w = fwidth(x);
	float gap = smoothstep(0.43, 0.47 + w, abs(fract(x) - 0.5)) * smoothstep(0.8, 0.2, w);
	float top = smoothstep(0.42, 0.5, abs(fract(x) - 0.5) + UV.y * 0.10 - 0.06);
	ALBEDO = color * mix(1.0, 0.16, gap) * mix(0.75, 1.2, texture(grain, UV * 0.11).r) * mix(0.55, 1.1, UV.y);
	ROUGHNESS = 0.45;
	SPECULAR = 0.4;
}
