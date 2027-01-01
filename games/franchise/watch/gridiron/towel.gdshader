shader_type spatial;
// A hand towel in the belt. lift says how far the thigh under it stands out from where it is tucked in, in metres: it goes over that
// edge and lies on it.
render_mode cull_disabled;

uniform vec3 color : source_color = vec3(0.89, 0.88, 0.85);
instance uniform float lift = 0.0;

void vertex() {
	float down = -VERTEX.y / 0.255;
	VERTEX.z += lift * (smoothstep(0.0, 0.42, down) - 0.45 * smoothstep(0.5, 1.0, down));
	VERTEX.y += abs(lift) * 0.5 * smoothstep(0.0, 0.42, down);
}

void fragment() {
	ALBEDO = color * COLOR.rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
