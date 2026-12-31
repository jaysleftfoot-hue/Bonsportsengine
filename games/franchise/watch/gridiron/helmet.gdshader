shader_type spatial;
// A football helmet: a shell with an opening for the face, a stripe over the top and a mark on both sides.
render_mode cull_disabled;
uniform vec3 color : source_color = vec3(0.8);
uniform vec3 stripe : source_color = vec3(0.1);
uniform vec3 ink : source_color = vec3(1.0);
// 1 is a slice of cheese, 2 a sun.
uniform int mark = 0;
uniform vec3 size = vec3(0.12, 0.135, 0.145);
varying vec3 at;

void vertex() { at = VERTEX / size; }

float edge(float off) { return smoothstep(fwidth(off), 0.0, off); }

void fragment() {
	// The face: open below the brow and in front of the ears, narrower towards the jaw.
	float low = smoothstep(-0.25, -0.75, at.y);
	float open = min(0.30 - at.y - 0.10 * abs(at.x), at.z - mix(0.42, 0.62, low));
	if (open > 0.0 || at.y < -0.80 + 0.22 * smoothstep(-0.2, -0.9, at.z)) { discard; }
	vec3 paint = color;
	float middle = abs(at.x);
	paint = mix(paint, stripe, edge(middle - 0.15));
	paint = mix(paint, color, edge(middle - 0.055));
	vec2 m = vec2(at.z * sign(at.x) , at.y - 0.08) / 0.30;
	float aside = step(0.72, abs(at.x));
	if (mark == 1) {
		m.x = at.z / 0.30 + 0.35;
		float body = max(max(m.x - 1.0, -0.62 - m.y), m.y - 0.62 * (m.x + 1.0) * 0.5 - 0.02);
		body = max(body, -1.0 - m.x);
		float holes = min(length(m - vec2(0.45, -0.05)) - 0.20, min(length(m - vec2(-0.15, -0.30)) - 0.15, length(m - vec2(0.72, -0.42)) - 0.12));
		paint = mix(paint, ink, edge(max(body, -holes)) * aside);
	} else if (mark == 2) {
		m.x = at.z / 0.30 + 0.35;
		float turn = atan(m.y, m.x);
		float far = length(m);
		float rays = max(far - 1.0, max(0.66 - far, abs(fract(turn / 6.28318 * 10.0) - 0.5) * 2.0 - 1.35 * (1.12 - far) - 0.10));
		paint = mix(paint, ink, edge(min(far - 0.55, rays)) * aside);
	}
	// The hole at the ear and two slots for air at the back of the crown.
	float ear = length(vec2(at.z - 0.10, at.y + 0.40)) - 0.095;
	paint = mix(paint, vec3(0.02), edge(ear) * aside);
	vec2 slot = vec2(abs(at.x) - 0.34, at.z + 0.42);
	paint = mix(paint, vec3(0.02), edge(length(vec2(slot.x, slot.y - clamp(slot.y, -0.09, 0.09))) - 0.035) * step(0.0, at.y));
	// The rubber rim round the opening.
	paint = mix(paint, vec3(0.03), smoothstep(-0.045, -0.030, open));
	ALBEDO = FRONT_FACING ? paint : vec3(0.05);
	ROUGHNESS = FRONT_FACING ? 0.16 : 0.9;
	SPECULAR = 0.55;
	CLEARCOAT = FRONT_FACING ? 0.6 : 0.0;
	CLEARCOAT_ROUGHNESS = 0.08;
}
