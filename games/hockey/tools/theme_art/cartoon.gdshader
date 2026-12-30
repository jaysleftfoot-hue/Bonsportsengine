shader_type canvas_item;
#include "common.gdshaderinc"
// A drawn winter day: sky, puffy clouds, snowy hills with round trees and a frozen pond with a net on it.
const vec3 INK = vec3(0.078, 0.129, 0.239);
void put(inout vec3 c, float d, vec3 fill, float line) { c = mix(c, INK, smoothstep(line + 1.0, line - 1.0, d)); c = mix(c, fill, smoothstep(1.0, -1.0, d)); }
float ball(vec2 p, vec2 at, float r) { return length(p - at) - r; }
float puff(vec2 p, vec2 at, float s) {
	float d = min(min(ball(p, at, 60.0 * s), ball(p, at + vec2(70.0, 14.0) * s, 44.0 * s)), min(ball(p, at + vec2(-72.0, 16.0) * s, 42.0 * s), ball(p, at + vec2(20.0, -34.0) * s, 48.0 * s)));
	vec2 q = abs(p - at - vec2(0.0, 36.0) * s) - vec2(84.0, 22.0) * s;
	return min(d, length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0));
}
void fragment() {
	vec2 p = UV * vec2(1920.0, 1080.0);
	vec3 c = vec3(0.42, 0.80, 1.0);
	vec2 q = p - vec2(960.0, 390.0);
	put(c, puff(p, vec2(210.0, 250.0), 1.25), vec3(1.0), 6.0);
	put(c, puff(p, vec2(1690.0, 300.0), 1.4), vec3(1.0), 6.0);
	put(c, puff(p, vec2(1180.0, 190.0), 0.8), vec3(1.0), 5.0);
	put(c, puff(p, vec2(640.0, 330.0), 0.7), vec3(1.0), 5.0);
	// Hills behind.
	float far = (680.0 + 46.0 * sin(p.x / 210.0 + 0.6) - p.y) * 0.95;
	put(c, far, vec3(0.80, 0.91, 1.0), 6.0);
	for (int i = 0; i < 12; i++) {
		float x = 60.0 + float(i) * 165.0 + 50.0 * hash(vec2(float(i), 2.0));
		float s = 0.75 + 0.5 * hash(vec2(float(i), 5.0));
		float base = 765.0 + 30.0 * sin(x / 160.0);
		put(c, max(abs(p.x - x) - 8.0 * s, abs(p.y - base + 10.0) - 34.0 * s), vec3(0.62, 0.36, 0.2), 5.0);
		put(c, ball(p, vec2(x, base - 82.0 * s), 58.0 * s), vec3(0.20, 0.68, 0.46), 6.0);
		c = mix(c, vec3(1.0), smoothstep(1.0, -1.0, max(ball(p, vec2(x, base - 82.0 * s), 52.0 * s), -ball(p, vec2(x + 6.0, base - 52.0 * s), 58.0 * s))));
	}
	float near = (790.0 + 34.0 * sin(p.x / 260.0 + 2.2) - p.y) * 0.97;
	put(c, near, vec3(0.97, 0.99, 1.0), 6.0);
	// The pond.
	vec2 e = (p - vec2(960.0, 985.0)) / vec2(760.0, 128.0);
	float edge = (length(e) - 1.0) / max(length(e / vec2(760.0, 128.0)), 1e-5) * length(e);
	put(c, edge, vec3(0.62, 0.88, 1.0), 6.0);
	if (length(e) < 0.97) {
		c = mix(c, vec3(1.0), 0.65 * smoothstep(3.0, 1.0, abs(mod(p.x + p.y * 2.6, 420.0) - 120.0) - 8.0) * step(length(e), 0.86));
		c = mix(c, vec3(1.0, 0.42, 0.5), smoothstep(2.0, 0.0, abs(p.x - 960.0 - (p.y - 985.0) * 0.1) - 7.0));
	}
	COLOR = vec4(c, 1.0);
}
