shader_type canvas_item;
#include "common.gdshaderinc"
// An ice hall of the future: a floor of hexagons running into the distance, ribs of light over it.
float hexes(vec2 p, out vec2 id) {
	vec2 s = vec2(1.0, 1.7320508);
	vec4 c = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - c.xy * s, p - (c.zw + 0.5) * s);
	bool first = dot(h.xy, h.xy) < dot(h.zw, h.zw);
	vec2 q = abs(first ? h.xy : h.zw); id = first ? c.xy : c.zw + 0.5;
	return 0.5 - max(dot(q, s * 0.5), q.x);
}
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.42)) * vec2(1.7778, 1.0);
	vec3 volt = vec3(0.82, 1.0, 0.24);
	vec3 c = mix(vec3(0.012, 0.018, 0.022), vec3(0.03, 0.05, 0.055), smoothstep(0.9, 0.0, length(p)));
	if (p.y > 0.03) {
		vec2 f = vec2(p.x / p.y, 1.0 / p.y) * 1.25;
		vec2 id; float d = hexes(f + vec2(0.0, 0.3), id);
		float w = fwidth(d) * 1.2;
		float far = smoothstep(0.02, 0.5, p.y);
		c += vec3(0.16, 0.24, 0.26) * (1.0 - smoothstep(0.0, w + 0.02, d)) * far;
		float lit = step(0.93, hash(id));
		c += mix(vec3(0.08, 0.13, 0.15), volt * 0.4, step(0.97, hash(id + 3.0))) * lit * far * smoothstep(0.0, 0.1, d);
		c += volt * 0.16 * exp(-abs(p.x) * 5.0) * far;
	} else {
		// Frames of light, one behind the other, with their upper corners cut off.
		for (int i = 0; i < 9; i++) {
			float z = pow(1.38, float(i)) * 0.085;
			vec2 q = vec2(abs(p.x) * 0.55, 0.03 - p.y);
			float r = max(max(q.x, q.y * 1.12), (q.x + q.y) * 0.72);
			float line = exp(-abs(r - z) * (420.0 / (1.0 + float(i) * 0.6))) + 0.25 * exp(-abs(r - z) * (60.0 / (1.0 + float(i) * 0.4)));
			c += mix(vec3(0.25, 0.42, 0.45), volt, step(0.6, fract(float(i) * 0.334 + 0.3))) * line * 0.26;
		}
	}
	c += volt * 0.35 * exp(-abs(p.y - 0.03) * 90.0) * exp(-abs(p.x) * 2.4);
	c += vec3(0.05, 0.08, 0.08) * exp(-abs(p.y - 0.03) * 9.0);
	c *= 0.96 + 0.08 * hash(floor(UV * 1080.0));
	COLOR = vec4(c, 1.0);
}
