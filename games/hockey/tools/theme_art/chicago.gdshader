shader_type canvas_item;
#include "common.gdshaderinc"
// A cold night in a big city: a made up skyline, the elevated railway with a lit train, and a brick wall in front.
float tower(vec2 p, float x, float w, float h, float ground) { return max(abs(p.x - x) - w, (ground - h) - p.y); }
void fragment() {
	vec2 p = UV * vec2(1920.0, 1080.0);
	float ground = 800.0;
	vec3 c = mix(vec3(0.035, 0.025, 0.03), vec3(0.34, 0.055, 0.07), smoothstep(60.0, 780.0, p.y));
	c *= 0.75 + 0.55 * cloud(UV * vec2(4.0, 2.5));
	for (int k = 0; k < 2; k++) {
		float row = float(k);
		vec3 wall = mix(vec3(0.16, 0.045, 0.05), vec3(0.055, 0.035, 0.037), row);
		for (int i = 0; i < 19; i++) {
			float s = float(i) + row * 40.0;
			float x = float(i) * 108.0 + 60.0 * hash(vec2(s, 1.0)) - 20.0;
			float w = 32.0 + 32.0 * hash(vec2(s, 2.0));
			float h = mix(330.0, 200.0, row) + mix(330.0, 250.0, row) * hash(vec2(s, 3.0));
			float d = tower(p, x, w, h, ground);
			// Some get narrower towards the top, and some have a mast.
			if (hash(vec2(s, 4.0)) > 0.45) d = min(d, tower(p, x, w * 0.62, h + 46.0, ground));
			if (hash(vec2(s, 5.0)) > 0.66) d = min(d, min(tower(p, x - 9.0, 1.6, h + 128.0, ground), tower(p, x + 9.0, 1.6, h + 112.0, ground)));
			if (d < 0.0) {
				c = wall;
				vec2 g = vec2(p.x - x, p.y) / vec2(11.0, 15.0); vec2 f = fract(g);
				float on = hash(floor(g) + s);
				if (on > 0.66 && d < -5.0 && f.x > 0.25 && f.x < 0.75 && f.y > 0.25 && f.y < 0.72) c = mix(vec3(1.0, 0.74, 0.38), vec3(1.0, 0.9, 0.75), hash(floor(g))) * mix(0.32, 0.62, row) * (0.5 + 0.5 * on);
			}
		}
	}
	// The railway: a train on a steel deck.
	float deck = 742.0;
	if (p.x > 330.0 && p.x < 1520.0 && p.y > deck - 74.0 && p.y < deck - 6.0) {
		float car = mod(p.x - 330.0, 298.0);
		if (car > 7.0) {
			c = vec3(0.60, 0.58, 0.57) * (0.45 + 0.25 * smoothstep(deck - 74.0, deck - 60.0, p.y));
			if (p.y > deck - 26.0 && p.y < deck - 18.0) c = vec3(0.70, 0.06, 0.13);
			float pane = mod(car - 14.0, 40.0);
			if (p.y > deck - 60.0 && p.y < deck - 32.0 && pane > 5.0 && car < 288.0) c = vec3(1.0, 0.84, 0.55) * 0.95;
		}
	}
	c += vec3(1.0, 0.8, 0.5) * 0.35 * exp(-length((p - vec2(1524.0, deck - 30.0)) * vec2(0.6, 1.0)) / 34.0);
	if (p.y > deck - 6.0 && p.y < deck + 20.0) c = vec3(0.09, 0.055, 0.055) + vec3(0.09, 0.03, 0.03) * step(p.y, deck - 2.0);
	if (p.y > deck + 20.0 && p.y < 830.0) { float leg = abs(mod(p.x, 240.0) - 120.0); if (leg < 9.0 || abs(leg - (830.0 - p.y) * 0.0 - (p.y - deck - 20.0) * -0.9 - 60.0) < 3.0) c = vec3(0.07, 0.045, 0.045); }
	// Bricks in the front.
	if (p.y > 820.0) {
		vec2 b = vec2(p.x + 40.0 * mod(floor(p.y / 28.0), 2.0), p.y); vec2 f = mod(b, vec2(80.0, 28.0)); vec2 id = floor(b / vec2(80.0, 28.0));
		vec3 clay = mix(vec3(0.24, 0.055, 0.05), vec3(0.36, 0.085, 0.07), hash(id)) * (0.75 + 0.4 * noise(p / 9.0));
		c = f.x < 4.0 || f.y < 4.0 ? vec3(0.10, 0.065, 0.06) : clay;
		c *= 0.8 - 0.35 * (p.y - 820.0) / 260.0;
		if (p.y < 836.0) c = vec3(0.86, 0.85, 0.87) * (0.55 + 0.25 * noise(vec2(p.x / 30.0, 1.0)));
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
