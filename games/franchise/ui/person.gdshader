shader_type canvas_item;
// A cut-out picture in any team's colors. The tint picture says how much of the main (red) and second color (green) goes where.
uniform sampler2D tint : hint_default_transparent, filter_linear_mipmap;
uniform vec4 main : source_color;
uniform vec4 second : source_color;
uniform float fade = 0.0;
uniform float bright = 1.0;
vec3 flat_light(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }
vec3 to_screen(vec3 c) { c = clamp(c, 0.0, 1.0); return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c)); }
void fragment() {
	vec4 seen = texture(TEXTURE, UV);
	vec2 much = flat_light(vec3(texture(tint, UV).rg, 0.0)).rg;
	vec3 light = flat_light(seen.rgb) + (flat_light(main.rgb) * much.r + flat_light(second.rgb) * much.g) / max(seen.a, 0.3);
	COLOR = vec4(to_screen(light * bright), seen.a * (1.0 - fade * smoothstep(0.55, 0.98, UV.y)));
}
