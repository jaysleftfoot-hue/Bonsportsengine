shader_type spatial;
render_mode unshaded, fog_disabled;
// The arena behind the boxes: one picture goes over into the next, blue and dark like at night, with floodlights above.
uniform sampler2D before : source_color, filter_linear;
uniform sampler2D after : source_color, filter_linear;
uniform float mixed = 1.0;
uniform float time = 0.0;

// A row of lamps: bright points with a soft glow around the whole row.
vec3 row(vec2 at, vec2 spot, float turned, float many, float strong) {
	vec2 d = at - spot;
	d = vec2(d.x * cos(turned) + d.y * sin(turned), -d.x * sin(turned) + d.y * cos(turned));
	float part = 0.0085;
	float half_wide = many * part * 0.5;
	float which = (floor(clamp(d.x, -half_wide + 0.0001, half_wide - 0.0001) / part) + 0.5) * part;
	float lamp = exp(-dot(vec2(d.x - which, d.y), vec2(d.x - which, d.y)) * 110000.0);
	float beside = max(abs(d.x) - half_wide, 0.0);
	float glow = exp(-sqrt(beside * beside + d.y * d.y) * 30.0) * 0.30 + exp(-sqrt(beside * beside + d.y * d.y) * 9.0) * 0.07;
	return (lamp * vec3(1.9, 2.0, 2.3) + glow * vec3(0.42, 0.58, 1.0)) * strong;
}

void fragment() {
	vec2 spot = UV + vec2(sin(time * 0.05) * 0.006, 0.0);
	vec3 seen = mix(texture(before, spot).rgb, texture(after, spot).rgb, mixed);
	float gray = dot(seen, vec3(0.30, 0.59, 0.11));
	seen = mix(seen * vec3(0.55, 0.64, 0.95), gray * vec3(0.26, 0.42, 1.0), 0.50) * vec3(0.44, 0.50, 0.66);
	float edge = smoothstep(0.80, 0.20, distance(UV, vec2(0.5, 0.55)));
	// Darker toward the roof, where the lamps are.
	seen *= mix(0.35, 1.0, edge) * mix(0.30, 1.0, smoothstep(0.12, 0.60, UV.y));
	vec2 at = vec2(UV.x, UV.y * 0.39);
	float breathes = 0.96 + 0.04 * sin(time * 0.9);
	vec3 lamps = row(at, vec2(0.50, 0.070), 0.0, 6.0, 1.0) + row(at, vec2(0.415, 0.076), -0.08, 5.0, 0.8) + row(at, vec2(0.585, 0.076), 0.08, 5.0, 0.8);
	lamps += row(at, vec2(0.275, 0.135), -0.16, 6.0, 0.75) + row(at, vec2(0.725, 0.135), 0.16, 6.0, 0.75) + row(at, vec2(0.13, 0.165), -0.24, 6.0, 0.6) + row(at, vec2(0.87, 0.165), 0.24, 6.0, 0.6);
	ALBEDO = seen + lamps * breathes;
}
