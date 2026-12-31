shader_type canvas_item;
// Big stars drifting slowly over deep blue, near ones sharp and far ones soft, with slanted light passing over them.
uniform int kind = 0;
uniform vec4 main : source_color;
uniform vec4 second : source_color;
uniform sampler2D photo : source_color;
uniform float moving = 1.0;

// How far a point is from the edge of a five-pointed star (below 0 is inside).
float star(vec2 p, float r) {
	const vec2 k1 = vec2(0.809016994, -0.587785252);
	const vec2 k2 = vec2(-0.809016994, -0.587785252);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = 0.45 * vec2(0.587785252, 0.809016994) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

void fragment() {
	vec2 p = vec2(UV.x * 1.7778, UV.y);
	float t = TIME * moving;
	vec3 color = mix(vec3(0.010, 0.050, 0.135), vec3(0.015, 0.175, 0.290), smoothstep(0.0, 1.3, UV.x * 0.8 + UV.y * 0.6));
	color = mix(color, main.rgb * 0.45, 0.16);
	// Slanted light.
	float slant = p.x + p.y * 0.45;
	color += vec3(0.02, 0.10, 0.15) * (0.5 + 0.5 * sin(slant * 5.0 - t * 0.10)) * (0.5 + 0.5 * sin(slant * 11.3 + t * 0.07));
	for (int i = 0; i < 9; i++) {
		float n = float(i);
		vec3 dice = fract(sin(vec3(n * 12.99 + 1.7, n * 78.23 + 4.1, n * 37.71 + 9.3)) * 43758.5453);
		float near = fract(n * 0.382 + 0.2);
		float size = mix(0.10, 0.36, near * near);
		vec2 at = vec2(mod(dice.x * 2.6 + t * mix(0.004, 0.016, near), 2.6) - 0.4, dice.y * 1.1 - 0.05);
		float turn = (dice.z - 0.5) * 0.9 + t * 0.010 * (dice.z - 0.5);
		vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * (p - at);
		q.y = -q.y;
		float far = star(q, size);
		float soft = mix(0.030, 0.0022, near);
		float inside = 1.0 - smoothstep(-soft, soft, far);
		float edge = 1.0 - smoothstep(0.0, soft + 0.0035, abs(far + 0.004));
		vec3 pale = mix(vec3(0.16, 0.48, 0.72), vec3(0.60, 0.82, 0.95), near);
		color += pale * inside * mix(0.05, 0.13, near) * (0.65 + 0.35 * sin(slant * 6.0 + n));
		color += pale * edge * mix(0.03, 0.22, near);
	}
	// Darker at the corners.
	vec2 c = UV - 0.5;
	color *= 1.12 - dot(c, c) * 1.1;
	COLOR = vec4(color, 1.0);
}
