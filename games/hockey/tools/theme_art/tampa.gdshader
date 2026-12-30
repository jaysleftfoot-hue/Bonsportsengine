shader_type canvas_item;
#include "common.gdshaderinc"
// A storm at night over a bay: clouds, forks of lightning, a made up skyline with a low bridge, palms, and water.
float palm(vec2 p, vec2 foot, float s, float lean) {
	vec2 q = (p - foot) / s;
	float t = clamp(-q.y / 300.0, 0.0, 1.0);
	float d = abs(q.x - lean * t * t * 60.0) - mix(8.0, 4.5, t); if (q.y > 0.0 || q.y < -300.0) d = 1e3;
	vec2 top = vec2(lean * 60.0, -300.0);
	// Fronds hang down in arcs, with leaves like the teeth of a comb.
	for (int i = 0; i < 12; i++) {
		float side = i < 6 ? -1.0 : 1.0;
		float k = float(i % 6);
		float long = 92.0 + 34.0 * hash(vec2(k, side + 2.0));
		vec2 r = (q - top) * vec2(side, 1.0);
		float u = r.x / long;
		if (u > 0.0 && u < 1.0) {
			float rise = mix(88.0, -8.0, k / 5.0);
			float spine = -rise * u * 1.7 + (rise + 34.0 + k * 13.0) * u * u;
			float below = r.y - spine;
			float leaf = (26.0 * sin(sqrt(u) * 3.14159) + 3.0) * (0.45 + 0.55 * step(0.42, fract((r.x - below * 0.45) / 5.2)));
			d = min(d, max(-below - 2.2, below - leaf) * 0.6);
		}
	}
	return d * s;
}
float fork(vec2 p, vec2 from, float seed, float to) {
	float d = 1e4; vec2 a = from;
	for (int i = 0; i < 13; i++) {
		if (a.y > to) break;
		vec2 b = a + vec2((hash(vec2(float(i), seed)) - 0.5) * 95.0, 26.0 + 30.0 * hash(vec2(seed, float(i))));
		d = min(d, segment(p, a, b));
		if (hash(vec2(float(i) + 9.0, seed)) > 0.6) { vec2 e = b + vec2((hash(vec2(seed + 3.0, float(i))) - 0.5) * 260.0, 90.0); vec2 m = mix(b, e, 0.5) + vec2(14.0, -8.0); d = min(d, min(segment(p, b, m), segment(p, m, e)) * 1.8); }
		a = b;
	}
	return d;
}
float city(float x) {
	float h = 0.0;
	for (int i = 0; i < 3; i++) {
		float w = 46.0 + float(i) * 23.0; float n = floor((x + float(i) * 17.0) / w);
		float in_town = smoothstep(560.0, 120.0, abs(n * w - 1120.0));
		h = max(h, hash(vec2(n, float(i) + 4.0)) * 215.0 * in_town * step(0.25, hash(vec2(n, 9.0 + float(i)))) + 14.0 * step(abs(x - 1120.0), 700.0));
	}
	return h;
}
vec3 sky(vec2 p) {
	vec2 u = p / 1080.0;
	float n = cloud(u * vec2(2.4, 3.6) + cloud(u * 3.0) * 0.9);
	vec3 c = mix(vec3(0.0, 0.05, 0.19), vec3(0.03, 0.19, 0.52), smoothstep(0.25, 0.8, n));
	c += vec3(0.10, 0.22, 0.42) * smoothstep(0.55, 0.85, n) * smoothstep(700.0, 0.0, p.y);
	c += vec3(0.10, 0.30, 0.62) * exp(-abs(p.y - 720.0) / 130.0) * 0.8;
	float a = fork(p, vec2(1450.0, 120.0), 3.0, 700.0); float b = fork(p, vec2(420.0, 90.0), 8.0, 690.0);
	c += vec3(0.35, 0.60, 1.0) * (exp(-a / 60.0) * 0.55 + exp(-b / 45.0) * 0.4);
	c += vec3(0.95, 0.98, 1.0) * (smoothstep(3.6, 1.0, a) + smoothstep(2.6, 0.6, b) * 0.85);
	return c;
}
void fragment() {
	vec2 p = UV * vec2(1920.0, 1080.0);
	float shore = 740.0;
	vec3 c;
	if (p.y < shore) {
		c = sky(p);
		float h = city(p.x);
		if (shore - p.y < h) {
			c = vec3(0.0, 0.035, 0.13);
			vec2 w = floor(vec2(p.x / 9.0, p.y / 12.0)); vec2 f = fract(vec2(p.x / 9.0, p.y / 12.0));
			if (hash(w) > 0.72 && f.x > 0.25 && f.x < 0.7 && f.y > 0.3 && f.y < 0.7 && shore - p.y < h - 8.0) c = vec3(0.55, 0.78, 1.0) * (0.4 + 0.5 * hash(w + 2.0));
		}
	} else {
		float depth = (p.y - shore) / 340.0;
		float wave = (noise(vec2(p.x / (30.0 + 120.0 * depth), p.y / (3.0 + 12.0 * depth))) - 0.5) * (8.0 + 60.0 * depth);
		vec2 m = vec2(p.x + wave, shore - (p.y - shore) * 1.7);
		c = sky(m) * 0.55 + vec3(0.0, 0.02, 0.09);
		if (shore - m.y < city(m.x)) c *= 0.55;
		c += vec3(0.25, 0.45, 0.8) * smoothstep(0.80, 0.95, noise(vec2(p.x / (20.0 + 100.0 * depth), p.y / (2.0 + 7.0 * depth)))) * 0.35;
	}
	float d = min(min(palm(p, vec2(110.0, 1090.0), 1.75, 1.0), palm(p, vec2(300.0, 1100.0), 1.25, -0.8)), palm(p, vec2(1820.0, 1090.0), 1.9, -1.1));
	c = mix(c, vec3(0.0, 0.02, 0.08), smoothstep(1.0, -1.0, d));
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
