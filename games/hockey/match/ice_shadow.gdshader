shader_type spatial;
// One soft patch of shadow on the ice, dark in the middle and gone at its edge. See IceShadows.
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

void fragment() {
	float off = length(UV * 2.0 - 1.0);
	float dark = 1.0 - smoothstep(0.0, 1.0, off);
	// The ice under it is lit from everywhere else, so it goes blue and not black.
	ALBEDO = vec3(0.045, 0.060, 0.095);
	ALPHA = COLOR.a * dark;
}
