shader_type spatial;
// Jersey and shorts of every school. What the model stores is described in tools/players/build_players.py, and the
// designs are the ones in Uniforms.DESIGNS.
render_mode cull_disabled;

#include "surface.gdshaderinc"
#include "material.gdshaderinc"

uniform bool is_shorts = false;
uniform int design = 0;
uniform int lines = 2;
// 1 for an official in stripes, 2 for a coach in a suit.
uniform int staff = 0;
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

// What a print closes in, like the middle of a 0: letters to both sides of it.
float between(sampler2D image, vec2 spot, vec2 middle, vec2 size, float way) {
	float left = 0.0;
	float right = 0.0;
	for (int i = 1; i <= 4; i++) {
		vec2 off = vec2(float(i) * 0.052 * size.x, 0.0);
		left = max(left, print_at(image, spot - off, middle, size, way).a);
		right = max(right, print_at(image, spot + off, middle, size, way).a);
	}
	return min(left, right);
}

// How cloth hangs, in metres: long folds that run down and a little round the body, and the pulls across them.
float drape(vec2 at, float depth) {
	vec2 spot = vec2(at.x + (depth > 0.012 ? 0.37 : 0.0), at.y);
	float bends = 0.42 * sin(spot.x * 7.3 + at.y * 4.1 + 1.0) * sin(at.y * 9.7 - spot.x * 5.3);
	float other = 0.38 * sin(spot.x * 11.9 - at.y * 6.7) * sin(at.y * 13.1 + spot.x * 8.9 + 2.0);
	float fall = is_shorts ? smoothstep(1.04, 0.80, at.y) : smoothstep(1.43, 1.25, at.y);
	// Between the legs there is no room for folds.
	fall *= is_shorts ? smoothstep(0.27, 0.17, abs(at.x)) : 1.0;
	float pull = is_shorts ? smoothstep(0.88, 1.03, at.y) : smoothstep(1.33, 1.16, at.y);
	// A fold is a rounded ridge with a wide hollow next to it.
	float one = sin(spot.x * 27.0 + bends * 16.0 + at.y * 3.0);
	float two = sin(spot.x * 17.0 * sign(at.x) - at.y * 33.0 + other * 19.0);
	one = one * abs(one) * clamp(0.55 + other * 2.2, 0.0, 1.0);
	two = two * abs(two) * clamp(0.45 + bends * 2.6, 0.0, 1.0);
	return (one * 0.0062 + other * 0.008) * fall + two * 0.0040 * pull;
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
	}
	return vec3(0.0);
}

void vertex() {
	if (!is_shorts) {
		// Pulled down into the shorts, so that it doesn't puff out over the belt.
		float up = 1.0 - UV.y;
		VERTEX -= NORMAL * 0.014 * smoothstep(1.215, 1.135, up) * smoothstep(1.110, 1.135, up);
		// It hangs from the chest and doesn't stick to him.
		VERTEX += NORMAL * (staff > 0 ? 0.5 : 1.0) * (0.0065 * smoothstep(1.40, 1.27, up) * smoothstep(1.13, 1.22, up) + drape(vec2(UV.x, up), UV2.x) * smoothstep(1.13, 1.20, up));
	} else if (staff > 0) {
		// Trousers are not as wide as shorts.
		VERTEX -= NORMAL * 0.036 * smoothstep(0.94, 0.68, 1.0 - UV.y);
	} else {
		// The legs of it hang down and wave, and don't stand off like a bell.
		float up = 1.0 - UV.y;
		VERTEX += NORMAL * (drape(vec2(UV.x, up), UV2.x) * 1.5 - 0.009 * smoothstep(0.86, 0.66, up));
	}
}

void fragment() {
	vec2 at = vec2(UV.x, 1.0 - UV.y);
	float depth = is_shorts ? UV2.x : UV2.x;
	float across = 1.0 - UV2.y;
	bool front = is_shorts ? UV.x > 0.0 : depth < 0.012;
	// The seam down the side of the jersey is where front and back meet.
	float side = is_shorts ? abs(UV.x) : abs(depth - 0.012) * 1.25;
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
		edge = min(COLOR.g, COLOR.b) * 0.1;
		sewn_on = bands(edge, wide);
	}
	color = mix(color, trim, sewn_on.x);
	color = mix(color, accent, sewn_on.y);

	vec4 ink = vec4(0.0);
	if (!is_shorts && max(look.x, look.y) > 0.02) {
		float ring = front ? max(near(word, at, vec2(0.0, 1.374), vec2(0.262, 0.0983), 1.0), near(number, at, vec2(0.0, 1.258), vec2(0.160, 0.140), 1.0)) : near(number, at, vec2(0.0, 1.315), vec2(0.245, 0.214), -1.0);
		ring = max(ring, front ? between(number, at, vec2(0.0, 1.258), vec2(0.160, 0.140), 1.0) : between(number, at, vec2(0.0, 1.315), vec2(0.245, 0.214), -1.0));
		color = mix(color, base, smoothstep(0.3, 0.7, ring));
	}
	if (is_shorts) {
		if (front && across > 0.0) {
			ink = print_at(mark, at, vec2(0.112, 0.750), vec2(0.072), -1.0);
		} else if (front) {
			ink = vec4(maker_ink, print_at(maker, at, vec2(0.112, 0.742), vec2(0.044), 1.0).a);
		}
	} else if (front) {
		ink = print_at(word, at, vec2(0.0, 1.374), vec2(0.262, 0.0983), 1.0);
		vec4 own = print_at(number, at, vec2(0.0, 1.258), vec2(0.160, 0.140), 1.0);
		ink = own.a > ink.a ? own : ink;
		float made = print_at(maker, at, vec2(-0.082, 1.442), vec2(0.034), 1.0).a;
		ink = made > ink.a ? vec4(maker_ink, made) : ink;
	} else {
		ink = print_at(last_name, at, vec2(0.0, 1.452), vec2(0.250, 0.035), -1.0);
		vec4 own = print_at(number, at, vec2(0.0, 1.315), vec2(0.245, 0.214), -1.0);
		ink = own.a > ink.a ? own : ink;
	}
	if (staff > 0) {
		if (is_shorts && COLOR.g * 0.1 < 0.022) {
			discard;
		}
		ink = vec4(0.0);
		sewn_on = vec2(0.0);
		color = base;
		float belt = is_shorts ? COLOR.b * 0.1 : 9.0;
		color = mix(color, vec3(0.012), band(belt, -1.0, 0.030));
		if (staff == 1 && !is_shorts) {
			float stripe = at.x / 0.052;
			float soft = max(fwidth(stripe), 0.02);
			float black = smoothstep(0.25 - soft * 0.5, 0.25 + soft * 0.5, abs(fract(stripe) - 0.5));
			color = mix(vec3(0.72), vec3(0.016), mix(black, 0.5, smoothstep(0.5, 1.2, soft)));
			color = mix(color, vec3(0.016), band(min(COLOR.g, COLOR.b) * 0.1, -1.0, 0.014) * step(1.40, at.y) * step(abs(at.x), 0.10));
		} else if (staff == 2 && !is_shorts && front) {
			// The shirt and the tie between the lapels, and the button.
			float open = (at.y - 1.20) * 0.36 - abs(at.x);
			color = mix(color, base * 0.55, band(abs(open + 0.030), -1.0, 0.0016) * step(1.20, at.y));
			color = mix(color, base * 0.45, band(abs(at.x - 0.004), -1.0, 0.0014) * step(at.y, 1.20));
			color = mix(color, vec3(0.70), smoothstep(-0.001, 0.001, open));
			color = mix(color, trim, smoothstep(-0.001, 0.001, min(open, 0.021 + (1.47 - at.y) * 0.03 - abs(at.x))));
		}
	}
	if (!is_shorts && at.y < 1.112) {
		// Tucked in, and never seen even when he bends down.
		discard;
	}
	bool inside = !FRONT_FACING;
	// Where the numbering jumps from one side to the other, everything would be squeezed into one triangle.
	bool jumps = fwidth(UV.x) > 4.0 * (length(dFdx(VERTEX)) + length(dFdy(VERTEX)));
	ink *= inside || jumps ? 0.0 : 1.0;
	color = mix(color, ink.rgb, ink.a);

	float seam = is_shorts ? band(side, -1.0, 0.0010) : band(abs(depth - 0.012), -1.0, 0.0009) * smoothstep(1.46, 1.44, at.y);
	color *= 1.0 - 0.30 * seam;
	float sewn = stitch(edge - wide * (is_shorts ? 1.32 : 1.05), at.x + at.y) * (1.0 - ink.a);
	color = mix(color, color * 0.78, sewn * 0.6);

	// No cloth is as white as paper: the folds need room above them.
	color *= mix(1.0, 0.84, smoothstep(0.45, 0.85, min(color.r, min(color.g, color.b))));

	float crease = texture(grain, vec2(at.x * 1.5 + depth, at.y * 0.8)).r;
	NORMAL = raise(NORMAL, VERTEX, crease * 0.0030 + drape(at, depth) * 1.5 + ink.a * 0.0005 - seam * 0.0010 + sewn * 0.0003 + max(sewn_on.x, sewn_on.y) * 0.0008);
	vec3 meshed = NORMAL;
	vec2 real = cover(meshed, VERTEX, vec3(at.x, at.y, depth));
	NORMAL = normalize(mix(meshed, NORMAL, 0.8 * ink.a));
	ALBEDO = color * mix(1.0, real.y, 0.45 * (1.0 - ink.a)) * mix(1.0, occlusion(COLOR.r), is_shorts ? 0.55 : 1.0) * mix(0.93, 1.04, crease) * (1.0 - 0.34 * smoothstep(0.0025, -0.0055, drape(at, depth)) * (1.0 - 0.5 * ink.a)) * (inside ? 0.45 : 1.0);
	ROUGHNESS = mix(0.72, 0.50, ink.a);
	SPECULAR = 0.35;
	RIM = 0.10;
	RIM_TINT = 0.7;
}
