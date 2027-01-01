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

// Baseball: how far loose sleeves and trousers stand off the skin, in metres.
uniform float loose_arm = 0.0;
uniform float loose_leg = 0.0;

// A buttoned shirt that closes at the neck: how high its collar goes in front, 0 without one, the shirt under it, and its piping.
uniform float collar = 0.0;
uniform vec3 under_color : source_color = vec3(0.1);
uniform vec3 collar_trim : source_color = vec3(0.1);
uniform float piped = 1.0;
const float CREW = 0.015;

// Batting gloves: 1 when he wears them, the color of the back, of the fingers and strap, and of the palm.
uniform float gloved = 0.0;
uniform vec3 glove_color : source_color = vec3(0.95);
uniform vec3 glove_trim : source_color = vec3(0.1);
uniform vec3 glove_palm : source_color = vec3(0.9);
const float CUFF = 0.935;
const float FINGERS_FROM = 1.205;

varying float covered;
// Football: how much more muscle he shows, and how far down the arm a tight short sleeve lies over it.
uniform float strong = 0.0;
uniform float under_sleeve = 0.0;

// The two long muscles of the forearm with the groove between them, and the edge of the bone behind, in metres.
float forearm(float down, vec2 spot) {
	float round_it = clamp((spot.y + (down - 0.5) * 0.36) / 0.040, -1.2, 1.2);
	float far = (down - 0.62) / 0.13;
	float full = exp(-far * far);
	float groove = round_it - 0.15 + (down - 0.6) * 1.2;
	return 0.0040 * full * smoothstep(0.1, 0.9, abs(groove)) - 0.0035 * full * exp(-groove * groove / 0.05);
}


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

// Tilts a normal as if the surface were raised by some metres.
vec3 raised(vec3 normal, vec3 at, float high) {
	vec3 across = dFdx(at);
	vec3 down = dFdy(at);
	vec3 r1 = cross(down, normal);
	vec3 r2 = cross(normal, across);
	float area = dot(across, r1);
	vec3 slope = sign(area) * (dFdx(high) * r1 + dFdy(high) * r2);
	return normalize(max(abs(area), 1e-12) * normal - slope);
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
	if (collar > 0.0 && trunk) {
		covered = collar + 0.32 * (UV2.y + 0.09) + 0.55 * max(abs(UV2.x) - 0.050, 0.0) - height;
	}
	float leg = trunk ? -1.0 : (1.0 - UV.y - sock) * 0.95;
	vec2 sleeve = UV2.x > 0.0 ? left_leg : right_leg;
	if (!trunk && 1.0 - UV.y > sleeve.x && 1.0 - UV.y < sleeve.y) {
		// A sleeve goes over a sock.
		leg = -1.0;
		VERTEX -= NORMAL * 0.0015;
	}
	if (UV.x >= 0.0) {
		VERTEX += NORMAL * strong * (0.30 * muscle(UV.x, UV2) + 0.35 * forearm(UV.x, UV2));
		VERTEX -= NORMAL * (under_sleeve > 0.0 ? 0.0095 * smoothstep(under_sleeve + 0.030, under_sleeve - 0.005, UV.x) : 0.0);
	}
	if (trunk) {
		// Under the shirt beside the neck he is a little thinner: a thick neck never comes up through the collar.
		VERTEX -= NORMAL * 0.011 * smoothstep(0.078, 0.110, length(UV2 - vec2(0.0, 0.020))) * smoothstep(0.200, 0.160, abs(UV2.x));
	}
	covered = max(covered, min(leg, 1.0));
	VERTEX += NORMAL * 0.0022 * smoothstep(0.0, 0.004, covered);
	if (collar > 0.0 && trunk && covered > 0.0) {
		VERTEX += NORMAL * (0.0010 + 0.0045 * smoothstep(CREW, CREW + 0.004, covered));
	}
	if (UV.x >= 0.0 && covered > 0.0) {
		VERTEX += NORMAL * loose_arm * smoothstep(0.02, 0.22, UV.x);
	}
	if (gloved > 0.5 && UV.x > CUFF - 0.004) {
		// Thin leather, with a thicker strap round the wrist.
		VERTEX += NORMAL * (0.0012 + 0.0022 * smoothstep(CUFF, CUFF + 0.006, UV.x) * smoothstep(1.045, 1.035, UV.x));
	}
	if (loose_leg > 0.0 && !trunk && UV.x < 0.0) {
		float down = 1.0 - UV.y;
		// Thighs like a sprinter's in front and behind, and a full calf.
		float ahead = clamp((0.005 - UV2.y) / 0.06, -1.0, 1.0);
		vec3 meat = (vec3(down) - vec3(0.27, 0.24, 0.63)) / vec3(0.130, 0.120, 0.080);
		meat = exp(-meat * meat);
		VERTEX += NORMAL * (0.016 * meat.x * max(ahead, 0.0) + 0.013 * meat.y * max(-ahead, 0.0) + 0.012 * meat.z * max(-ahead, 0.0));
		VERTEX += NORMAL * loose_leg * smoothstep(sleeve.y, sleeve.y - 0.02, down) * mix(1.10, 0.75, smoothstep(0.10, 0.45, down)) * smoothstep(0.150, 0.225, down);
	}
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
	if (collar > 0.0 && trunk && covered > 0.0) {
		bool ahead = UV2.y < 0.0;
		// The shirt opens a little above its first button.
		float in_ = covered - CREW - (ahead ? 0.020 * smoothstep(0.030, 0.0, abs(UV2.x)) : 0.0);
		vec3 cloth_ = shirt_color * mix(0.95, 1.02, mottle);
		float front = ahead ? smoothstep(0.0225, 0.0215, abs(UV2.x)) * smoothstep(0.0165, 0.0175, abs(UV2.x)) * piped : 0.0;
		cloth_ = mix(cloth_, collar_trim, max(front, smoothstep(0.0095, 0.0085, in_)));
		cloth_ *= 1.0 - (ahead ? 0.38 * smoothstep(0.0012, 0.0006, abs(UV2.x - 0.0165)) : 0.0);
		over = mix(under_color * mix(0.85, 1.0, smoothstep(0.0, 0.003, abs(covered - 0.011))), cloth_, smoothstep(0.0, 0.001, in_));
		over *= 1.0 - 0.45 * smoothstep(0.003, 0.0, abs(in_)) * step(in_, 0.0);
		worn = 1.0;
	}
	float leather = 0.0;
	float grips = 0.0;
	float glove_high = 0.0;
	if (gloved > 0.5 && UV.x > CUFF) {
		float palm = smoothstep(0.42, 0.50, COLOR.g);
		float strap = step(UV.x, 1.04);
		// Across the hand, in metres from its middle: the forefinger is above 0 and the little one below.
		vec2 flat_ = vec2(abs(UV2.x) - 0.5686, UV2.y + 0.2390);
		float wide = dot(flat_, vec2(-0.912, -0.409)) * 1.45;
		float fingers = smoothstep(FINGERS_FROM, FINGERS_FROM + 0.006, UV.x);
		// Ribs over the knuckles, a pad on the back of the hand.
		float ribs = 0.86 + 0.14 * smoothstep(-0.5, 0.2, sin(UV.x * 420.0)) ;
		vec3 back = mix(glove_color, glove_trim * ribs, fingers);
		// Knitted back: ribs of elastic between the bones of the hand, and a seam where the fingers are sewn on.
		float pixel = fwidth(wide);
		float groove = abs(fract(wide / 0.0190 + 0.10) - 0.5) * 0.0190;
		float lines = smoothstep(0.0016 + pixel, 0.0004, groove) * smoothstep(1.075, 1.095, UV.x) * smoothstep(1.185, 1.165, UV.x) * (1.0 - palm);
		float sewn = smoothstep(0.0035 + fwidth(UV.x), 0.0008, abs(UV.x - FINGERS_FROM)) * (1.0 - palm);
		// The palm is a sheet of tacky leather, cut where the hand folds: at every joint of the fingers, and round the ball of the thumb.
		vec3 folds = abs(vec3(UV.x) - vec3(1.165, 1.225, 1.285));
		float cut = smoothstep(0.0050 + fwidth(UV.x), 0.0012, min(folds.x, min(folds.y, folds.z)));
		cut = max(cut, smoothstep(0.0022 + pixel, 0.0006, abs(wide - 0.020 + 0.55 * max(UV.x - 1.070, 0.0))) * smoothstep(1.160, 1.145, UV.x));
		cut *= palm;
		float weave = texture(grain, spot * vec2(260.0, 240.0)).r;
		glove_high = -0.0011 * lines - 0.0008 * sewn - 0.0013 * cut + 0.00016 * weave * palm;
		// Black leather is never quite black out in the light.
		vec3 tacky = max(glove_palm, vec3(0.030)) * mix(0.80, 1.15, mottle);
		back = max(back, vec3(0.020)) * (1.0 - 0.35 * lines - 0.40 * sewn) * mix(0.88, 1.06, weave);
		over = mix(back, tacky * (1.0 - 0.45 * cut), palm);
		grips = palm;
		over = mix(over, glove_trim, strap);
		// A seam on both sides of the strap.
		over *= 1.0 - 0.45 * smoothstep(0.004, 0.001, abs(UV.x - 1.04)) - 0.45 * smoothstep(0.003, 0.0, abs(UV.x - CUFF));
		worn = 1.0;
		leather = 1.0;
	}
	if (UV.x >= 0.0) {
		float high = muscle(UV.x, UV2) * (1.0 + 0.9 * strong) + forearm(UV.x, UV2) * strong * 1.6;
		high = clamp(high, -0.012, 0.012);
		NORMAL = raised(NORMAL, VERTEX, high * 0.7 * strong);
		skin *= 1.0 + 14.0 * (1.0 + strong) * min(high, 0.0) + 4.0 * max(high, 0.0);
	}
	if (leather > 0.0) {
		NORMAL = raised(NORMAL, VERTEX, glove_high);
	}
	ALBEDO = mix(skin * mix(vec3(0.42, 0.33, 0.31), vec3(1.0), open), over * mix(0.45, 1.0, open), worn);
	vec2 lines = (fine.rg - 0.5) * 0.9 * (1.0 - worn) * mix(1.0, 1.7, COLOR.b);
	// The directions can cancel out in a crease, which would light up a whole player red for a moment.
	vec3 bent = NORMAL + TANGENT * (lines.x + (patches - 0.5) * 0.06) + BINORMAL * (lines.y + (mottle - 0.5) * 0.10);
	float much = dot(bent, bent);
	NORMAL = much > 0.01 && much < 100.0 ? bent / sqrt(much) : VIEW;
	ROUGHNESS = mix(mix(0.64, 0.46, fine.b) + 0.10 * (mottle - 0.5) - 0.22 * sweat * smoothstep(0.30, 0.65, patches), 0.72, worn);
	BACKLIGHT = BLOOD * (1.0 - worn) * open;
	ROUGHNESS = mix(ROUGHNESS, mix(0.74, 0.44, grips), leather);
	SPECULAR = mix((0.34 + 0.15 * sweat), mix(0.30, 0.55, grips), leather) * open;
	SSS_STRENGTH = 0.18 * (1.0 - worn);
	// At the edge of a triangle the places can lie outside of it, and a single dot would outshine the whole stadium.
	ALBEDO = clamp(ALBEDO, vec3(0.0), vec3(1.0));
	ROUGHNESS = clamp(ROUGHNESS, 0.04, 1.0);
	SPECULAR = clamp(SPECULAR, 0.0, 1.0);
	BACKLIGHT = clamp(BACKLIGHT, vec3(0.0), vec3(1.0));
	SSS_STRENGTH = clamp(SSS_STRENGTH, 0.0, 1.0);
}
