shader_type spatial;
// A screen of small lights. Up close every light is a dot, from the seats it is a smooth picture.

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 lights = vec2(640.0, 320.0);
uniform float power = 1.5;
// Pictures a second, for words that run around a ribbon.
uniform float runs = 0.0;

void fragment() {
	vec2 at = UV * lights;
	float size = max(fwidth(at.x), fwidth(at.y));
	float near = clamp(1.3 - size * 2.2, 0.0, 1.0);
	vec2 middle = (floor(at) + 0.5) / lights;
	vec2 slide = vec2(TIME * runs, 0.0);
	vec3 color = texture(picture, mix(UV, middle, near) + slide).rgb;
	float light = 1.0 - smoothstep(0.26, 0.48, length(fract(at) - 0.5));
	// Seen from the side a screen is a little darker.
	float facing = mix(0.55, 1.0, clamp(dot(NORMAL, VIEW) * 1.6, 0.0, 1.0));
	ALBEDO = vec3(0.008);
	ROUGHNESS = 0.35;
	SPECULAR = 0.25;
	EMISSION = color * mix(1.0, light * 2.1, near) * power * facing;
}
