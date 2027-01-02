shader_type spatial;
// A court, as made that of a college. All sizes are in feet and follow the rule books, so every line is sharp from any distance.

uniform vec3 paint : source_color = vec3(0.1, 0.2, 0.5);
uniform vec3 line : source_color = vec3(1.0);
uniform vec3 wood : source_color = vec3(0.74, 0.49, 0.27);
// The school's logo and words, over the whole floor.
uniform sampler2D prints : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// From the middle of the lane to its line, and the three-point line: from the basket, from the middle in the corners, and how deep
// those go.
uniform float lane_line = 6.0;
uniform float arc = 22.146;
uniform float corner = 21.656;
uniform float corner_deep = 9.88;
uniform vec2 floor_size = vec2(114.0, 66.0);

varying vec3 place;

const float W = 1.0 / 6.0; // Lines are two inches wide.

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz / 0.3048;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// 1 where a value is between two edges, as soft as a pixel.
float band(float v, float from, float to) {
	float soft = max(fwidth(v), 0.0005);
	return clamp((v - from) / soft + 0.5, 0.0, 1.0) * clamp((to - v) / soft + 0.5, 0.0, 1.0);
}

void fragment() {
	vec2 p = place.xz;
	float deep = 47.0 - abs(p.x); // How far from the baseline.
	float side = abs(p.y);

	// The boards run the long way.
	float board_wide = 2.25 / 12.0;
	float row = floor(p.y / board_wide);
	float along = p.x + hash(vec2(row, 3.0)) * 40.0;
	float board_long = 3.5 + hash(vec2(row, 9.0)) * 2.5;
	float board = floor(along / board_long);
	float near = clamp(1.6 - fwidth(p.y) / board_wide * 1.6, 0.0, 1.0);
	float tone = hash(vec2(row, board)) - 0.5;
	float grain = noise(vec2(p.x * 1.3 + tone * 90.0, p.y * 34.0)) * 0.6 + noise(vec2(p.x * 5.0, p.y * 90.0 + tone * 50.0)) * 0.4 - 0.5;
	vec3 color = wood * (1.0 + tone * 0.17 * mix(0.35, 1.0, near) + grain * 0.13 * near);
	color = mix(color, color * vec3(1.05, 0.95, 0.84), step(0.32, tone) * near);
	// Joints are thin, so they have to go before they flicker.
	float thin = clamp(1.5 - fwidth(p.y) * 60.0, 0.0, 1.0) * clamp(1.5 - fwidth(p.x) * 40.0, 0.0, 1.0);
	float gap = 1.0 - smoothstep(0.0, 0.035, min(fract(p.y / board_wide), 1.0 - fract(p.y / board_wide)));
	float end = 1.0 - smoothstep(0.0, 0.0022, min(fract(along / board_long), 1.0 - fract(along / board_long)));
	color *= 1.0 - max(gap, end) * 0.35 * thin;

	// Paint: the lanes and everything outside the lines. The grain shows through a little.
	float in_court = band(abs(p.x), -1.0, 47.0) * band(side, -1.0, 25.0);
	float lane = band(deep, 0.0, 19.0) * band(side, -1.0, lane_line) * in_court;
	float painted = max(lane, 1.0 - in_court);
	color = mix(color, paint * (1.0 + grain * 0.10 * near), painted);

	vec4 print = texture(prints, p / floor_size + 0.5);
	color = mix(color, print.rgb / max(print.a, 0.001), print.a);

	// Lines.
	float mark = 0.0;
	mark = max(mark, band(abs(p.x), 47.0, 47.0 + W) * band(side, -1.0, 25.0 + W));
	mark = max(mark, band(side, 25.0, 25.0 + W) * band(abs(p.x), -1.0, 47.0 + W));
	mark = max(mark, band(p.x, -W * 0.5, W * 0.5) * band(side, -1.0, 25.0));
	mark = max(mark, band(length(p), 6.0 - W, 6.0));
	mark = max(mark, band(side, lane_line - W, lane_line) * band(deep, 0.0, 19.0));
	mark = max(mark, band(deep, 19.0 - W, 19.0) * band(side, -1.0, lane_line));
	mark = max(mark, band(length(vec2(deep - 19.0, side)), 6.0 - W, 6.0) * step(19.0, deep));
	// Where players stand for free throws.
	float spots = band(deep, 7.0, 8.0) + band(deep, 11.0, 11.0 + W) + band(deep, 14.17, 14.17 + W) + band(deep, 17.33, 17.33 + W);
	mark = max(mark, clamp(spots, 0.0, 1.0) * band(side, lane_line, lane_line + 0.67));
	// The three-point line, straight in the corners.
	vec2 hoop = vec2(deep - 5.25, side);
	float far = length(hoop);
	mark = max(mark, deep < corner_deep ? band(side, corner - W, corner) * band(deep, 0.0, 20.0) : band(far, arc - W, arc));
	// The arc under the basket where no charge is called.
	mark = max(mark, deep > 5.25 ? band(far, 4.0, 4.0 + W) : band(side, 4.0, 4.0 + W) * band(deep, 4.0, 6.0));
	// Coaching boxes, on the side with the benches.
	mark = max(mark, band(deep, 38.0 - W, 38.0) * band(-p.y, 25.0, 28.0));
	color = mix(color, line, mark);

	// Sneakers leave the varnish a little uneven.
	float worn = noise(p * 0.35) * 0.6 + noise(p * 1.7) * 0.4;
	ALBEDO = color;
	ROUGHNESS = 0.17 + worn * 0.12 + max(gap, end) * 0.2 * thin;
	SPECULAR = 0.5;
	NORMAL_MAP = vec3(0.5 + (grain * 0.02 + tone * 0.012) * near, 0.5, 1.0);
	NORMAL_MAP_DEPTH = 0.6;
}
