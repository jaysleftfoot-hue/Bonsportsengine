shader_type spatial;
// Draws the ice and its markings. Distances below are in feet, measured from centre ice.

uniform vec3 ice_color : source_color = vec3(0.79, 0.80, 0.795);
uniform vec3 red : source_color = vec3(0.56, 0.035, 0.085);
uniform vec3 blue : source_color = vec3(0.03, 0.14, 0.38);
uniform vec3 crease_color : source_color = vec3(0.42, 0.70, 0.88);
// The home team's badge at centre ice: white on a clear background.
uniform sampler2D badge : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform vec3 badge_color : source_color = vec3(0.1, 0.2, 0.5);
// A full-colour picture to use instead.
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform bool has_picture = false;
uniform float picture_feet = 24.0;
// The playoff art, 22 feet wide and 16 high, painted twice between the blue lines: on the near side,
// facing the TV camera, and in the opposite corner, turned round to face the other way.
uniform sampler2D event_art : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
// The one for centre ice, with the home team's logo in it. Square, 29.6 feet wide.
uniform sampler2D event_middle : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform bool has_event = false;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;

varying vec2 feet;

// The lamps under the roof: how far apart they hang along and across the ice, and how high, in metres.
const vec2 APART = vec2(7.6, 6.4);
const float HIGH = 9.0;

void vertex() {
	feet = VERTEX.xz / 0.3048;
}

// 1 inside the shape (d < 0), 0 outside, with a smooth edge.
float fill(float d) {
	float w = fwidth(d);
	return 1.0 - smoothstep(-w, w, d);
}

float stroke(float d, float width) {
	return fill(abs(d) - width * 0.5);
}

// The playoff art laid over the color of the ice. `at` goes from -0.5 to 0.5 across it.
vec3 paint_event(vec3 color, sampler2D what, vec2 at) {
	vec4 art = texture(what, clamp(at + 0.5, 0.0, 1.0));
	return mix(color, art.rgb * 0.8, art.a * step(max(abs(at.x), abs(at.y)), 0.5) * 0.92);
}

// Thin skate marks running one way across the ice.
float scratches(vec2 p, float angle, float size) {
	vec2 along = vec2(cos(angle), sin(angle));
	vec2 q = vec2(dot(p, along), dot(p, vec2(-along.y, along.x)));
	q.y += sin(q.x * 0.11 + angle * 7.0) * 1.5;
	float n = texture(grain, q * vec2(0.006, 0.21) * size).r;
	return smoothstep(0.66, 0.80, n);
}

// How much of a lamp is above this place, with soft edges: 1 right under one.
float lamps(vec2 at, vec2 soft) {
	vec2 off = abs(fract(at / APART + 0.5) - 0.5) * APART;
	vec2 lit = 1.0 - smoothstep(vec2(0.3), vec2(0.3) + soft, off);
	vec2 end = 1.0 - smoothstep(vec2(27.0, 12.0), vec2(33.0, 17.0), abs(at));
	return lit.x * lit.y * end.x * end.y;
}

// The lamps mirrored in the ice as they are in a real sheet: smeared towards the one who looks, as the surface is never quite flat.
float mirrored(vec2 at, vec3 back, float rough) {
	float seen = 0.0;
	for (int i = -2; i <= 2; i++) {
		float up = max(back.y * (1.0 + float(i) * 0.11 * rough), 0.10);
		seen += lamps(at + back.xz * (HIGH / up), vec2(2.4, 1.5) * rough) * (1.0 - 0.28 * abs(float(i)));
	}
	return seen / 3.32;
}

void fragment() {
	// Trim the plane to the rink's rounded corners (slightly oversized, hidden by the boards).
	vec2 corner = max(abs(feet) - vec2(72.0, 14.5), 0.0);
	if (length(corner) > 28.2) {
		discard;
	}

	// The rink is symmetrical, so draw one quarter and mirror it.
	vec2 p = abs(feet);
	float center = length(p);
	float end_dot = length(p - vec2(69.0, 22.0));
	float neutral_dot = length(p - vec2(20.0, 22.0));
	float crease = max(max(length(p - vec2(89.0, 0.0)) - 6.0, p.y - 4.0), p.x - 89.0);

	vec3 color = ice_color;
	float logo = texture(badge, clamp(feet / 24.0 + 0.5, 0.0, 1.0)).a * fill(center - 12.0);
	vec4 painted = texture(picture, clamp(feet / picture_feet + 0.5, 0.0, 1.0));
	if (has_event) {
		// The middle stays clear for the big one, which goes on last.
	} else if (has_picture) {
		color = mix(color, painted.rgb * 0.8, painted.a * fill(center - picture_feet * 0.5) * 0.92);
	} else {
		color = mix(color, badge_color, logo * 0.85);
	}
	if (has_event) {
		vec2 half_turn = feet.y > 0.0 ? feet : -feet;
		color = paint_event(color, event_art, (half_turn - vec2(12.7, 32.2)) / vec2(22.0, 16.0));
	}
	color = mix(color, crease_color, fill(crease));
	color = mix(color, red, stroke(crease, 0.24));
	color = mix(color, red, stroke(p.x - 89.0, 0.26));
	color = mix(color, blue, stroke(p.x - 25.5, 1.0));
	color = mix(color, red, stroke(p.x, 1.0) * (1.0 - fill(center - (has_picture ? picture_feet * 0.5 + 0.35 : 12.6))));
	if (has_event) {
		color = paint_event(color, event_middle, feet / 29.6);
	}
	color = mix(color, blue, stroke(center - 15.0, 0.26));
	color = mix(color, has_event ? ice_color : blue, stroke(center - 0.7, 0.25) * float(has_event));
	color = mix(color, blue, fill(center - 0.6));
	color = mix(color, red, stroke(end_dot - 15.0, 0.26));
	color = mix(color, red, fill(end_dot - 1.0));
	// The marks where the players line up: beside the circle, and four corners round the dot.
	vec2 from_dot = abs(p - vec2(69.0, 22.0));
	color = mix(color, red, fill(max(abs(from_dot.x - 2.9) - 0.1, abs(from_dot.y - 16.0) - 1.0)));
	vec2 corner_at = from_dot - vec2(2.0, 0.75);
	color = mix(color, red, fill(min(max(abs(corner_at.y) - 0.1, abs(corner_at.x - 2.0) - 2.0), max(abs(corner_at.x) - 0.1, abs(corner_at.y - 1.5) - 1.5))));
	// Where a goalie may play the puck behind his net.
	color = mix(color, red, stroke(p.y - 11.0 - (p.x - 89.0) * 0.273, 0.2) * step(89.0, p.x));
	color = mix(color, red, fill(neutral_dot - 1.0));

	float marks = max(max(scratches(feet, 0.35, 1.0), scratches(feet, 2.1, 1.25)), scratches(feet, 1.2, 0.8));
	float cloudy = texture(grain, feet * 0.013).r;
	// Paint sits under the ice, so scratches and frost show on top of it.
	color = mix(color, vec3(0.90, 0.92, 0.94), marks * 0.065 + cloudy * 0.07);
	// Where they skate most the ice is worn: grooves that hold a little shade between them.
	float worn = scratches(feet * 1.7 + 31.0, 0.9, 1.5) * smoothstep(0.35, 0.65, texture(grain, feet * 0.006 + 0.3).r);
	color *= 1.0 - worn * 0.05;

	// Brighter under every lamp than between them.
	vec2 at = feet * 0.3048;
	float pool = lamps(at, vec2(3.6, 3.0));
	// Further off it is a little warm and grey, and only white where the light comes down: that is what makes it look wet and smooth.
	float broad = 0.5 + 0.25 * (cos(at.x * 0.413 + 0.6) + cos(at.y * 0.49 + sin(at.x * 0.13) * 0.8));
	ALBEDO = color * mix(vec3(0.94, 0.935, 0.92), vec3(1.0), cloudy) * mix(0.80, 1.04, pool) * mix(0.78, 1.02, broad);
	float rough = mix(0.04, 0.14, cloudy) + marks * 0.25;
	ROUGHNESS = rough;
	vec3 back = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, normalize(NORMAL)), 0.0)).xyz;
	// Paint keeps its color: what a lamp lays over it is thinner than over white.
	float inked = smoothstep(0.25, 0.9, 1.0 - min(min(color.r, color.g), color.b) / 0.79);
	float flatly = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	EMISSION = vec3(1.0, 0.985, 0.95) * mirrored(at, back, 1.0 + rough * 6.0) * (1.05 + 1.0 * flatly * flatly * flatly) * (1.0 - marks * 0.5) * (1.0 - 0.6 * inked);
	SPECULAR = mix(0.9, 0.3, inked);
}
