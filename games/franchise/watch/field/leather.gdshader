shader_type spatial;
render_mode cull_disabled;
// A glove. Vertex color: shade, lace, binding, palm leather. Lace and binding both 1: the maker's label on the strap.
uniform vec3 leather : source_color = vec3(0.6, 0.33, 0.16);
uniform vec3 palm : source_color = vec3(0.5, 0.25, 0.12);
uniform vec3 lace : source_color = vec3(0.75, 0.55, 0.32);
uniform vec3 edge : source_color = vec3(0.1, 0.08, 0.07);
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
// The makers of GloveStyle, one above the other: what is on the strap, and what is pressed into the palm.
uniform sampler2D label : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D stamp : filter_linear_mipmap_anisotropic;
uniform float maker = 0.0;
varying vec3 at;
varying flat float mirrored;

void vertex() {
	at = VERTEX;
	mirrored = step(determinant(mat3(MODEL_MATRIX)), 0.0);
}

// Soft, uneven tanning.
float blot(vec3 p) {
	return sin(p.x * 61.0 + 2.0 * sin(p.y * 43.0)) * sin(p.y * 57.0 + 1.7 * sin(p.z * 51.0 + p.x * 30.0));
}

void fragment() {
	float lace_here = smoothstep(0.3, 0.7, COLOR.g), edge_here = smoothstep(0.3, 0.7, COLOR.b), tag = lace_here * edge_here;
	float hide = (1.0 - lace_here) * (1.0 - edge_here);
	vec3 color = mix(leather, palm, COLOR.a);
	// Worn where the ball has been: a little darker and smoother there.
	float worn = smoothstep(0.075, 0.02, distance(at.xy, vec2(-0.008, 0.135))) * COLOR.a;
	color *= 1.0 + 0.10 * blot(at) * hide - 0.16 * worn;
	vec2 mark = (at.xy - vec2(0.022, 0.066)) / vec2(0.062, 0.031) + 0.5;
	if (COLOR.a > 0.5 && at.z > 0.0 && mark.x > 0.0 && mark.x < 1.0 && mark.y > 0.0 && mark.y < 1.0) {
		color *= 1.0 - 0.52 * texture(stamp, vec2(mix(mark.x, 1.0 - mark.x, mirrored), (1.0 - mark.y + maker) / 6.0)).r;
	}
	color = mix(mix(color, lace, lace_here), edge, edge_here);
	color *= COLOR.r;
	if (tag > 0.5) {
		color = texture(label, vec2(mix(1.0 - UV.x, UV.x, mirrored), (UV.y + maker) / 6.0)).rgb * mix(0.7, 1.0, COLOR.r);
	}
	ALBEDO = color;
	ROUGHNESS = mix(mix(0.47, 0.60, COLOR.a) - 0.08 * worn + 0.06 * blot(at.zxy * 1.7), 0.62, max(lace_here, tag));
	SPECULAR = 0.46;
	AO = mix(1.0, COLOR.r, 0.6);
	NORMAL_MAP = texture(grain, UV * 1.6).rgb;
	NORMAL_MAP_DEPTH = 0.50 * hide;
	if (!FRONT_FACING) {
		ALBEDO *= 0.5;
	}
}
