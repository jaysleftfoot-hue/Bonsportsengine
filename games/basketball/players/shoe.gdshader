shader_type spatial;
// Shoes, socks, sleeves and pads. What the model stores is described in tools/players/build_players.py.
render_mode cull_disabled;

#include "surface.gdshaderinc"
#include "material.gdshaderinc"

// 0 = shoe, 1 = sole, 2 = laces, 3 = sock, 4 = sleeve or pad, 5 = headband.
uniform int part = 0;
uniform vec3 color : source_color = vec3(0.9);
uniform vec3 accent : source_color = vec3(0.1, 0.2, 0.5);
uniform int design = 0;
uniform float shine = 0.4;
// The company's mark, in white. It is dyed in mark_color.
uniform sampler2D mark : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform vec3 mark_color : source_color = vec3(0.1);
// Shoes: how much of the collar is cut away. Socks: how high they go. In metres.
uniform float cut = 0.0;
// Sleeves: from where to where along the arm or leg.
uniform vec2 run = vec2(0.0, 1.0);
// On a leg: where the shorts end, as far down it as 1 is the ankle.
uniform float hem = 0.0;

// Pushes it out, for a headband over thick hair.
uniform float outward = 0.0;
// Long trousers end on the shoe: what is a sock on a player is the lowest part of them.
uniform bool trousers = false;

void vertex() {
	// Off the skin, which bends in its own way. A pad on a limb is a close sleeve, 7 mm over the skin and thinner at its ends.
	VERTEX += NORMAL * (part == 4 ? 0.0024 - 0.0026 * step(0.008, outward) * smoothstep(0.022, 0.0, 1.0 - UV2.y) : outward);
	if (part == 4) {
		// Under the shorts it gives way like the leg it is on (limb.gdshader), or a thigh that comes up would push it through the cloth.
		VERTEX -= NORMAL * (0.024 * smoothstep(hem - 0.015, hem - 0.055, UV.x) + 0.030 * smoothstep(hem - 0.040, hem - 0.110, UV.x));
	}
	if (trousers) {
		VERTEX += NORMAL * 0.027 * smoothstep(0.040, 0.085, 1.0 - UV.y);
	}
	// Inside the shoe there is less room.
	VERTEX -= NORMAL * (part == 3 ? 0.007 * smoothstep(0.025, -0.010, 1.0 - UV.y) : 0.0);
}

// The company's mark round a middle, never seen in a mirror.
float marked(vec2 at, vec2 middle, float size) {
	vec2 across = dFdx(at);
	vec2 down = dFdy(at);
	float way = across.x * down.y - down.x * across.y > 0.0 ? -1.0 : 1.0;
	vec2 uv = vec2((at.x - middle.x) * way, middle.y - at.y) / size + 0.5;
	float found = texture(mark, clamp(uv, 0.0, 1.0)).a;
	return all(greaterThan(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0))) ? found : 0.0;
}

void fragment() {
	vec2 at = vec2(UV.x, 1.0 - UV.y);
	vec3 dye = color;
	float raised = 0.0;
	if (part == 0) {
		float side = abs(UV2.x);
		float collar = COLOR.g * 0.1 - cut * (1.0 - smoothstep(0.42, 0.56, at.x));
		if (collar < 0.0) {
			discard;
		}
		float toe = smoothstep(0.735, 0.745, at.x + side * 0.4);
		float heel = 1.0 - smoothstep(0.175, 0.185, at.x + (at.y - 0.06) * 0.7);
		float guard = 1.0 - smoothstep(0.041, 0.043, at.y - 0.020 * smoothstep(0.75, 1.0, at.x));
		float dots = smoothstep(0.32, 0.20, length(fract(vec2(at.x * 0.29, side) / 0.0075) - 0.5)) * smoothstep(0.003, 0.001, fwidth(at.x) * 0.29);
		if (design == 0) {
			dye = mix(dye, accent, heel);
			raised = heel * 0.8;
		} else if (design == 1) {
			dye = mix(dye, accent, max(toe, heel));
			raised = max(toe, heel) * 0.8;
		} else if (design == 2) {
			// Panels like on an old pair, with holes in the toe.
			float eyestay = band(at.x + (at.y - 0.06) * 0.5, 0.44, 0.52);
			dye = mix(dye, accent, max(max(heel, eyestay), guard * smoothstep(0.62, 0.64, at.x)));
			dye *= 1.0 - 0.75 * dots * band(at.x, 0.80, 0.93) * smoothstep(0.055, 0.060, at.y);
			raised = max(heel, eyestay) * 0.8;
		} else if (design == 3) {
			// A knit that runs from one color into the other.
			float knit = 0.5 + 0.5 * sin(at.x * 420.0) * sin(at.y * 900.0);
			dye = mix(dye, accent, smoothstep(0.15, 0.85, 1.05 - at.x + (knit - 0.5) * 0.25 * smoothstep(0.004, 0.001, fwidth(at.x))));
			raised = knit * 0.6;
		} else if (design == 4) {
			dye = mix(dye, accent, max(guard, heel));
			dye *= 1.0 - 0.75 * dots * band(at.x, 0.78, 0.92) * smoothstep(0.050, 0.055, at.y);
			raised = max(guard, heel) * 0.8;
		} else {
			// Two waves along the side.
			float wave = at.y - 0.050 - 0.012 * sin(at.x * 13.0);
			dye = mix(dye, accent, 1.0 - smoothstep(-0.001, 0.001, wave));
			dye = mix(dye, mix(color, accent, 0.45), band(wave, 0.004, 0.012));
			raised = band(wave, -1.0, 0.0) * 0.8;
		}
		dye = mix(dye, accent, 1.0 - smoothstep(0.010, 0.012, collar));
		float print = marked(vec2(at.x * 0.29, at.y), vec2(0.42 * 0.29, 0.063), 0.052) * smoothstep(0.018, 0.026, side);
		float ground = dot(dye, vec3(0.30, 0.59, 0.11));
		float ink = dot(mark_color, vec3(0.30, 0.59, 0.11));
		dye = mix(dye, abs(sqrt(ground) - sqrt(ink)) > 0.22 ? mark_color : (ground > 0.18 ? vec3(0.02) : vec3(0.88)), print);
		raised = max(raised, print);
	} else if (part == 1) {
		dye = mix(color, accent, band(at.y, 0.016, 0.021));
		dye = mix(dye, accent * 0.8, smoothstep(0.004, 0.002, at.y));
	} else if (part == 3) {
		float top = trousers ? at.y - 0.050 : min(1.0 - UV2.y, cut - at.y);
		if (top < 0.0) {
			discard;
		}
		if (trousers) {
			top = 9.0;
		}
		dye = mix(dye, accent, max(band(top, 0.018, 0.026), band(top, 0.033, 0.041)) * step(0.10, cut));
		float print = marked(vec2(abs(at.x), at.y), vec2(0.075, 0.105), 0.034);
		dye = mix(dye, mark_color, print * step(0.14, cut));
		raised = 0.5 + 0.5 * sin(at.x * 1900.0) * smoothstep(0.0012, 0.0004, fwidth(at.x));
	} else if (part == 4) {
		if (at.x < run.x || at.x > run.y) {
			discard;
		}
		float end = min(at.x - run.x, run.y - at.x);
		raised = smoothstep(0.012, 0.016, end);
		// Pads and bands are knitted, with an elastic cuff at both ends.
		float cuff = 1.0 - UV2.y;
		float ribs = 0.5 + 0.5 * sin(cuff * 2600.0);
		float near = smoothstep(0.0012, 0.0004, fwidth(cuff));
		raised = mix(raised, ribs * near, smoothstep(0.022, 0.020, cuff));
		dye *= mix(1.0, 0.72, band(cuff, 0.0195, 0.0225)) * mix(0.90, 0.80 + 0.14 * ribs * near, smoothstep(0.022, 0.020, cuff));
	}
	if (part == 5) {
		// The mark over the middle of the forehead.
		float print = 1.0 - UV2.y < 0.0 ? marked(at, vec2(0.0, 1.8262), 0.019) : 0.0;
		dye = mix(dye, mark_color, print);
	}
	NORMAL = raise(NORMAL, VERTEX, raised * 0.0005);
	vec2 real = cover(NORMAL, VERTEX, vec3(at.x * (part <= 2 ? 0.29 : (part == 4 ? 0.6 : 1.0)), at.y, UV2.x));
	ALBEDO = dye * mix(1.0, real.y, 0.5) * occlusion(COLOR.r) * (FRONT_FACING ? 1.0 : 0.4);
	ROUGHNESS = clamp(0.85 - shine * 0.6 + real.x * 0.5, 0.1, 1.0);
	SPECULAR = 0.4;
}
