shader_type spatial;
// Locs, twists and braids: ropes of hair. UV is round the rope and metres along it, UV2 where on the head it grows, and COLOR is
// (shade, luck, share of its length).
#include "hairline.gdshaderinc"

uniform vec3 color : source_color = vec3(0.03, 0.02, 0.02);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
// How often it winds round, per metre.
uniform float winds = 110.0;
// Three strands plaited together instead of two wound round each other.
uniform bool plait = false;
// Dyed ends, and how far they reach up: 0 = none.
uniform vec3 tip_color : source_color = vec3(0.6, 0.4, 0.2);
uniform float tips = 0.0;
// Half the height of a headband, which holds the ropes back from the forehead.
uniform float band = 0.0;
varying vec3 place;

void vertex() {
	place = VERTEX;
	if (barbered(vec2(UV2.x, 1.0 - UV2.y), 0.5) < 0.6) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	if (band > 0.0 && place.z > 0.035 && place.y < 1.8150 - 0.115 * place.z + band + 0.016 * smoothstep(0.04, 0.09, place.z)) {
		discard;
	}
	float along = 1.0 - UV.y;
	float twist = abs(fract(UV.x * 2.0 + along * winds + COLOR.g * 5.0) - 0.5) * 2.0;
	if (plait) {
		// Strands meet in arrows along the middle of both sides.
		float side = abs(fract(UV.x * 2.0) - 0.5) * 2.0;
		twist = abs(fract(along * winds + side * 0.75 + COLOR.g * 5.0) - 0.5) * 2.0 * smoothstep(0.0, 0.16, side);
	}
	float fuzz = texture(grain, vec2(UV.x * 3.0 + COLOR.g, along * 60.0)).r;
	float groove = smoothstep(0.0, 0.35, twist);
	ALBEDO = mix(color, tip_color * 0.62, tips > 0.0 ? smoothstep(1.0 - tips, 1.0 - 0.6 * tips, COLOR.b + 0.15 * (COLOR.g - 0.5)) : 0.0) * mix(0.75, 1.55, COLOR.g) * mix(0.35, 1.15, groove) * mix(0.7, 1.3, fuzz) * mix(0.4, 1.0, COLOR.r);
	NORMAL = normalize(NORMAL + BINORMAL * (twist - 0.5) * 0.35 + TANGENT * (fuzz - 0.5) * 0.4);
	ROUGHNESS = 0.82;
	SPECULAR = 0.16;
}
