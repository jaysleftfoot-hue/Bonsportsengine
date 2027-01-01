shader_type canvas_item;
// A coach's whiteboard out of focus: `photo` is the board as it was drawn, small and sharp. It drifts a little.
uniform int kind = 0;
uniform vec4 main : source_color;
uniform vec4 second : source_color;
uniform sampler2D photo : source_color, filter_linear;
uniform float moving = 1.0;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

void fragment() {
	vec2 at = UV * 0.95 + 0.025 + vec2(sin(TIME * 0.05), cos(TIME * 0.037)) * 0.018 * moving;
	vec3 seen = vec3(0.0);
	float sum = 0.0;
	for (int i = 0; i < 24; i++) {
		float turn = float(i) * 2.39996;
		float far = sqrt((float(i) + 0.5) / 24.0);
		float much = 1.0 - 0.6 * far;
		seen += texture(photo, at + vec2(cos(turn), sin(turn) * 1.7778) * far * 0.0042).rgb * much;
		sum += much;
	}
	seen /= sum;
	// Light from the upper left, darker corners, and the shine of the board.
	float edge = length((UV - vec2(0.46, 0.42)) * vec2(1.0, 0.9));
	seen *= 1.04 - 0.62 * smoothstep(0.18, 0.80, edge);
	seen += 0.05 * smoothstep(0.16, 0.0, abs(UV.x + UV.y * 0.35 - 0.62));
	COLOR = vec4(seen + (hash(UV * 900.0) - 0.5) * 0.012, 1.0);
}
