shader_type spatial;
// The skin of arms, legs and shoulders in the tone of the face, with a tight undershirt, high socks and finger tape on top.
// What the model stores is described in tools/players/build_players.py.
render_mode cull_disabled;

#include "flesh.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
uniform vec3 tone : source_color = vec3(0.8, 0.6, 0.5);
uniform float flush = 0.4;
uniform vec2 luck = vec2(0.0);
// From 0 before the game to 1 late in the second half.
uniform float sweat = 0.15;
// How far down the arm the undershirt goes, from 0 to 1. Below 0 there is none.
uniform float shirt = -1.0;
uniform vec3 shirt_color : source_color = vec3(0.9);
// Socks that go above the modelled ones: from how far down the leg.
uniform float sock = 2.0;
uniform vec3 sock_color : source_color = vec3(0.9);
// Taped fingers on the left and right hand.
uniform bvec2 taped = bvec2(false);

// What sleeves cover on the left and right, from where to where. Skin that would come through has their color.
uniform vec2 left_arm = vec2(2.0);
uniform vec2 right_arm = vec2(2.0);
uniform vec2 left_leg = vec2(2.0);
uniform vec2 right_leg = vec2(2.0);
uniform vec3 arm_color : source_color = vec3(0.9);
uniform vec3 leg_color : source_color = vec3(0.9);

// 1 for an official in stripes, 2 for a coach in a suit: both wear long trousers.
uniform int staff = 0;

// Where the shorts end, as far down the leg as 1 is the ankle.
uniform float hem = 0.0;

varying float covered;

// Muscles of the upper arm in metres: the cap of the shoulder with the groove below it, biceps in front, triceps behind.
// down is 0 at the shoulder, 0.5 at the elbow and 1 at the wrist, spot is (x, depth) as modelled.
float muscle(float down, vec2 spot) {
	float ahead = clamp((0.030 - spot.y) / 0.05, -1.2, 1.2);
	float out_ = clamp((abs(spot.x) - mix(0.193, 0.388, down * 2.0)) / 0.037, -1.2, 1.2);
	float cap = (down - 0.09) / 0.105;
	float under = (down - 0.265 + 0.075 * abs(ahead)) / 0.036;
	float front = (down - 0.315) / 0.085;
	float back = (down - 0.275) / 0.100;
	float between = ahead / 0.26;
	float high = 0.0065 * exp(-cap * cap) * smoothstep(-0.4, 0.7, out_);
	high -= 0.0050 * exp(-under * under) * smoothstep(-0.1, 0.7, out_);
	high += 0.0065 * exp(-front * front) * smoothstep(0.0, 0.9, ahead);
	high += 0.0060 * exp(-back * back) * smoothstep(0.0, 0.9, -ahead);
	high -= 0.0035 * exp(-between * between) * smoothstep(0.20, 0.28, down) * smoothstep(0.46, 0.36, down);
	return high;
}

void vertex() {
	// The exporter turned the second value round. From here on it is (x, how far behind the middle) as the body was modelled.
	UV2.y = 1.0 - UV2.y;
	float height = UV.y - 2.0;
	bool trunk = 1.0 - UV.y < -0.5;
	covered = -1.0;
	if (shirt >= 0.0) {
		covered = UV.x >= 0.0 ? (shirt - UV.x) * 0.6 : (trunk ? 1.572 + 0.35 * min(UV2.y, 0.06) + 0.8 * max(abs(UV2.x) - 0.062, 0.0) - height : -1.0);
	}
	float leg = trunk ? -1.0 : (1.0 - UV.y - sock) * 0.95;
	vec2 sleeve = UV2.x > 0.0 ? left_leg : right_leg;
	if (!trunk && 1.0 - UV.y > sleeve.x && 1.0 - UV.y < sleeve.y) {
		// A sleeve goes over a sock.
		leg = -1.0;
		VERTEX -= NORMAL * 0.0015;
	}
	if (UV.x >= 0.0) {
		// In a sleeve the arm gives way: cloth and skin bend a little differently.
		vec2 worn = UV2.x > 0.0 ? left_arm : right_arm;
		VERTEX -= NORMAL * 0.0020 * step(worn.x, UV.x) * step(UV.x, worn.y);
	} else if (!trunk) {
		float down = 1.0 - UV.y;
		// The cloth lies on the leg: a thigh that comes up never goes through it.
		VERTEX -= NORMAL * (staff > 0 ? 0.5 : 1.0) * (0.024 * smoothstep(hem - 0.015, hem - 0.055, down) + 0.030 * smoothstep(hem - 0.040, hem - 0.110, down));
		if (staff > 0) {
			// Trousers hang straight down from the knee and end on the shoe.
			VERTEX += NORMAL * (0.030 * smoothstep(hem - 0.10, hem - 0.06, down) - 0.006 * smoothstep(hem, 0.62, down) + 0.006 * smoothstep(0.70, 0.90, down));
		}
	}
	covered = max(covered, min(leg, 1.0));
	VERTEX += NORMAL * 0.0022 * smoothstep(0.0, 0.004, covered);
}

void fragment() {
	bool trunk = 1.0 - UV.y < -0.5;
	vec2 spot = vec2(UV2.x + UV2.y * 0.7, UV.x * 0.62 + UV.y * 0.80);
	float patches = texture(grain, spot * vec2(3.1, 2.3) + luck).r;
	float mottle = texture(grain, spot * vec2(17.0, 13.0) + luck.yx).r;
	// Metres along the skin: round the limb by the way it faces, and down it.
	vec3 fine = texture(pores, vec2(UV2.x + UV2.y, UV.x * 0.62 + UV.y * 0.95 + UV2.y * 0.3) / 0.032).rgb;
	float veins = texture(grain, spot * vec2(6.0, 3.2) + luck).r;
	vec3 skin = tone * mix(vec3(0.92, 0.88, 0.87), vec3(1.05, 1.06, 1.07), patches) * mix(vec3(0.97, 0.95, 0.94), vec3(1.02, 1.04, 1.04), mottle);
	// The sun and the years get to the outside of an arm and the front of a shin, hardly to the inside.
	float outside = UV.x >= 0.0 ? smoothstep(-0.05, 0.05, UV2.y + (UV.x - 0.5) * 0.36) : 0.5;
	skin *= mix(vec3(1.05, 1.04, 1.03), vec3(0.93, 0.89, 0.87), outside * (1.0 - COLOR.g));
	skin *= mix(vec3(1.0), vec3(1.05, 0.90, 0.88), flush * smoothstep(0.52, 0.72, mottle));
	// Veins stand out on the forearm and the back of the hand of a lean man, and there are hairs.
	float vein = smoothstep(0.022, 0.004, abs(veins - 0.5)) * smoothstep(0.50, 0.66, UV.x) * (1.0 - COLOR.g) * (1.0 - COLOR.b);
	skin *= mix(vec3(1.0), vec3(0.88, 0.93, 0.95), vein * 0.7);
	skin *= mix(0.86, 1.05, fine.b);
	// Palms are much the same on everyone, and knuckles, elbows and knees darker and redder.
	skin = mix(skin, mix(tone, vec3(0.62, 0.33, 0.24), 0.55) * mix(0.98, 1.10, fine.b), COLOR.g * 0.85);
	skin *= mix(vec3(1.0), mix(vec3(0.72, 0.66, 0.66), vec3(0.98, 0.76, 0.72), smoothstep(0.15, 0.5, tone.r)), COLOR.b * mix(0.6, 1.0, patches));
	float open = sqrt(clamp(COLOR.r, 0.0, 1.0));
	float cloth = smoothstep(0.0, 0.0015, covered);
	float tape = (UV2.x > 0.0 ? taped.x : taped.y) ? smoothstep(0.55, 0.45, COLOR.a) : 0.0;
	vec3 over = tape > 0.5 ? vec3(0.80, 0.78, 0.74) * mix(0.8, 1.0, mottle) : (trunk || UV.x >= 0.0 ? shirt_color : sock_color) * mix(0.90, 1.05, mottle) * (1.0 - 0.35 * (1.0 - smoothstep(0.010, 0.013, covered)) * smoothstep(0.008, 0.010, covered));
	if (staff == 1 && UV.x >= 0.0) {
		float stripe = UV2.y / 0.040;
		over = mix(vec3(0.72), vec3(0.016), mix(smoothstep(0.20, 0.30, abs(fract(stripe) - 0.5)), 0.5, smoothstep(0.5, 1.2, fwidth(stripe))));
		over = mix(over, vec3(0.016), smoothstep(0.016, 0.014, covered));
	} else if (staff == 2 && trunk && UV.x < 0.0 && abs(UV2.x) < 0.115) {
		over = vec3(0.70);
	}
	float worn = max(cloth, tape);
	vec2 arm_sleeve = UV2.x > 0.0 ? left_arm : right_arm;
	vec2 leg_sleeve = UV2.x > 0.0 ? left_leg : right_leg;
	if (UV.x >= 0.0 && UV.x > arm_sleeve.x && UV.x < arm_sleeve.y) {
		over = arm_color * mix(0.90, 1.05, mottle);
		worn = 1.0;
	} else if (UV.x < 0.0 && !trunk && 1.0 - UV.y > leg_sleeve.x && 1.0 - UV.y < leg_sleeve.y) {
		over = leg_color * mix(0.90, 1.05, mottle);
		worn = 1.0;
	}
	if (UV.x >= 0.0) {
		float high = muscle(UV.x, UV2);
		skin *= 1.0 + 14.0 * min(high, 0.0) + 4.0 * max(high, 0.0);
	}
	ALBEDO = mix(skin * mix(vec3(0.42, 0.33, 0.31), vec3(1.0), open), over * mix(0.45, 1.0, open), worn);
	vec2 lines = (fine.rg - 0.5) * 0.9 * (1.0 - worn) * mix(1.0, 1.7, COLOR.b);
	NORMAL = normalize(NORMAL + TANGENT * (lines.x + (patches - 0.5) * 0.06) + BINORMAL * (lines.y + (mottle - 0.5) * 0.10));
	ROUGHNESS = mix(mix(0.64, 0.46, fine.b) + 0.10 * (mottle - 0.5) - 0.22 * sweat * smoothstep(0.30, 0.65, patches), 0.72, worn);
	BACKLIGHT = BLOOD * (1.0 - worn) * open;
	SPECULAR = (0.34 + 0.15 * sweat) * open;
	SSS_STRENGTH = 0.18 * (1.0 - worn);
}
