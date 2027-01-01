shader_type spatial;
// What a football player wears below the waist besides his trousers: cleats, the belt and long socks, one mesh and one drawing order
// each. What the models store is described in tools/body/build_pads.py.
render_mode cull_disabled;

#include "res://watch/players/surface.gdshaderinc"
#include "res://watch/players/material.gdshaderinc"

// 0 = cleats, 1 = belt, 2 = socks.
uniform int part = 0;
// Cleats: the upper, its overlay, the plate and studs, the laces. Belt: the strap. Socks: the upper and the lower half.
uniform vec3 color : source_color = vec3(0.9);
uniform vec3 accent : source_color = vec3(0.1, 0.2, 0.5);
uniform vec3 plate : source_color = vec3(0.05);
uniform vec3 lace : source_color = vec3(0.9);
// Cleats: which cut. Socks: how high the lower half goes, in metres.
uniform int design = 0;
uniform float half_way = 0.0;

void vertex() {
	if (part == 2) {
		// It goes inside the trousers' leg.
		VERTEX -= NORMAL * 0.0042 * smoothstep(0.447, 0.460, 1.0 - UV.y);
	}
}

void fragment() {
	vec2 at = vec2(UV.x, 1.0 - UV.y);
	vec3 dye = color;
	float raised = 0.0;
	float rough = 0.45;
	float metal = 0.0;
	vec3 spot = vec3(at.x, at.y, UV2.x);
	if (part == 0) {
		float kind = 1.0 - UV2.y;
		float side = UV2.x;
		spot = vec3(at.x * 0.29, at.y, side);
		if (kind < 0.5) {
			float collar = COLOR.g * 0.1;
			// The overlay: a guard round the toe, a counter round the heel, and a saddle that holds the lacing. No company's mark.
			float toe = at.x - 0.80 + (at.y - 0.03) * 2.2;
			float heel = 0.17 - at.x - (at.y - 0.06) * 0.9;
			float saddle = abs(at.x - 0.47 + (at.y - 0.05) * 1.1) - 0.085;
			float over = max(max(smoothstep(-0.004, 0.004, toe), smoothstep(-0.004, 0.004, heel)), design == 0 ? smoothstep(-0.004, 0.004, -saddle) * smoothstep(0.018, 0.020, abs(side)) : 0.0);
			if (design == 2) {
				over = smoothstep(-0.002, 0.002, 0.046 + 0.020 * sin(at.x * 5.0) - at.y);
			}
			dye = mix(color, accent, over);
			raised = over * 0.9;
			// A knit tongue between the eyestays, and the padded lining.
			float tongue = smoothstep(0.0185, 0.0165, abs(side)) * band(at.x, 0.30, 0.68) * smoothstep(0.050, 0.055, at.y);
			dye = mix(dye, color * 0.62, tongue);
			raised -= tongue * 1.2;
			rough = mix(rough, 0.8, tongue);
			dye = mix(dye, accent, smoothstep(0.0085, 0.0070, collar));
			raised -= band(collar, 0.0070, 0.0095);
			// Creases where the toes bend.
			raised += 0.8 * sin(at.x * 160.0 + at.y * 60.0) * band(at.x, 0.66, 0.76) * smoothstep(0.045, 0.06, at.y);
		} else if (kind < 1.5) {
			dye = plate;
			rough = 0.3;
		} else if (kind < 2.5) {
			dye = mix(plate, accent, 0.0) * 1.15 + 0.02;
			rough = 0.35;
		} else {
			dye = lace;
			rough = 0.9;
			raised = 0.4 * sin(side * 1800.0);
		}
	} else if (part == 1) {
		spot = vec3(at.x, at.y * 0.032, 0.0);
		metal = step(0.5, COLOR.g);
		float edge = min(at.y, 1.0 - at.y) * 0.032;
		// Pressed lines along both edges, and the holes beside the buckle.
		float line = band(edge, 0.0030, 0.0042);
		float hole = smoothstep(0.0026, 0.0018, length(vec2((fract(at.x / 0.024) - 0.5) * 0.024, (at.y - 0.5) * 0.032))) * band(at.x, 0.036, 0.135);
		dye *= 1.0 - step(COLOR.g, 0.15) * (0.45 * line + 0.85 * hole);
		// The loops are sewn from the cloth of the trousers.
		float loop = step(0.15, COLOR.g) * (1.0 - metal);
		dye = mix(dye, accent, loop);
		raised = -(line + hole * 2.0) * (1.0 - metal) * (1.0 - loop);
		dye = mix(dye, vec3(0.62, 0.61, 0.58), metal);
		rough = mix(0.42, 0.28, metal);
	} else {
		dye = mix(color, accent, smoothstep(half_way + 0.001, half_way - 0.001, at.y));
		float up = clamp((at.y - 0.099) / 0.505, 0.0, 1.0);
		float turn = atan(abs(1.0 - UV2.y) - mix(0.209, 0.162, up), UV2.x - 0.028);
		// Knitted in ribs, a little darker where it is stretched over the calf.
		float ribs = 0.5 + 0.5 * sin(turn * 68.0);
		float near = smoothstep(0.0016, 0.0006, fwidth(UV2.x) + fwidth(UV2.y));
		raised = ribs * 0.6 * near + 1.2 * band(at.y, half_way - 0.004, half_way + 0.001);
		dye *= mix(1.0, 0.86 + 0.14 * ribs, near);
		// Wrinkles over the shoe.
		raised += 2.0 * sin(at.y * 420.0 + sin(UV2.x * 60.0) * 1.5) * smoothstep(0.175, 0.125, at.y);
		rough = 0.92;
	}
	NORMAL = raise(NORMAL, VERTEX, raised * 0.0005);
	vec2 real = cover(NORMAL, VERTEX, spot);
	ALBEDO = dye * mix(1.0, real.y, 0.5 * (1.0 - metal)) * occlusion(COLOR.r) * (FRONT_FACING ? 1.0 : 0.45);
	ROUGHNESS = clamp(rough + real.x * 0.4 * (1.0 - metal), 0.1, 1.0);
	METALLIC = metal * 0.9;
	SPECULAR = 0.4;
}
