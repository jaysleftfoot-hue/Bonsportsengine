shader_type spatial;
// Short hair: copies of a patch of scalp, each further out. Strands show on each of them, fewer towards the outside.
// COLOR holds soft shading in red and the hairline in blue. See players/head_shapes.gd.
// Blended, so that edges are soft. The layers are stored from the skin outwards, which is the order to draw them in.
render_mode cull_back, depth_draw_always;

#include "hairline.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
uniform vec3 color : source_color = vec3(0.1, 0.07, 0.05);
// How long hair is on the sides and on top, in metres.
uniform vec2 hair_length = vec2(0.003, 0.008);
// Hair in small tight curls instead of straight.
uniform bool curls = false;
uniform float grey = 0.0;
// Cut level on top.
uniform bool flat_top = false;
// How wide a curl is, in metres.
uniform float curl_size = 0.0046;
// Dyed ends, and how far they reach down: 0 = none.
uniform vec3 tip_color : source_color = vec3(0.6, 0.4, 0.2);
uniform float tips = 0.0;
// Half the height of a headband pressing on the hair.
uniform float band = 0.0;

varying vec3 root;
varying float out_of;
// Where this layer is: curls are balls in space, not columns standing on the skin.
varying vec3 place;

void vertex() {
	root = vec3(UV.x, UV2.x, UV.y);
	out_of = UV2.y;
	float top = smoothstep(1.800, 1.846, root.y) * smoothstep(0.110, 0.065, root.z + 0.4 * max(1.84 - root.y, 0.0));
	float line = COLOR.b * 0.08 - 0.04 - hairline;
	float reach = mix(hair_length.x, hair_length.y, top) * mix(0.35, 1.0, smoothstep(0.0, mix(0.024, 0.010, lineup), line));
	reach *= mix(0.05, 1.0, barbered(root.xy, smoothstep(-0.050, 0.030, root.z)));
	if (band > 0.0) {
		reach *= mix(min(0.10, 0.0025 / hair_length.y), 1.0, smoothstep(band, band + 0.013, abs(root.y - 1.8150 + 0.115 * root.z)));
	}
	vec3 way = flat_top ? normalize(mix(NORMAL, vec3(NORMAL.x * 0.25, 1.0, NORMAL.z * 0.25), top)) : NORMAL;
	VERTEX += way * (reach * out_of + 0.0003);
	place = vec3(root.x, root.y, -root.z) + way * reach * out_of;
}

float luck(vec3 cell) {
	cell = fract(cell * 0.1031);
	cell += dot(cell, cell.yzx + 33.33);
	return fract((cell.x + cell.y) * cell.z);
}

// The nearest hair to a point, when hairs are one apart. Returns (distance, its luck).
vec2 nearest(vec3 point) {
	// Turned, or the rows of cells would show.
	point = mat3(vec3(0.36, 0.48, -0.80), vec3(-0.80, 0.60, 0.0), vec3(0.48, 0.64, 0.60)) * point;
	vec3 base = floor(point - 0.5);
	vec2 best = vec2(9.0, 0.0);
	for (int i = 0; i < 8; i++) {
		vec3 cell = base + vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1));
		float own = luck(cell);
		vec3 middle = cell + 0.25 + 0.5 * vec3(own, fract(own * 17.3), fract(own * 41.7));
		float away = distance(point, middle);
		if (away < best.x) {
			best = vec2(away, own);
		}
	}
	return best;
}

// Strands lying along the skin, some thick and some thin. From far away the picture's smaller copies even them out.
float strands(vec2 at) {
	return 0.65 * texture(grain, at * vec2(130.0, 21.0)).r + 0.35 * texture(grain, at * vec2(67.0, 13.0) + 0.41).r;
}

void fragment() {
	vec2 spot = root.xy;
	float patchy = texture(grain, spot * vec2(9.0, 7.0)).r;
	float clump = texture(grain, spot * vec2(31.0, 22.0) + 0.37).r;
	float cover;
	float light;
	float own = clump;
	if (curls) {
		// Curls hang together in clumps, so the outline is uneven.
		float bump = texture(grain, spot * vec2(17.0, 15.0) + root.z * 11.0).r;
		vec3 at = place + 0.0010 * vec3(sin(place.y * 900.0), sin(place.z * 900.0), sin(place.x * 900.0));
		vec2 curl = nearest(at / curl_size);
		own = curl.y;
		vec2 tuft = nearest(place / (curl_size * 2.7) + 7.0);
		float valley = smoothstep(0.30, 0.72, tuft.x);
		float fill = mix(1.25, 0.30, smoothstep(0.40, 1.0, out_of + 0.45 * (bump - 0.5) + 0.25 * (own - 0.5) + 0.42 * valley));
		cover = smoothstep(-0.08, 0.16, fill - curl.x + 0.35 * (strands(at.xy + at.z) - 0.5));
		light = mix(0.35, 1.45, out_of) * mix(1.75, 0.35, smoothstep(0.10, 0.62, curl.x)) * mix(1.35, 0.55, valley);
		own = tuft.y;
	} else {
		// Round the head and down, except on top, where that would run together: there it's across and back.
		float around = atan(root.x, 0.010 - root.z) * 0.078;
		float lean = (clump - 0.5) * 0.006 * out_of;
		float down = strands(vec2(around + lean, root.y + 0.003 * out_of + 0.012 * patchy));
		float back = strands(vec2(root.x + lean, root.z + 0.012 * patchy));
		float strand = mix(down, back, smoothstep(1.835, 1.860, root.y));
		// Fewer hairs reach further out, so the outside is loose instead of an edge.
		cover = smoothstep(0.0, 0.26, strand - mix(0.22, 0.55, out_of));
		light = mix(0.55, 1.15, out_of) * mix(0.60, 1.20, smoothstep(0.30, 0.70, strand));
	}
	float sharp = lineup * smoothstep(1.735, 1.750, spot.y);
	cover *= smoothstep(mix(-0.004, 0.000, sharp), mix(0.018, 0.006, sharp), above_hairline(COLOR.b, spot) + 0.012 * (clump - 0.5) * (1.0 - sharp));
	// In a fade there are fewer and fewer hairs, not a last row of them.
	float back = smoothstep(-0.050, 0.030, root.z);
	float left = barbered(spot, back) * sideburns(spot, back);
	cover *= smoothstep(0.0, 0.30, left - 0.55 * (1.0 - left) * texture(grain, spot * vec2(190.0, 90.0) + root.z * 130.0).r) * patterned(spot);
	ALPHA = clamp(cover, 0.0, 1.0) * 0.9;
	// What is left keeps its distance, or anything clear behind the player would be painted over it.
	if (ALPHA < 0.12) {
		discard;
	}
	// Black hair is lit more than it should be, or its curls would not show. Dyed ends don't need that.
	float dyed = tips > 0.0 ? smoothstep(1.0 - tips, 1.0 - 0.45 * tips, out_of + 0.9 * (own - 0.62)) : 0.0;
	light = mix(light, min(light, 2.2) * 0.42, dyed);
	vec3 own_color = mix(color, tip_color, dyed);
	vec3 dye = mix(own_color * 0.9 * mix(0.75, 1.25, clump), vec3(0.33, 0.305, 0.275), clamp(grey * mix(0.75, 1.25, own), 0.0, 0.8));
	ALBEDO = dye * light * mix(0.5, 1.0, COLOR.r);
	ROUGHNESS = 0.8;
	SPECULAR = 0.12;
}