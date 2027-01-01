shader_type spatial;
// The panes above the boards: nearly nothing straight on, more the flatter you look along them, a bright polished edge on top, a seam where
// two meet, and the lamps of the roof smeared over them.
render_mode cull_disabled, shadows_disabled, depth_draw_never, specular_disabled;

uniform vec3 tint : source_color = vec3(0.80, 0.90, 0.96);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
// How tall a pane is, in metres. UV is in metres too.
const float TALL = 1.53;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float flatly = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float edge = smoothstep(TALL - 0.045, TALL - 0.02, UV.y);
	// Soft slanting streaks that stay where the lamps are as the camera goes along.
	vec3 back = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float across = at.x + at.z + at.y * 0.55 + back.x * 3.0;
	float streak = smoothstep(0.52, 0.78, texture(grain, vec2(across * 0.035, 0.37)).r);
	// Puck marks and smears, mostly low down.
	float smears = smoothstep(0.60, 0.85, texture(grain, vec2(at.x + at.z, at.y) * vec2(0.11, 0.19)).r) * (1.0 - UV.y / TALL);
	ALBEDO = tint;
	EMISSION = tint * (streak * 0.10 + edge * 0.25);
	ROUGHNESS = 0.2;
	ALPHA = clamp(0.035 + 0.13 * pow(flatly, 3.0) + streak * 0.07 + smears * 0.05 + edge * 0.55, 0.0, 0.8);
}
