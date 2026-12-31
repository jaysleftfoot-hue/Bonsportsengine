shader_type spatial;
// Concrete, brick, padding and steel of the ballpark. The color comes with every corner; alpha picks the surface:
// 1 plain, 0.75 brick, 0.5 padding with seams, 0.25 lights that glow.
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float glow = 1.0;
varying vec3 world;
varying flat float kind;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	kind = COLOR.a;
}

void fragment() {
	vec2 spot = vec2(world.x + world.z, world.y + (world.x - world.z) * 0.3);
	float big = texture(grain, spot * 0.045).r;
	float fine = texture(grain, spot * 0.7).r;
	vec3 color = COLOR.rgb * mix(0.82, 1.16, big) * mix(0.92, 1.08, fine);
	float rough = 0.85;
	if (kind > 0.6 && kind < 0.9) {
		vec2 b = vec2(UV.x / 0.42, UV.y / 0.14);
		b.x += floor(b.y) * 0.5;
		vec2 w = fwidth(b);
		vec2 f = abs(fract(b) - 0.5);
		float mortar = max(smoothstep(0.46 - w.x, 0.48, f.x), smoothstep(0.40 - w.y, 0.45, f.y)) * smoothstep(0.35, 0.08, max(w.x, w.y));
		float luck = fract(sin(dot(floor(b), vec2(12.98, 78.23))) * 43758.5);
		color *= mix(0.72, 1.25, mix(0.5, luck, smoothstep(0.35, 0.08, max(w.x, w.y))));
		color = mix(color, vec3(0.42, 0.38, 0.34), mortar * 0.7);
	} else if (kind > 0.4 && kind < 0.6) {
		float seam = abs(fract(UV.x / 2.4) - 0.5) * 2.4;
		color *= 1.0 - 0.45 * smoothstep(0.03, 0.0, 1.2 - seam);
		rough = 0.55;
	} else if (kind < 0.4) {
		EMISSION = color * glow;
	}
	ALBEDO = color;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
