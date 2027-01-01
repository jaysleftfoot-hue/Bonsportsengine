shader_type spatial;
// Everything a player wears or holds apart from the jersey, skin and visor.

#include "surface.gdshaderinc"
#include "material.gdshaderinc"
#include "skates_sticks.gdshaderinc"

uniform vec3 color : source_color = vec3(0.1);
uniform float roughness : hint_range(0.0, 1.0) = 0.6;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float gloss : hint_range(0.0, 1.0) = 0.0;
// How creased or grainy the surface is, in metres.
uniform float relief = 0.0;
uniform vec3 stripe_color : source_color = vec3(1.0);
uniform vec3 edge_color : source_color = vec3(1.0);
// Lower and upper height of the stripe in metres. No stripe when they are equal.
uniform vec2 stripe = vec2(0.0);
uniform bool triple_stripe = false;
// Goalie equipment gets angled colour panels in the stripe and edge colours.
uniform bool pad_graphic = false;
// 0 = slanted panels, 1 = blocks, 2 = bands, 3 = only the thin lines.
uniform int pad_design = 0;
// How the helmet shell is shaped: 0 = plain, 1 = with rows of vents, 2 = with ridges.
uniform int shell = 0;
// Where the stitching runs: 0 = nowhere, 1 = leg pads, 2 = pants.
uniform int seams = 0;
uniform vec3 thread_color : source_color = vec3(0.8);
// Half the width of a stripe down the outside of pants, in metres.
uniform float side_stripe = 0.0;
// A glove is made of several things, marked in the green and blue of its points: padding in the main colour, a palm of suede, rolls
// and binding in the stripe colour, and the dark lining between the rolls.
uniform bool pieced = false;
uniform vec3 palm_color : source_color = vec3(0.60, 0.52, 0.41);

// A shaft that is bent, in the skeleton's space: its top end, its heel, how far it is out of line where the lower hand is (xyz) and how far
// down that is (w). Straight when w is 0.
uniform vec3 shaft_top = vec3(0.0);
uniform vec3 shaft_heel = vec3(0.0, -1.0, 0.0);
uniform vec4 shaft_bow = vec4(0.0);

void vertex() {
	if (shaft_bow.w > 0.0) {
		// How a beam held at both ends bends under a load in between, 1 at the load.
		vec3 along = shaft_heel - shaft_top;
		float whole = length(along);
		float at = dot(VERTEX - shaft_top, along / whole);
		float a = shaft_bow.w;
		float b = whole - a;
		if (at > 0.0 && at < whole) {
			float near = at < a ? at : whole - at;
			float other = at < a ? b : a;
			VERTEX += shaft_bow.xyz * near * other * (whole * whole - other * other - near * near) / (2.0 * a * a * b * b);
		}
	}
}

// Returns (thread, seam groove).
vec2 stitching(float side, float height, float depth) {
	float across = abs(side) - 0.128;
	if (seams == 1 && height < 0.82) {
		// Along both edges of the colour panels, and inside the raised rim.
		float low = height - 1.1 * abs(across);
		float high = height + 1.1 * across;
		float thread = max(stitch((low - 0.277) / 1.49, across), stitch((low - 0.312) / 1.49, across));
		thread = max(thread, max(stitch((high - 0.649) / 1.49, across), stitch((high - 0.618) / 1.49, across)));
		thread *= step(abs(across), 0.094);
		return vec2(max(thread, stitch(abs(across) - 0.0955, height)) * step(depth, -0.10), 0.0);
	} else if (seams == 2) {
		// Double rows down the outside of the leg, over the front of the thigh and round the cuff.
		float outside = abs(side) > 0.17 ? depth - 0.012 : 1.0;
		float front = depth < -0.06 ? across + 0.052 - 0.10 * (height - 0.70) : 1.0;
		float line = min(abs(outside), abs(front));
		float thread = max(stitch(line - 0.0035, height), stitch(height - 0.604, side + depth));
		return vec2(thread, 1.0 - smoothstep(0.0005, 0.0005 + fwidth(line) + 0.0004, line));
	}
	return vec2(0.0);
}

void fragment() {
	float height = 1.0 - UV.y;
	float depth = 1.0 - UV2.y;
	vec3 result = color;
	if (stripe.y > stripe.x) {
		float t = (height - stripe.x) / (stripe.y - stripe.x);
		if (triple_stripe) {
			result = mix(result, stripe_color, max(max(band(t, 0.02, 0.22), band(t, 0.40, 0.60)), band(t, 0.78, 0.98)));
		} else {
			result = mix(result, edge_color, band(t, 0.0, 1.0));
			result = mix(result, stripe_color, band(t, 0.18, 0.82));
		}
	}
	if (pad_graphic) {
		float across = abs(UV.x) - 0.128;
		float slant = height - 1.1 * abs(across);
		float rise = height + 1.1 * across;
		float panel = max(band(slant, 0.10, 0.27), band(rise, 0.655, 0.80));
		if (pad_design == 1) {
			panel = max(band(height, 0.12, 0.30) * step(0.0, across), band(height, 0.60, 0.78) * step(across, 0.0));
		} else if (pad_design == 2) {
			panel = max(max(band(height, 0.13, 0.20), band(height, 0.67, 0.74)), band(height, 0.34, 0.37));
		} else if (pad_design == 3) {
			panel = 0.0;
		}
		result = mix(result, stripe_color, panel * step(height, 0.82));
		result = mix(result, edge_color, max(band(slant, 0.285, 0.305), band(rise, 0.625, 0.642)) * step(height, 0.82));
		result *= 1.0 - 0.35 * step(height, 0.82) * band(abs(across), 0.099, 0.1015);
	}
	// Roughness, metalness, clear coat and how far the artwork stands out, in metres.
	vec4 finish = vec4(roughness, metallic, gloss, 0.0);
	decorate(vec3(UV.x, height, depth), stripe_color, result, finish);
	if (pieced) {
		bool on_palm = COLOR.g > 0.5;
		bool on_trim = COLOR.b > 0.5;
		result = on_palm ? (on_trim ? vec3(0.014) : palm_color) : (on_trim ? stripe_color : result);
		finish.r = on_palm ? 0.92 : finish.r;
	}
	if (shell > 0 && depth < 0.10) {
		float over = abs(UV.x);
		float slots = 0.0;
		if (shell == 1) {
			// Two rows of three long vents above the forehead and one over each temple.
			vec2 cell = vec2(over - 0.036, height - 1.884) / vec2(0.013, 0.030);
			slots = 1.0 - smoothstep(0.75, 0.95, length(vec2(cell.x, max(abs(cell.y) - 0.45, 0.0)) * vec2(1.6, 1.8)));
			vec2 low = vec2(depth + 0.040, height - 1.852 - 0.25 * (depth + 0.040)) / vec2(0.022, 0.0045);
			slots = max(slots, (1.0 - smoothstep(0.8, 1.0, length(low))) * step(0.07, over));
			result = mix(result, vec3(0.012), slots);
			finish.b *= 1.0 - slots;
			finish.r = mix(finish.r, 0.9, slots);
		} else {
			float ridge = abs(fract((over + 0.004) / 0.023) - 0.5) * 2.0;
			finish.a += 0.0018 * smoothstep(0.2, 0.8, ridge) * smoothstep(1.850, 1.872, height);
		}
	}
	if (side_stripe > 0.0) {
		// Down the outside of the leg, edged on both sides.
		float off = abs(depth - 0.008) + 10.0 * step(abs(UV.x), 0.155);
		result = mix(result, edge_color, 1.0 - smoothstep(side_stripe - fwidth(depth), side_stripe + fwidth(depth), off));
		result = mix(result, stripe_color, 1.0 - smoothstep(side_stripe * 0.6 - fwidth(depth), side_stripe * 0.6 + fwidth(depth), off));
	}
	vec2 sewn = stitching(UV.x, height, depth);
	result = mix(result * (1.0 - 0.5 * sewn.y), thread_color, sewn.x);

	float crease = mix(0.5, texture(grain, vec2(UV.x * 2.0 + depth * 1.3, height * 1.7)).r, unstretched(VERTEX, vec3(UV.x, height, depth)));
	if (relief > 0.0) {
		NORMAL = raise(NORMAL, VERTEX, crease * relief);
	}
	NORMAL = raise(NORMAL, VERTEX, sewn.x * 0.0005 - sewn.y * 0.0012 + finish.a);
	vec2 real = cover(NORMAL, VERTEX, vec3(UV.x, height, depth));
	ALBEDO = result * occlusion(COLOR.r) * mix(0.9, 1.05, crease) * mix(1.0, real.y, 0.7);
	ROUGHNESS = clamp(finish.r + real.x, 0.05, 1.0);
	METALLIC = finish.g;
	CLEARCOAT = finish.b;
	CLEARCOAT_ROUGHNESS = 0.08;
}
