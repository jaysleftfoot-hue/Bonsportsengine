shader_type spatial;
// The shirt and the trousers of a team in pads: what is sewn, woven, printed and dirty on them. The shapes themselves and what the
// models store are made in tools/body/build_pads.py. All sizes are metres on the man as he was modelled.
render_mode cull_disabled;

#include "res://watch/players/surface.gdshaderinc"
#include "res://watch/players/material.gdshaderinc"

uniform bool is_shorts = false;
// Whether the trousers have a stripe.
uniform bool piped = true;
uniform vec3 base : source_color = vec3(0.9);
uniform vec3 trim : source_color = vec3(0.1, 0.2, 0.5);
uniform vec3 accent : source_color = vec3(1.0, 0.7, 0.1);
uniform sampler2D number : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform sampler2D last_name : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
// How dirty he is, from 0 to 1, and a number of his own that puts the stains somewhere else on every man.
uniform float dirt = 0.0;
uniform float luck = 0.0;

// The pads in the trousers, as in build_pads.py: middle, half the size, taper.
const vec2 THIGH_AT = vec2(0.140, 0.822);
const vec2 THIGH_HALF = vec2(0.064, 0.092);
const vec2 KNEE_AT = vec2(0.149, 0.612);
const vec2 KNEE_HALF = vec2(0.062, 0.068);

vec4 print_at(sampler2D image, vec2 spot, vec2 middle, vec2 size, float way) {
	vec2 uv = vec2((spot.x - middle.x) * way, middle.y - spot.y) / size + 0.5;
	vec4 found = texture(image, clamp(uv, 0.0, 1.0));
	return all(greaterThan(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0))) ? found : vec4(0.0);
}

// How far outside of a pad a spot is, in metres, along the cloth. Below 0 it is on the pad.
float pad(vec2 at, vec2 middle, vec2 half_, float taper) {
	float up = (at.y - middle.y) / half_.y;
	float side = (at.x - middle.x) / (half_.x * (1.0 + taper * clamp(up, -1.0, 1.0)));
	return (pow(pow(abs(side), 2.5) + pow(abs(up), 2.5), 0.4) - 1.0) * 0.5 * (half_.x + half_.y) * 0.9;
}

// Open mesh: (how much of a hole is here, its height in metres). Too far away to see single holes it is only darker.
vec2 holes(vec2 at, float size) {
	vec2 cell = at / vec2(size, size * 0.866);
	float row = floor(cell.y);
	vec2 in_cell = vec2(fract(cell.x + 0.5 * mod(row, 2.0)), fract(cell.y)) - 0.5;
	float far = length(in_cell * vec2(1.0, 0.866));
	float blur = max(fwidth(at.x), fwidth(at.y)) / size;
	float hole = smoothstep(0.34 + blur, 0.26 - blur * 0.5, far);
	float fades = smoothstep(0.28, 0.65, blur);
	return vec2(mix(hole, 0.20, fades), -hole * (1.0 - fades) * 0.0006);
}

// A seam: pressed in along the line, with a row of thread on both sides. Returns (how dark, height, thread).
vec3 seam(float off, float along, float apart) {
	float blur = fwidth(off);
	float pressed = 1.0 - smoothstep(0.0006, 0.0024 + blur, abs(off));
	float thread = max(stitch(off - apart, along), stitch(off + apart, along));
	float there = min(1.0, 0.0030 / max(blur, 1e-5));
	return vec3(pressed * there, -pressed * 0.0011 * there, thread);
}

// Ridges that run out from a point, as cloth is pulled from there. from is the way to this spot, in metres. They are long, few and not
// equally strong.
float pulls(vec2 from, float seed, float tight) {
	float far = length(from);
	float turn = atan(from.x, -from.y);
	float bends = 0.10 * sin(far * 17.0 + seed * 40.0) + 0.05 * sin(far * 41.0 + seed * 13.0);
	float wave = (turn + bends) * tight + seed * 9.0;
	float ridge = 0.5 + 0.5 * sin(wave + 0.55 * sin(wave));
	float strong = 0.55 + 0.45 * sin(wave * 0.37 + seed * 25.0);
	return ridge * ridge * strong;
}

// Folds across something: u runs over them and v along them, both counted in folds.
float folds(vec2 at, float seed) {
	float bends = sin(at.y * 2.3 + at.x * 0.9 + seed * 31.0) * 0.26 + sin(at.y * 1.1 - at.x * 1.7 + seed * 57.0) * 0.22;
	float wave = 0.5 + 0.5 * sin((at.x + bends) * 6.2832);
	float lives = smoothstep(-0.4, 0.9, sin(at.x * 2.1 + at.y * 1.9 + seed * 43.0));
	return wave * wave * lives;
}

void fragment() {
	vec2 at = vec2(UV.x, 1.0 - UV.y);
	float depth = UV2.x;
	// Where the numbering jumps from one side to the other, a whole pattern would be squeezed into one triangle.
	bool jumps = fwidth(UV.x) > 4.0 * (length(dFdx(VERTEX)) + length(dFdy(VERTEX)));
	bool inside = !FRONT_FACING;
	vec3 color = base;
	vec4 ink = vec4(0.0);
	float high = 0.0;
	float dark = 0.0;
	float thread = 0.0;
	float mesh = 0.0;
	float wrinkled = 0.0;
	float stained = 0.0;
	vec3 spot;
	if (is_shorts) {
		float across = 1.0 - UV2.y;
		float turn = jumps ? 0.298 : at.x;
		spot = vec3(across, at.y, depth);
		float hem = COLOR.g * 0.1;
		float waist = COLOR.b * 0.1;
		float side = abs(turn);
		// The pads: stitched round, and standing out with a clear edge.
		float thigh = pad(vec2(turn, at.y), THIGH_AT, THIGH_HALF, 0.16);
		float knee = pad(vec2(turn, at.y), KNEE_AT, KNEE_HALF, 0.06);
		float near = min(thigh, knee);
		vec3 round_ = seam(near - 0.0035, turn * 1.2 + at.y, 0.0035);
		high += 0.0010 * smoothstep(0.0015, -0.0140, near);
		// The side stripe is a strip of its own, from the belt to the hem.
		if (piped) {
			float strip = band(side, -1.0, 0.024);
			color = mix(color, trim, strip);
			color = mix(color, accent, band(side, -1.0, 0.0095));
			color = mix(color, base, band(side, 0.0095, 0.0118));
			high += strip * 0.0007;
			dark += 0.5 * band(abs(side - 0.0250), -1.0, 0.0008);
			thread += 0.7 * stitch(side - 0.0272, at.y);
		} else {
			vec3 plain = seam(side, at.y, 0.003);
			dark += 0.5 * plain.x; high += plain.y; thread += plain.z;
		}
		// A seam from the hip down into the groin, the fly, the one up the back, the one inside the leg, and the waistband.
		vec3 hip = seam((at.y - (1.050 - 0.85 * (turn - 0.030) - 1.2 * (turn - 0.030) * (turn - 0.030))) * 0.75, turn, 0.0028) * step(0.027, turn) * smoothstep(0.235, 0.215, turn) * smoothstep(0.046, 0.050, waist);
		bool front = depth < 0.02;
		float middle = front ? seam(across, at.y, 0.004).x * step(0.965, at.y) : 0.0;
		float fly = front ? stitch(length(vec2(across - 0.004, min(at.y - 1.045, 0.0))) - 0.024, at.y) * step(-0.004, across) : 0.0;
		float back = front ? 0.0 : seam(across, at.y, 0.003).x * step(0.930, at.y);
		float leg = jumps ? 0.0 : band(0.298 - side, -1.0, 0.0012);
		vec3 top = seam(waist - 0.046, at.x, 0.0025);
		vec3 end = seam(hem - 0.019, at.x, 0.0020);
		dark += 0.55 * (round_.x + hip.x + middle + back + top.x + end.x) + 0.35 * leg;
		high += round_.y + hip.y - 0.0009 * (middle + back) + top.y + end.y;
		thread += round_.z + hip.z + fly + top.z + end.z;
		// Ribs in the elastic of the hem.
		high += 0.00035 * sin(turn * 2100.0) * smoothstep(0.018, 0.016, hem) * smoothstep(0.0011, 0.0005, fwidth(turn));
		// Behind the knee and on the inside of the leg below it there is open mesh.
		float airy = max(abs(abs(turn) - 0.190) / 0.062, abs(at.y - 0.590) / 0.095 + 0.35 * pow(abs(abs(turn) - 0.190) / 0.062, 2.0)) - 1.0;
		airy = turn < 0.0 ? airy * 0.06 : 1.0;
		mesh = smoothstep(0.001, -0.001, airy);
		vec3 sewn_in = seam(airy, at.y + turn, 0.0025);
		dark += 0.5 * sewn_in.x; high += sewn_in.y; thread += sewn_in.z;
		// Cloth folds where he bends: across the back of the knee, round the knee pad, out of the groin and under the seat.
		float behind = jumps ? 0.0 : smoothstep(-0.035, -0.085, turn);
		wrinkled += 0.0030 * behind * folds(vec2((at.y + 0.22 * abs(turn + 0.15)) / 0.030, (turn + 0.15) / 0.11), 0.57 + luck) * smoothstep(0.505, 0.550, at.y) * smoothstep(0.705, 0.640, at.y);
		float free = smoothstep(0.000, 0.012, near);
		vec2 groin = vec2(abs(across) - 0.040, at.y - 0.955);
		wrinkled += 0.0034 * (front ? 1.0 : 0.6) * free * pulls(vec2(groin.y, -groin.x), 0.21 + luck * 0.3, 9.0) * smoothstep(0.020, 0.055, length(groin)) * smoothstep(0.150, 0.080, length(groin)) * smoothstep(0.050, 0.065, waist);
		wrinkled += 0.0016 * free * (1.0 - behind) * folds(vec2((at.y - 0.3 * side) / 0.021, turn / 0.10), 0.83 + luck) * smoothstep(0.475, 0.495, at.y) * smoothstep(0.560, 0.530, at.y);
		stained = 1.1 * smoothstep(0.045, -0.025, knee) + 0.35 * smoothstep(0.030, -0.050, thigh) + 0.55 * smoothstep(0.150, 0.03, length(vec2(at.y - 0.990, turn + 0.10))) + 0.30 * smoothstep(0.55, 0.47, at.y);
	} else {
		float along = 1.0 - UV2.y;
		bool front = depth < 0.012;
		float side = abs(depth - 0.012) * 1.25;
		float on_arm = smoothstep(0.015, 0.035, along);
		spot = vec3(at.x + along * 0.32 * sign(at.x), at.y, depth);
		if (at.y < 1.120) {
			// Under the belt.
			discard;
		}
		float collar = COLOR.g * 0.1;
		float cuff = COLOR.b * 0.1;
		float hard = COLOR.a;
		// Three rings round the sleeve, above its cuff.
		color = mix(color, trim, band(along, 0.158, 0.300) * smoothstep(0.0240, 0.0240 + max(fwidth(cuff), 0.0005), cuff));
		color = mix(color, accent, band(along, 0.177, 0.200));
		// Open mesh under the arms and down the sides, wide at the top and narrow at the belt.
		float wide = 0.046 + 0.026 * smoothstep(1.25, 1.40, at.y);
		float airy = max(side - wide, (at.y - 1.462) * 1.2) + 2.0 * on_arm;
		mesh = smoothstep(0.001, -0.001, airy);
		vec3 panel = seam(airy, at.y, 0.0030);
		// The sleeves are cut up to the neck: a seam from the collar to the arm in front and behind.
		float cut = (at.y - mix(1.665, 1.455, smoothstep(0.060, 0.168, abs(at.x)))) * 0.72;
		vec3 raglan = seam(cut, at.x, 0.0030) * (1.0 - on_arm) * smoothstep(0.060, 0.066, abs(at.x)) * smoothstep(0.185, 0.165, abs(at.x));
		vec3 neck = seam(collar - 0.0150, at.x * 1.6, 0.0) * step(1.40, at.y);
		vec3 end = seam(cuff - 0.0165, depth, 0.0) * on_arm;
		dark += 0.55 * (panel.x + raglan.x + neck.x + end.x);
		high += panel.y + raglan.y + neck.y + end.y;
		thread += panel.z + raglan.z + stitch(collar - 0.0178, at.x * 1.6) * step(1.40, at.y) + stitch(cuff - 0.0192, depth) * on_arm;
		// The collar is a knitted band of its own colour and thickness, the cuff one in the colour of the shirt.
		float ring = smoothstep(0.0156, 0.0144, collar) * step(1.40, at.y);
		color = mix(color, trim, ring);
		high += 0.0012 * ring + 0.0006 * smoothstep(0.0170, 0.0160, cuff) * on_arm;
		high += 0.0003 * sin(collar * 3200.0) * ring * smoothstep(0.0008, 0.0004, fwidth(collar));
		if (front) {
			ink = print_at(number, at, vec2(0.0, 1.418), vec2(0.300, 0.200), 1.0);
		} else {
			ink = print_at(last_name, at, vec2(0.0, 1.520), vec2(0.340, 0.048), -1.0);
			vec4 own = print_at(number, at, vec2(0.0, 1.366), vec2(0.366, 0.244), -1.0);
			ink = own.a > ink.a ? own : ink;
		}
		ink *= step(along, 0.03);
		// The small number on top of each shoulder, read from the side.
		float upper = step(1.585 - 0.42 * along, at.y);
		vec4 small = print_at(number, vec2((depth - 0.026) * sign(UV.x), -along), vec2(0.0, -0.096), vec2(0.100, 0.100), 1.0);
		ink = mix(ink, small, small.a * upper * step(0.03, along));
		ink *= inside || jumps ? 0.0 : 1.0;
		// A tight shirt is pulled from under the arm down to the other side of the belt, and gathers a little where it goes in.
		vec2 pit = vec2(abs(at.x) - (front ? 0.205 : 0.215), at.y - 1.455);
		wrinkled += 0.0105 * pulls(pit, (front ? 0.33 : 0.71) + 0.17 * step(0.0, at.x) + luck * 0.5, 17.0) * smoothstep(0.035, 0.090, length(pit)) * smoothstep(0.340, 0.170, length(pit)) * smoothstep(0.085, 0.0, abs(at.x) - 0.150) * (1.0 - 0.80 * hard) * (1.0 - on_arm) * smoothstep(1.500, 1.440, at.y);
		wrinkled += 0.0068 * folds(vec2((at.x + 0.30 * (at.y - 1.15)) / 0.040, (at.y - 1.15) / 0.13), 0.13 + luck) * smoothstep(1.225, 1.150, at.y) * (1.0 - on_arm);
		// Between two pads, and where the sleeve comes out from under one.
		wrinkled += 0.0022 * on_arm * (1.0 - hard) * folds(vec2(along / 0.035, depth / 0.10), 0.47 + luck) * smoothstep(0.155, 0.120, along);
		stained = 0.55 * smoothstep(1.30, 1.16, at.y) + 0.34 * on_arm + 0.25 * hard;
	}
	vec2 open = holes(vec2(at.x + depth * 1.3, at.y), 0.0052) * mesh * (1.0 - ink.a);
	color *= 1.0 - 0.06 * mesh;
	color = mix(color, color * 0.34, open.x);
	color = mix(color, ink.rgb, ink.a);
	color *= 1.0 - 0.34 * min(dark, 1.0) * (1.0 - ink.a);
	thread = min(thread, 1.0) * (1.0 - ink.a);
	color = mix(color, color * 0.74 + 0.02, thread * 0.7);

	// Earth and grass: smeared where he has lain and slid, and never in an even layer.
	float cloud = texture(grain, spot.xy * vec2(1.9, 1.3) + vec2(luck * 7.3, luck * 3.1 + depth)).r;
	float fine = texture(grain, spot.xy * vec2(9.0, 5.0) + vec2(luck * 2.7, depth * 4.0)).r;
	float smear = smoothstep(0.62 - 0.30 * dirt, 1.02 - 0.20 * dirt, cloud * 0.72 + fine * 0.28 + 0.22 * stained) * clamp(stained, 0.0, 1.0) * smoothstep(0.0, 0.15, dirt);
	float green = smoothstep(0.45, 0.60, texture(grain, spot.xy * 1.1 + vec2(luck * 5.9 + 0.4, 0.2)).r);
	color = mix(color, mix(vec3(0.125, 0.078, 0.040), vec3(0.090, 0.108, 0.040), green), (is_shorts ? 0.62 : 0.50) * smear);

	// Where the cloth lies in a fold less light gets in.
	NORMAL = raise(NORMAL, VERTEX, high + wrinkled + open.y + thread * 0.0003 + ink.a * 0.0006);
	vec3 woven = NORMAL;
	vec2 real = cover(woven, VERTEX, spot);
	vec3 bent = mix(woven, NORMAL, 0.8 * ink.a);
	float much = dot(bent, bent);
	NORMAL = much > 0.01 && much < 100.0 ? bent / sqrt(much) : VIEW;
	ALBEDO = color * mix(1.0, real.y, 0.35 * (1.0 - ink.a)) * occlusion(COLOR.r) * (0.90 + min(wrinkled * 26.0, 0.16)) * (inside ? 0.45 : 1.0);
	ROUGHNESS = mix(is_shorts ? 0.60 : 0.72, 0.62, ink.a) + 0.25 * smear;
	SPECULAR = is_shorts ? 0.36 : 0.28;
	RIM = is_shorts ? 0.16 : 0.12;
	RIM_TINT = 0.7;
	// At the edge of a triangle the places can lie outside of it, and a single dot would outshine the whole stadium.
	ALBEDO = clamp(ALBEDO, vec3(0.0), vec3(1.0));
	ROUGHNESS = clamp(ROUGHNESS, 0.04, 1.0);
	SPECULAR = clamp(SPECULAR, 0.0, 1.0);
}
