shader_type spatial;
// The net behind home plate. From far away the threads melt into a thin veil.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
void fragment() {
	vec2 at = UV / 0.045;
	vec2 w = fwidth(at);
	vec2 f = abs(fract(at) - 0.5);
	float thread = max(smoothstep(0.46 - w.x, 0.5, f.x), smoothstep(0.46 - w.y, 0.5, f.y));
	ALBEDO = vec3(0.03);
	ALPHA = mix(thread * 0.35, 0.07, smoothstep(0.2, 0.7, max(w.x, w.y)));
}
