shader_type spatial;
// The whole playing field: mown grass, clay, warning track and chalk, worked out from where a point is. Distances in feet.

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wall : repeat_disable, filter_linear;
uniform vec2 wall_middle;
uniform float wall_size;
uniform bool is_mound = false;

varying vec3 world;

const vec3 GRASS_LIGHT = vec3(0.078, 0.150, 0.026);
const vec3 GRASS_DARK = vec3(0.034, 0.088, 0.016);
const vec3 CLAY = vec3(0.250, 0.118, 0.064);
const vec3 TRACK = vec3(0.200, 0.098, 0.058);
const vec3 CHALK = vec3(0.86);

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// 1 inside an edge (off < 0), smooth over a pixel.
float inside(float off, float soft) {
	return clamp(0.5 - off / max(soft, 1e-4), 0.0, 1.0);
}

float box(vec2 p, vec2 middle, vec2 half_size) {
	vec2 d = abs(p - middle) - half_size;
	return max(d.x, d.y);
}

// A painted line with this distance to its middle.
float line(float off, float wide, float soft) {
	return clamp((wide * 0.5 - abs(off)) / max(soft, 1e-4) + 0.5, 0.0, 1.0) * min(1.0, wide / max(soft, 1e-4));
}

float frame(float off, float wide, float soft) {
	return line(off + wide * 0.5, wide, soft);
}

void fragment() {
	vec2 p = vec2(world.x, -world.z) / 0.3048;
	float soft = max(length(fwidth(p)) * 0.75, 0.01);
	// Along the line to first base, and along the line to third.
	vec2 q = vec2(p.x + p.y, p.y - p.x) * 0.70710678;
	float to_wall = texture(wall, (world.xz - wall_middle) / wall_size + 0.5).r / 0.3048;
	if (!is_mound && to_wall < -0.9) {
		discard;
	}
	float n_big = texture(grain, p * 0.011).r;
	float n_mid = texture(grain, p * 0.063 + 0.4).r;
	float n_fine = texture(grain, p * 0.61).r;
	float n_tiny = texture(grain, p * 3.7).r;
	float rag = (n_mid - 0.5) * 0.35 + (n_fine - 0.5) * 0.25;

	// Clay is where one of these is below 0.
	float mound = length(p - vec2(0.0, 59.0)) - 9.0;
	float home = length(p - vec2(0.0, 0.7)) - 13.0;
	float bases = min(length(q - vec2(90.0, 0.0)), min(length(q - vec2(0.0, 90.0)), length(q - vec2(90.0)))) - 13.0;
	float inner = max(max(3.0 - q.x, 3.0 - q.y), max(q.x, q.y) - 87.0);
	float skin = max(max(length(p - vec2(0.0, 60.5)) - 95.0, -3.0 - q.x), -3.0 - q.y);
	skin = max(skin, -inner);
	// Dugout to dugout, a track runs along the wall all the way round.
	float track = to_wall - 15.0;
	float deck = min(length(p - vec2(37.0, -6.0)), length(p - vec2(-37.0, -6.0))) - 2.6;
	float clay = min(min(mound, home), min(min(bases, skin), deck));
	float is_clay = inside(clay + rag * 0.5, max(soft, 0.12));
	float is_track = inside(track + rag * 0.6, max(soft, 0.12));

	// Grass, bent away from or towards the eye by the mower.
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - world);
	bool infield = inner < 0.0;
	vec2 across = infield ? q / 7.25 : q / 20.0;
	vec2 edge = fwidth(across);
	vec2 wave = clamp((abs(fract(across * 0.5) - 0.5) - 0.25) / max(edge * 0.5, vec2(0.02)), -1.0, 1.0);
	vec3 way_a = normalize(vec3(-1.0, 0.0, -1.0));
	vec3 way_b = normalize(vec3(1.0, 0.0, -1.0));
	float bent = wave.x * (0.55 + 0.45 * abs(dot(eye, way_b))) + wave.y * (0.55 + 0.45 * abs(dot(eye, way_a)));
	bent *= 0.5;
	float lush = clamp(0.5 + bent * 0.40 + (n_big - 0.5) * 0.35 + (n_mid - 0.5) * 0.30, 0.0, 1.0);
	vec3 grass = mix(GRASS_DARK, GRASS_LIGHT, lush);
	grass *= mix(0.62, 1.38, mix(n_tiny, 0.5, clamp(soft * 0.9, 0.0, 1.0)) * 0.6 + n_fine * 0.4);
	grass = mix(grass, vec3(0.19, 0.19, 0.06), smoothstep(0.62, 0.85, n_mid) * 0.16);

	// Clay, darker where it was watered, lighter where it was walked on.
	float raked = texture(grain, vec2(length(p - vec2(0.0, 60.5)) * 0.55, atan(p.x, p.y - 60.5) * 1.4)).r;
	vec3 dirt = CLAY * mix(0.80, 1.18, n_big * 0.5 + n_mid * 0.5) * mix(0.90, 1.10, raked) * mix(0.72, 1.28, mix(n_tiny, 0.5, clamp(soft * 0.8, 0.0, 1.0)));
	float worn = exp(-pow(length(p - vec2(0.0, 1.0)) / 7.0, 2.0)) + 0.8 * exp(-pow(length(p - vec2(0.0, 57.0)) / 4.0, 2.0));
	dirt = mix(dirt, dirt * vec3(1.22, 1.18, 1.12), worn * smoothstep(0.3, 0.7, n_fine));
	vec3 cinder = TRACK * mix(0.80, 1.22, n_mid) * mix(0.70, 1.30, mix(n_tiny, 0.5, clamp(soft * 0.8, 0.0, 1.0)));

	vec3 color = mix(grass, cinder, is_track);
	color = mix(color, dirt, is_clay);
	float bare = max(is_track, is_clay);
	// The lip of the grass throws a small shadow on the clay.
	color *= 1.0 - 0.35 * smoothstep(0.45, 0.0, abs(clay + rag * 0.5 + 0.2)) * smoothstep(0.6, 0.1, soft);

	// Chalk: foul lines, batter's boxes, catcher's box, running lane and coaches' boxes.
	float chalk = 0.0;
	float from_plate = 5.6;
	chalk = max(chalk, line(q.y - 0.167, 0.333, soft) * step(from_plate, q.x) * step(0.0, to_wall));
	chalk = max(chalk, line(q.x - 0.167, 0.333, soft) * step(from_plate, q.y) * step(0.0, to_wall));
	vec2 m = vec2(abs(p.x), p.y);
	chalk = max(chalk, frame(box(m, vec2(3.208, 0.708), vec2(2.0, 3.0)), 0.333, soft));
	float catcher = box(p, vec2(0.0, -4.9), vec2(1.79, 3.1));
	chalk = max(chalk, frame(catcher, 0.25, soft) * step(p.y, -2.3));
	chalk = max(chalk, line(q.y + 3.0, 0.25, soft) * step(45.0, q.x) * step(q.x, 90.0));
	chalk = max(chalk, line(q.x - 45.0, 0.25, soft) * step(-3.0, q.y) * step(q.y, 0.0));
	vec2 c = q.x > q.y ? q : q.yx;
	float coach = max(line(c.y + 15.0, 0.25, soft) * step(70.0, c.x) * step(c.x, 90.0), max(line(c.x - 70.0, 0.25, soft), line(c.x - 90.0, 0.25, soft)) * step(-25.0, c.y) * step(c.y, -15.0));
	chalk = max(chalk, coach);
	chalk *= smoothstep(0.12, 0.42, n_fine * 0.55 + n_tiny * 0.45 + 0.12);
	color = mix(color, CHALK, chalk * 0.94);

	ALBEDO = color;
	ROUGHNESS = mix(0.86, 0.96, bare);
	SPECULAR = mix(0.22, 0.12, bare);
	float bump = mix(0.55, 0.30, bare) * smoothstep(1.2, 0.05, soft);
	float bx = texture(grain, p * 3.7 + vec2(0.004, 0.0)).r - n_tiny;
	float by = texture(grain, p * 3.7 + vec2(0.0, 0.004)).r - n_tiny;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bx, 0.0, -by, 0.0)).xyz * bump * 14.0);
	AO = mix(1.0, 0.9, bare);
}
