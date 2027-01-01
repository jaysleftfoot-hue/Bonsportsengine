shader_type canvas_item;
// Behind the menus of pro baseball: a night of blue light, leaning beams of steel out of focus, and thin lines that glow.
uniform vec4 main : source_color;
uniform vec4 second : source_color;
uniform float moving = 1.0;

float hash(float n) { return fract(sin(n * 78.233) * 43758.5453); }

void fragment() {
	vec2 p = vec2(UV.x * 1.7778, UV.y);
	float t = TIME * moving;
	vec3 blue = vec3(0.015, 0.16, 0.70);
	vec3 color = mix(vec3(0.010, 0.030, 0.095), vec3(0.0015, 0.004, 0.014), smoothstep(0.0, 1.25, length(p - vec2(1.20, 0.30))));
	color += blue * 0.42 * exp(-3.2 * length((p - vec2(1.42, 0.34)) * vec2(0.85, 1.25)));
	// Rays from above on the right.
	vec2 from = p - vec2(1.95, -0.30);
	float turn = atan(from.y, from.x);
	float rays = (0.5 + 0.5 * sin(turn * 41.0 + 2.0 * sin(t * 0.06))) * (0.5 + 0.5 * sin(turn * 19.0 - t * 0.09));
	color += blue * 0.38 * rays * rays * smoothstep(2.4, 0.2, length(from));
	// Steel, far out of focus.
	for (int i = 0; i < 5; i++) {
		float k = float(i);
		float at = fract(hash(k + 1.0) + t * 0.0035 * (0.5 + hash(k + 11.0))) * 2.9 - 0.3;
		float wide = 0.07 + 0.13 * hash(k + 21.0);
		float across = (p.x + p.y * 0.48 - at) / wide;
		vec3 steel = mix(vec3(0.010, 0.017, 0.034), vec3(0.075, 0.115, 0.19), 0.5 + 0.5 * sin(across * 4.2 + k));
		color = mix(color, steel, smoothstep(0.62, 0.22, abs(across)) * 0.50);
	}
	// A drawing board far behind.
	vec2 grid = abs(fract(p * 16.0) - 0.5);
	color += blue * 0.06 * smoothstep(0.475, 0.5, max(grid.x, grid.y));
	// Lines of light with a spark that runs along them.
	for (int i = 0; i < 6; i++) {
		float k = float(i);
		float y = 0.06 + 0.90 * hash(k + 31.0) + (0.05 + 0.10 * hash(k + 41.0)) * sin(p.x * (1.0 + hash(k + 51.0)) + k * 1.9 + t * 0.05);
		float away = abs(p.y - y);
		float run = 0.16 + 0.84 * pow(0.5 + 0.5 * sin(p.x * 1.3 - t * (0.25 + 0.2 * hash(k + 61.0)) + k * 2.3), 6.0);
		vec3 tint = i == 2 ? main.rgb + 0.05 : vec3(0.05, 0.42, 1.0);
		color += tint * run * (0.0011 / (away + 0.0016)) * 0.34;
	}
	color *= 1.0 - 0.45 * smoothstep(0.45, 1.1, length((UV - 0.5) * vec2(1.3, 1.1)));
	COLOR = vec4(color, 1.0);
}
