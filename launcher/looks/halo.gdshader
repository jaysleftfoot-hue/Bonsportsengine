shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never;
// The golden light around the chosen box.
void fragment() {
	vec2 at = abs(UV - 0.5) * 4.0 - vec2(0.84, 1.02);
	float away = length(max(at, vec2(0.0)));
	ALBEDO = vec3(1.0, 0.66, 0.08) * (exp(-away * 11.0) * 0.62 + exp(-away * 3.6) * 0.13) * smoothstep(0.95, 0.5, away);
}
