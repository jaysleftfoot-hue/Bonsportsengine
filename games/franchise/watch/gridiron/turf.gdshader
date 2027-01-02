shader_type spatial;
// The playing field: mown grass in bands of five yards with every line worked out from where a point is. Distances in feet.
// Numbers, end zones and the logo come from a picture that field/paint.gd draws.

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paint : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec2 half_wall;
uniform float corner;
// 0 real grass, 1 artificial: one even green, sharper bands, nothing worn, black crumbs between the blades.
uniform float plastic = 0.0;

varying vec3 world;

const vec3 GRASS_LIGHT = vec3(0.116, 0.184, 0.037);
const vec3 GRASS_DARK = vec3(0.074, 0.132, 0.028);
const vec3 WHITE = vec3(0.84);

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float line(float off, float wide, float soft) {
	return clamp((wide * 0.5 - abs(off)) / max(soft, 1e-4) + 0.5, 0.0, 1.0) * min(1.0, wide / max(soft, 1e-4));
}

void fragment() {
	vec2 p = world.xz / 0.3048;
	vec2 wide = fwidth(p);
	float soft = max(length(wide) * 0.75, 0.01);
	vec2 a = abs(p);
	vec2 r = a - half_wall + corner;
	float outside = length(max(r, vec2(0.0))) + min(max(r.x, r.y), 0.0) - corner;
	if (outside > 1.0) {
		discard;
	}
	float n_big = texture(grain, p * 0.011).r;
	float n_mid = texture(grain, p * 0.063 + 0.4).r;
	float n_fine = texture(grain, p * 0.61).r;
	float n_tiny = texture(grain, p * 3.7).r;

	// Bands of the mower, five yards each, bent away from or towards the eye.
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - world);
	float band = p.x / 15.0;
	float wave = clamp((abs(fract(band * 0.5) - 0.5) - 0.25) / max(fwidth(band) * 0.5, 0.006), -1.0, 1.0);
	bool field = a.x < 180.0 && a.y < 80.0;
	float bent = field ? wave * (0.65 + 0.35 * abs(eye.z)) : -0.35;
	float lush = clamp(0.5 + bent * 0.33 + (n_big - 0.5) * 0.30 + (n_mid - 0.5) * 0.25, 0.0, 1.0);
	vec3 color = mix(GRASS_DARK, GRASS_LIGHT, lush);
	color *= mix(0.62, 1.38, mix(n_tiny, 0.5, clamp(soft * 0.9, 0.0, 1.0)) * 0.6 + n_fine * 0.4);
	// Tufts a hand wide and patches a few yards wide, so that it isn't one even green from afar either.
	float tuft = texture(grain, p * 0.23 + 0.7).r;
	float clump = texture(grain, p.yx * 1.45 + 0.2).r;
	color *= mix(0.84, 1.16, tuft * 0.55 + n_mid * 0.45) * mix(0.78, 1.22, smoothstep(0.25, 0.75, clump));
	color = mix(color, color * vec3(1.16, 1.03, 0.84), smoothstep(0.48, 0.72, n_big) * 0.5);
	// Worn between the hashes.
	float worn = smoothstep(26.0, 6.0, a.y) * smoothstep(150.0, 90.0, a.x) * smoothstep(0.50, 0.80, n_mid) * 0.30;
	color = mix(color, vec3(0.190, 0.165, 0.070), worn);

	// The plastic one has no good and no bad spots, and its bands are sewn in.
	vec3 sewn = mix(vec3(0.060, 0.125, 0.036), vec3(0.084, 0.158, 0.045), clamp(0.5 + (field ? wave : -1.0) * 0.5, 0.0, 1.0));
	sewn *= mix(0.72, 1.20, n_tiny * 0.7 + n_fine * 0.3);
	sewn = mix(sewn, vec3(0.030, 0.034, 0.026), smoothstep(0.62, 0.80, n_tiny) * 0.45 * (1.0 - clamp(soft * 0.9, 0.0, 1.0)));
	color = mix(color, sewn, plastic);

	// Lines: every five yards, one-yard marks at the hashes and the sidelines, goal lines, and the mark for two points.
	float five = abs(fract(p.x / 15.0 + 0.5) - 0.5) * 15.0;
	float one = abs(fract(p.x / 3.0 + 0.5) - 0.5) * 3.0;
	float chalk = 0.0;
	float play = step(a.x, 149.0);
	chalk = max(chalk, line(five, 0.333, soft) * play * step(a.y, 79.3));
	float hash = line(a.y - 10.25, 2.0, soft) + line(a.y - 78.3, 2.0, soft);
	// Where a full line crosses, a short bar marks the hash.
	chalk = max(chalk, line(one, 0.333, soft) * play * min(hash, 1.0));
	chalk = max(chalk, line(a.y - 9.25, 0.333, soft) * play * line(five, 2.0, soft));
	chalk = max(chalk, line(a.x - 150.0, 0.667, soft) * step(a.y, 80.0));
	chalk = max(chalk, line(a.x - 144.0, 0.333, soft) * step(a.y, 1.5));
	// The solid white border.
	vec2 edge = a - vec2(180.0, 80.0);
	float off = max(edge.x, edge.y);
	chalk = max(chalk, line(off - 3.0, 6.0, soft));
	// The limit line round it all.
	chalk = max(chalk, line(off - 12.0, 0.333, soft) * step(0.35, fract((edge.x > edge.y ? p.y : p.x) / 3.0)));

	vec4 drawn = field ? texture(paint, p / vec2(360.0, 160.0) + 0.5) : vec4(0.0);
	float blades = smoothstep(0.10, 0.40, n_fine * 0.5 + n_tiny * 0.5 + 0.12);
	float shade = mix(0.80, 1.12, n_tiny * 0.5 + n_mid * 0.5);
	color = mix(color, drawn.rgb * shade, drawn.a * mix(0.72, 0.97, blades));
	color = mix(color, WHITE * shade, chalk * mix(0.60, 0.97, blades));

	ALBEDO = color;
	ROUGHNESS = 0.88;
	SPECULAR = 0.2;
	float bx = texture(grain, p * 3.7 + vec2(0.004, 0.0)).r - n_tiny;
	float by = texture(grain, p * 3.7 + vec2(0.0, 0.004)).r - n_tiny;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bx, 0.0, by, 0.0)).xyz * 0.55 * smoothstep(1.2, 0.05, soft) * 14.0);
}
