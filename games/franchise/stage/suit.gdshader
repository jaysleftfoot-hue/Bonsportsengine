shader_type spatial;
// The jacket of a man in a suit, taken over from the coaches of BonHockey: lapels, a white shirt and a tie in the opening, buttons, pockets and cuffs.

render_mode cull_disabled;

#include "res://watch/players/surface.gdshaderinc"
#include "res://watch/players/material.gdshaderinc"

uniform vec3 cloth : source_color = vec3(0.05, 0.06, 0.10);
uniform vec3 shirt : source_color = vec3(0.88, 0.89, 0.91);
uniform vec3 tie : source_color = vec3(0.45, 0.05, 0.08);
uniform vec3 tie_stripe : source_color = vec3(0.8, 0.8, 0.8);
uniform bool is_striped = true;

// Heights above the ground, in metres: the top button, where the lapels are widest, and the neck.
const float BUTTON = 1.215;
const float NOTCH = 1.505;
const float NECK = 1.665;
// Where the shirt's collar points end, and where the jacket's front starts to part.
const float POINTS = 1.592;
const float PARTS = 1.060;

float soft(float edge, float value) {
	float w = 0.0008 + fwidth(value) * 0.7;
	return smoothstep(edge - w, edge + w, value);
}

void fragment() {
	float side = UV.x;
	float height = 1.0 - UV.y;
	float sleeve = UV2.x;
	float depth = 1.0 - UV2.y;
	bool on_body = sleeve < 0.001;
	bool crumpled = !FRONT_FACING && height > 1.12 && height < 1.45;
	// Below the buttons the front falls open.
	float parted = pow(max(PARTS - height, 0.0) / 0.22, 1.7) * 0.075;
	if (on_body && depth < 0.0 && height < PARTS && abs(side) < parted) {
		discard;
	}
	if (crumpled) {
		NORMAL = -NORMAL;
	}
	vec3 color = cloth;
	float raised = 0.0;
	float shade = 1.0;
	float smooth_cloth = 0.0;
	if (on_body && depth < 0.0) {
		float across = abs(side);
		// The opening is a V from the top button to the neck.
		float up = clamp((height - BUTTON) / (NECK - BUTTON), 0.0, 1.0);
		float opening = up * 0.084;
		float in_shirt = (1.0 - soft(opening, across)) * step(BUTTON, height);
		// The lapel folds back from it, up to a notch.
		float wide = height < NOTCH ? mix(0.0, 0.066, smoothstep(BUTTON, NOTCH, height)) : 0.046;
		float in_lapel = (1.0 - soft(opening + wide, across)) * step(BUTTON, height) * (1.0 - in_shirt);
		float notch = (1.0 - soft(0.0025, abs(height - NOTCH - (across - opening) * 0.35))) * step(opening + 0.022, across) * in_lapel;
		color = mix(color, cloth * 1.22, in_lapel);
		raised += in_lapel * 0.0020;
		shade *= 1.0 - 0.55 * (1.0 - smoothstep(0.0, 0.006, abs(across - opening - wide))) * step(BUTTON, height) * step(0.002, across);
		shade *= 1.0 - 0.6 * notch;
		// The shirt with its collar points, and the tie with its knot.
		float in_collar = in_shirt * step(POINTS + abs(across - 0.030) * 0.9, height);
		color = mix(color, shirt * mix(0.90, 1.0, in_collar), in_shirt);
		shade *= 1.0 - 0.35 * in_shirt * (1.0 - smoothstep(0.0, 0.004, abs(height - POINTS - abs(across - 0.030) * 0.9)));
		smooth_cloth = in_shirt;
		float blade = height > 1.622 ? mix(0.013, 0.022, clamp((height - 1.622) / 0.040, 0.0, 1.0)) : mix(0.041, 0.015, clamp((height - 1.18) / 0.44, 0.0, 1.0));
		float in_tie = (1.0 - soft(blade, across)) * in_shirt;
		float lines = is_striped ? smoothstep(0.80, 0.86, fract((height + side * 0.9) / 0.042)) : 0.0;
		color = mix(color, mix(tie, tie_stripe, lines), in_tie);
		raised += in_tie * 0.0025;
		shade *= 1.0 - 0.45 * in_tie * (1.0 - smoothstep(0.0, 0.004, abs(height - 1.622)));
		// The jacket closes below the button, with the left side over the right.
		float seam = side - 0.012;
		shade *= 1.0 - 0.6 * (1.0 - smoothstep(0.0, 0.0035, abs(seam))) * step(height, BUTTON) * step(PARTS, height);
		for (int i = 0; i < 2; i++) {
			float off = length(vec2(side, height - BUTTON + 0.012 + float(i) * 0.110));
			color = mix(color, cloth * 0.35, 1.0 - soft(0.0085, off));
			raised += (1.0 - soft(0.0085, off)) * 0.002;
		}
		// Pockets at the sides, and a white square on the chest.
		vec2 pocket = abs(vec2(across - 0.135, height - 1.035)) - vec2(0.058, 0.022);
		shade *= 1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.003, abs(max(pocket.x, pocket.y))));
		vec2 square = abs(vec2(side - 0.118, height - 1.440)) - vec2(0.026, 0.008 + 0.006 * abs(sin((side - 0.118) * 110.0)));
		float in_square = (1.0 - soft(0.0, max(square.x, square.y))) * (1.0 - in_lapel);
		color = mix(color, shirt, in_square);
	} else if (on_body) {
		// One seam down the back, open at the bottom.
		shade *= 1.0 - (height < 1.00 ? 0.6 : 0.3) * (1.0 - smoothstep(0.0, 0.003, abs(side)));
	} else {
		// The shirt shows a little at the wrist.
		color = mix(color, shirt, soft(0.972, sleeve));
		shade *= 1.0 - 0.5 * band(sleeve, 0.960, 0.972);
		shade *= 1.0 - 0.35 * band(sleeve, 0.022, 0.032);
	}

	vec2 fold = on_body ? vec2(side * 1.9 + height * 0.55 + sign(depth) * 0.31, height * 0.75) : vec2(depth * 0.9, sleeve * 1.9 + side);
	float crease = texture(grain, fold).r;
	NORMAL = raise(NORMAL, VERTEX, crease * 0.0016 * (1.0 - smooth_cloth * 0.5) + raised);
	vec2 real = cover(NORMAL, VERTEX, vec3(side, height, depth));
	ALBEDO = color * shade * mix(1.0, real.y, 0.4) * occlusion(COLOR.r) * mix(0.96, 1.03, crease) * (FRONT_FACING || crumpled ? 1.0 : 0.25);
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	RIM = 0.2;
	RIM_TINT = 0.7;
}
