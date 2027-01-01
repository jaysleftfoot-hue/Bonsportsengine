shader_type spatial;
// Jersey and shorts of every school. What the model stores is described in tools/players/build_players.py, and the
// designs are the ones in Uniforms.DESIGNS.
render_mode cull_disabled;

#include "surface.gdshaderinc"
#include "material.gdshaderinc"

uniform bool is_shorts = false;
uniform int design = 0;
// A baseball shirt or trousers: buttons, a belt, and no print on the trousers.
uniform bool baseball = false;
// Whether there is piping down the front.
uniform bool piped = true;
// Real cut and sewn clothes instead of the ones made for another sport.
uniform bool tailored = false;
// A football shirt over shoulder pads: a big number in front, stripes on the sleeves, no buttons.
uniform bool football = false;
uniform vec3 belt_color : source_color = vec3(0.02);
uniform int lines = 2;
uniform vec3 base : source_color = vec3(0.9);
uniform vec3 trim : source_color = vec3(0.1, 0.2, 0.5);
uniform vec3 accent : source_color = vec3(1.0, 0.7, 0.1);
uniform sampler2D word : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform sampler2D number : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform sampler2D last_name : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
// The company that made it, in white.
uniform sampler2D maker : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform vec3 maker_ink : source_color = vec3(0.1);
uniform sampler2D mark : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;

// A print of this size round a middle, in metres. way is -1 where the cloth is seen from behind.
vec4 print_at(sampler2D image, vec2 spot, vec2 middle, vec2 size, float way) {
	vec2 uv = vec2((spot.x - middle.x) * way, middle.y - spot.y) / size + 0.5;
	vec4 found = texture(image, clamp(uv, 0.0, 1.0));
	return all(greaterThan(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0))) ? found : vec4(0.0);
}

// How much of a picture is within a few millimetres, for the ring of plain cloth that letters get on a loud design.
float near(sampler2D image, vec2 spot, vec2 middle, vec2 size, float way) {
	float most = 0.0;
	for (int i = 0; i < 8; i++) {
		float turn = float(i) * 0.7854;
		most = max(most, print_at(image, spot + vec2(cos(turn), sin(turn)) * 0.0065, middle, size, way).a);
	}
	return most;
}

// Trim along an edge: one wide band, or bands with gaps. off is the distance to the edge. Returns (trim, accent).
vec2 bands(float off, float wide) {
	float t = off / wide;
	if (lines == 0) {
		return vec2(band(t, -1.0, 0.45), 0.0);
	} else if (lines == 1) {
		return vec2(band(t, -1.0, 1.0), 0.0);
	} else if (lines == 2) {
		return vec2(band(t, -1.0, 0.62), band(t, 0.62, 1.0));
	}
	return vec2(max(band(t, -1.0, 0.40), band(t, 0.95, 1.30)), band(t, 0.40, 0.95));
}

float zigzag(float x, float size) {
	return abs(fract(x / size) - 0.5) * 2.0 * size;
}

// The design. at is (round the body, height) on the jersey and (round the leg from the seam, height) on the shorts, and
// side is how far it is to the outer seam. Returns (trim, accent, shade of the base).
vec3 pattern(vec2 at, float side, bool front) {
	float up = at.y;
	if (design == 1) {
		return vec3(band(side, -1.0, 0.040), band(side, 0.040, 0.052), 0.0);
	} else if (design == 2) {
		return vec3(band(abs(fract(at.x / 0.032) - 0.5), -1.0, 0.045) * 0.9, 0.0, 0.0);
	} else if (design == 3) {
		float point = is_shorts ? 9.0 : up - (1.245 + abs(at.x) * 0.55);
		return vec3(band(point, -0.050, 0.0), band(point, -0.075, -0.060), 0.0);
	} else if (design == 4) {
		float across = is_shorts ? 9.0 : up - 1.19 - at.x * (front ? 0.95 : -0.95);
		return vec3(band(across, -0.055, 0.055), max(band(across, 0.055, 0.072), band(across, -0.072, -0.055)), 0.0);
	} else if (design == 5) {
		float level = is_shorts ? 9.0 : up;
		return vec3(band(level, 1.145, 1.205), max(band(level, 1.215, 1.227), band(level, 1.123, 1.135)), 0.0);
	} else if (design == 6) {
		float low = is_shorts ? smoothstep(0.86, 0.62, up) : smoothstep(1.24, 1.06, up);
		return vec3(is_shorts ? smoothstep(0.98, 0.66, up) : low * 0.0 + smoothstep(1.28, 1.08, up) * 0.0, 0.0, 0.0);
	} else if (design == 7) {
		float yoke = is_shorts ? 9.0 : up - 1.415 - 0.10 * abs(at.x);
		return is_shorts ? vec3(band(side, -1.0, 0.030), 0.0, 0.0) : vec3(band(yoke, 0.0, 3.0), band(yoke, -0.012, 0.0), 0.0);
	} else if (design == 8) {
		float wide = is_shorts ? 0.030 + 0.075 * smoothstep(1.05, 0.60, up) : 0.012 + 0.075 * smoothstep(1.12, 1.38, up);
		return vec3(band(side, -1.0, wide), band(side, wide, wide + 0.010), 0.0);
	} else if (design == 9) {
		return vec3(0.0, 0.0, band(fract(up / 0.076), 0.0, 0.5) * 0.10);
	} else if (design == 10) {
		vec2 cell = abs(fract(at / vec2(0.044, 0.072)) - 0.5);
		return vec3(band(side, -1.0, 0.022), 0.0, band(cell.x + cell.y, -1.0, 0.34) * 0.11);
	} else if (design == 11) {
		return vec3(band(side, -1.0, 0.018), max(band(side, 0.026, 0.036), 0.0), 0.0);
	} else if (design == 12) {
		float bolt = side - 0.022 - zigzag(up, 0.13) * 0.30;
		return vec3(band(bolt, -1.0, 0.0), band(bolt, 0.0, 0.010), 0.0);
	} else if (design == 13) {
		float wave = side - 0.034 - 0.016 * sin(up * 48.0);
		return vec3(band(wave, -1.0, 0.0), band(wave, 0.010, 0.020), 0.0);
	} else if (design == 14) {
		// The stripes of football officials.
		return vec3(is_shorts ? 0.0 : band(abs(fract(at.x / 0.088) - 0.5), -1.0, 0.25), 0.0, 0.0);
	}
	return vec3(0.0);
}

// Folds that run along one way and die out at both ends. at is in folds across and along.
float folds(vec2 at, float seed) {
	float bends = sin(at.y * 2.3 + at.x * 0.9 + seed * 31.0) * 0.30 + sin(at.y * 1.1 - at.x * 1.7 + seed * 57.0) * 0.28;
	float wave = sin((at.x + bends) * 6.2832) * 0.5 + 0.5;
	float lives = smoothstep(-0.5, 0.9, sin(at.x * 2.1 + at.y * 1.9 + seed * 43.0) + sin(at.x * 0.9 - at.y * 2.7 + seed * 71.0) * 0.8);
	return wave * wave * lives;
}

// How cut and sewn cloth hangs, as a height in metres: gathered over the belt, drawn from the arms, stacked at knee and shoe.
float drape(vec2 at, float depth, float across, bool front) {
	float high = 0.0;
	if (!is_shorts) {
		float round_him = at.x + (front ? 0.0 : 0.6);
		high += folds(vec2(round_him / 0.034, at.y / 0.12), 0.13) * smoothstep(1.27, 1.10, at.y) * 0.0060;
		float out_from = abs(at.x) - 0.17;
		vec2 slant = vec2(at.y * 0.80 + out_from * (front ? 0.95 : 0.6), out_from);
		high += folds(slant / vec2(0.052, 0.16), 0.41) * smoothstep(0.02, 0.10, abs(at.x)) * smoothstep(1.16, 1.25, at.y) * smoothstep(1.47, 1.38, at.y) * 0.0055;
	} else {
		float leg = at.x + depth;
		// From the crotch outwards, across the front and the back of the knee, and above the shoe.
		high += folds(vec2((at.y * 0.45 - leg * 0.95) / 0.040, at.y / 0.15), 0.23) * smoothstep(0.66, 0.80, at.y) * smoothstep(1.06, 0.94, at.y) * (front ? smoothstep(0.03, 0.09, leg) * smoothstep(0.30, 0.20, leg) : 0.5) * 0.0042;
		high += folds(vec2((leg + at.y * 0.12) / 0.046, at.y / 0.20), 0.91) * smoothstep(0.84, 0.66, at.y) * smoothstep(0.40, 0.55, at.y) * 0.0040;
		high += folds(vec2((at.y + leg * 0.35) / 0.036, leg / 0.10), 0.57) * smoothstep(0.38, 0.45, at.y) * smoothstep(0.62, 0.54, at.y) * 0.0036;
		high += folds(vec2((at.y - leg * 0.25) / 0.028, leg / 0.09), 0.77) * smoothstep(0.30, 0.16, at.y) * 0.0045;
		// Smooth at the seam inside the leg, where the numbering starts again.
		high *= smoothstep(0.285, 0.225, abs(at.x));
	}
	return high;
}

void vertex() {
	if (is_shorts && baseball && !tailored) {
		// Trousers don't flare like shorts do: around each thigh they are as wide as the leg, and their end goes inside it.
		float up = 1.0 - UV.y;
		float across = 1.0 - UV2.y;
		vec2 off = vec2(abs(across) - 0.112, -UV2.x + 0.010);
		float wide = mix(0.150, 0.098, smoothstep(1.02, 0.865, up));
		VERTEX -= NORMAL * max(length(off) - wide, 0.0) * smoothstep(1.04, 0.95, up);
	}
	if (!is_shorts && !tailored) {
		// Pulled down into the shorts, so that it doesn't puff out over the belt.
		float up = 1.0 - UV.y;
		VERTEX -= NORMAL * 0.016 * smoothstep(1.125, 1.175, up) * smoothstep(1.32, 1.21, up);
	}
}

void fragment() {
	vec2 at = vec2(UV.x, 1.0 - UV.y);
	float depth = is_shorts ? UV2.x : UV2.x;
	float across = 1.0 - UV2.y;
	bool front = is_shorts ? UV.x > 0.0 : depth < 0.012;
	// The seam down the side of the jersey is where front and back meet.
	float side = is_shorts ? abs(UV.x) : abs(depth - 0.012) * 1.25;
	if (football && is_shorts && fwidth(UV.x) > 4.0 * (length(dFdx(VERTEX)) + length(dFdy(VERTEX)))) {
		// On the inside of the leg the numbering jumps, and the stripe would be squeezed in there.
		side = 1.0;
	}
	vec3 look = pattern(at, side, front);
	vec3 color = base * (1.0 - look.z * (dot(base, vec3(0.33)) > 0.25 ? 1.0 : -4.0));
	if (design == 6) {
		// The fade is printed as dots that grow.
		float share = is_shorts ? smoothstep(0.66, 0.98, at.y) : smoothstep(1.34, 1.08, at.y);
		vec2 dots = fract(at / 0.0085 + vec2(floor(at.y / 0.0085) * 0.5, 0.0)) - 0.5;
		float near = smoothstep(0.0, 0.0025, fwidth(at.y));
		look.x = mix(smoothstep(-0.08, 0.08, share * 0.86 - length(dots)), clamp(share * 1.05 - 0.05, 0.0, 1.0), near);
	}
	color = mix(color, trim, look.x);
	color = mix(color, accent, look.y);

	// The edges, which are sewn on.
	float wide = design == 11 ? 0.030 : 0.019;
	float edge = 9.0;
	vec2 sewn_on = vec2(0.0);
	if (is_shorts) {
		edge = COLOR.g * 0.1;
		sewn_on = design == 1 || design == 8 ? vec2(0.0) : bands(edge, wide * 1.25);
		float belt = COLOR.b * 0.1;
		sewn_on = max(sewn_on, vec2(band(belt, -1.0, 0.034), 0.0));
		edge = min(edge, belt);
	} else {
		edge = (baseball ? COLOR.g : min(COLOR.g, COLOR.b)) * 0.1;
		sewn_on = bands(edge, wide);
	}
	if (baseball && !is_shorts) {
		// Piping round the collar and the sleeves.
		sewn_on = football ? vec2(band(COLOR.g * 0.1, -1.0, 0.013), 0.0) : tailored ? vec2(max(band(COLOR.g * 0.1, 0.004, 0.012), band(COLOR.b * 0.1, 0.012, 0.022)) * (piped ? 1.0 : 0.0), 0.0) : vec2(0.0);
	}
	color = mix(color, trim, sewn_on.x);
	color = mix(color, accent, sewn_on.y);

	vec4 ink = vec4(0.0);
	if (baseball && is_shorts) {
		color = base;
		color = mix(color, belt_color, tailored ? 0.0 : band(COLOR.b * 0.1, -1.0, 0.040));
		color = mix(color, trim, band(side, -1.0, football ? 0.024 : 0.007) * (piped ? 1.0 : 0.0));
		color = mix(color, accent, football && piped ? band(side, -1.0, 0.009) : 0.0);
	}
	if (football && !is_shorts) {
		// Three rings round the sleeve.
		float ringed = 1.0 - UV2.y;
		color = mix(color, trim, band(ringed, 0.205, 0.275));
		color = mix(color, accent, band(ringed, 0.228, 0.252));
	}
	if (!is_shorts && max(look.x, look.y) > 0.02) {
		float ring = front ? max(near(word, at, vec2(0.0, 1.374), vec2(0.262, 0.0983), 1.0), near(number, at, vec2(0.0, 1.258), vec2(0.160, 0.140), 1.0)) : near(number, at, vec2(0.0, 1.315), vec2(0.245, 0.214), -1.0);
		color = mix(color, base, smoothstep(0.3, 0.7, ring));
	}
	if (is_shorts && baseball) {
		ink = vec4(0.0);
	} else if (is_shorts) {
		if (front && across > 0.0) {
			ink = print_at(mark, at, vec2(0.112, 0.750), vec2(0.072), -1.0);
		} else if (front) {
			ink = vec4(maker_ink, print_at(maker, at, vec2(0.112, 0.742), vec2(0.044), 1.0).a);
		}
	} else if (front) {
		ink = baseball ? print_at(word, at, vec2(0.0, 1.452), vec2(0.285, 0.1074), 1.0) : print_at(word, at, vec2(0.0, 1.374), vec2(0.262, 0.0983), 1.0);
		vec4 own = print_at(number, at, vec2(0.0, 1.258), vec2(0.160, 0.140), 1.0);
		if (baseball) {
			own = print_at(number, at, vec2(0.078, 1.348), vec2(0.100, 0.087), 1.0);
		}
		ink = own.a > ink.a ? own : ink;
		if (football) {
			ink = print_at(number, at, vec2(0.0, 1.412), vec2(0.294, 0.196), 1.0);
		}
		float made = print_at(maker, at, vec2(-0.082, 1.442), vec2(0.034), 1.0).a;
		ink = made > ink.a && !baseball ? vec4(maker_ink, made) : ink;
	} else {
		// On a baseball shirt the name goes right under the yoke, in letters as tall as on real ones, and the number close below it.
		ink = football ? print_at(last_name, at, vec2(0.0, 1.505), vec2(0.340, 0.048), -1.0) : baseball ? print_at(last_name, at, vec2(0.0, 1.512), vec2(0.370, 0.052), -1.0) : print_at(last_name, at, vec2(0.0, 1.452), vec2(0.250, 0.035), -1.0);
		vec4 own = football ? print_at(number, at, vec2(0.0, 1.352), vec2(0.366, 0.244), -1.0) : print_at(number, at, vec2(0.0, baseball ? 1.370 : 1.315), vec2(0.245, 0.214), -1.0);
		ink = own.a > ink.a ? own : ink;
	}
	if (tailored && !is_shorts) {
		ink *= step(1.0 - UV2.y, 0.03);
	}
	if (football && !is_shorts) {
		// The small number on top of each shoulder, read from the side.
		float along = 1.0 - UV2.y;
		float upper = step(1.585 - 0.42 * along, at.y);
		vec4 small = print_at(number, vec2((depth - 0.026) * sign(UV.x), -along), vec2(0.0, -0.122), vec2(0.100, 0.112), 1.0);
		ink = mix(ink, small, small.a * upper * step(0.03, along));
	}
	if (is_shorts && baseball && !tailored && at.y < 0.850) {
		// The legs of the trousers are drawn with the skin.
		discard;
	}
	if (!is_shorts && football && at.y < 1.088) {
		// Under the belt.
		discard;
	}
	if (!is_shorts && !tailored && at.y < 1.112) {
		// Tucked in, and never seen even when he bends down.
		discard;
	}
	if (baseball && !football && !is_shorts && front) {
		// The strip with the buttons, sewn on both sides, with piping where the team has it.
		color = mix(color, trim, piped ? band(abs(at.x), 0.0175, 0.0225) : 0.0);
		color *= 1.0 - 0.38 * band(abs(at.x - 0.0165), -1.0, 0.0011);
		color *= 1.0 - 0.16 * smoothstep(0.010, 0.0, at.x - 0.0165) * step(0.0165, at.x);
		float button = length(vec2(at.x, (fract(at.y / 0.085) - 0.5) * 0.085));
		vec3 horn = mix(vec3(0.80), vec3(0.45), smoothstep(0.0035, 0.0058, button));
		color = mix(color, horn, smoothstep(0.0066, 0.0056, button));
		color *= 1.0 - 0.5 * smoothstep(0.0012, 0.0006, abs(button - 0.0068));
	}
	// The inside of a shirt is dark at its openings. Anywhere else it is a fold under the arm.
	bool inside = !FRONT_FACING;
	// Where the numbering jumps from one side to the other, everything would be squeezed into one triangle.
	bool jumps = fwidth(UV.x) > 4.0 * (length(dFdx(VERTEX)) + length(dFdy(VERTEX)));
	ink *= inside || jumps ? 0.0 : 1.0;
	color = mix(color, ink.rgb, ink.a);

	float seam = is_shorts ? band(side, -1.0, 0.0010) : band(abs(depth - 0.012), -1.0, 0.0009) * smoothstep(1.46, 1.44, at.y);
	color *= 1.0 - 0.30 * seam;
	float sewn = baseball && !is_shorts ? 0.0 : stitch(edge - wide * (is_shorts ? 1.32 : 1.05), at.x + at.y) * (1.0 - ink.a);
	color = mix(color, color * 0.78, sewn * 0.6);

	float crease = texture(grain, vec2(at.x * 1.5 + depth, at.y * 0.8)).r;
	float hangs = tailored ? drape(at, depth, across, front) : 0.0;
	NORMAL = raise(NORMAL, VERTEX, hangs * 1.5 + crease * 0.0022 + ink.a * 0.0005 - seam * 0.0010 + sewn * 0.0003 + max(sewn_on.x, sewn_on.y) * 0.0008);
	vec3 meshed = NORMAL;
	vec2 real = cover(meshed, VERTEX, vec3(at.x, at.y, depth));
	NORMAL = normalize(mix(meshed, NORMAL, 0.8 * ink.a));
	ALBEDO = color * mix(1.0, real.y, 0.45 * (1.0 - ink.a)) * occlusion(COLOR.r) * (baseball && !is_shorts ? mix(0.55, 1.0, smoothstep(0.42, 0.80, COLOR.r)) : 1.0) * mix(0.96, 1.03, crease) * (tailored ? (baseball ? 0.77 + min(hangs * 36.0, 0.20) : 0.90 + min(hangs * 26.0, 0.12)) : 1.0) * (inside ? (baseball ? (is_shorts ? 0.85 : mix(0.45, 0.92, smoothstep(0.025, 0.060, edge))) : (football ? 0.75 : 0.45)) : 1.0);
	ROUGHNESS = football ? mix(0.86, 0.68, ink.a) : mix(0.72, 0.50, ink.a);
	SPECULAR = football ? 0.22 : 0.35;
	RIM = football ? 0.12 : 0.25;
	RIM_TINT = 0.7;
}
