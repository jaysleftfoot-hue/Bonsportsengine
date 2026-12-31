shader_type spatial;
// A leather basketball with eight panels, pebbles and black seams.

uniform vec3 leather : source_color = vec3(0.70, 0.27, 0.085);

varying vec3 place;
varying vec3 way_x;
varying vec3 way_y;
varying vec3 way_z;

void vertex() {
	place = normalize(VERTEX);
	way_x = MODEL_NORMAL_MATRIX * vec3(1.0, 0.0, 0.0);
	way_y = MODEL_NORMAL_MATRIX * vec3(0.0, 1.0, 0.0);
	way_z = MODEL_NORMAL_MATRIX * vec3(0.0, 0.0, 1.0);
}

vec3 hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

// How far the nearest pebble is, and in which direction.
vec4 pebble(vec3 p) {
	vec3 cell = floor(p);
	vec3 in_cell = fract(p);
	vec4 best = vec4(0.0, 0.0, 0.0, 9.0);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 at = vec3(float(x), float(y), float(z));
		vec3 gap = at + 0.2 + 0.6 * hash3(cell + at) - in_cell;
		float far = dot(gap, gap);
		if (far < best.w) best = vec4(gap, far);
	}
	best.w = sqrt(best.w);
	return best;
}

// How far from the nearest seam, on a ball of size 1.
float seam(vec3 p) {
	float curve = abs(abs(p.x) - 0.56 - 0.17 * (p.z * p.z - p.y * p.y)) * 1.12;
	return min(min(abs(p.x), abs(p.y)), curve);
}

void fragment() {
	vec3 p = normalize(place);
	float soft = fwidth(seam(p));
	float gap = seam(p);
	float black = 1.0 - smoothstep(0.024 - soft, 0.024 + soft, gap);
	float dip = 1.0 - smoothstep(0.012, 0.05, gap);
	vec4 dot_at = pebble(p * 46.0);
	float near = clamp(1.4 - length(fwidth(p)) * 46.0, 0.0, 1.0);
	float bump = smoothstep(0.62, 0.15, dot_at.w);
	vec3 color = leather * mix(0.94, 0.74 + 0.36 * bump, near);
	ALBEDO = mix(color, vec3(0.022, 0.020, 0.019), black);
	ROUGHNESS = mix(0.58 - 0.1 * bump * near, 0.7, black);
	SPECULAR = 0.42;
	AO = 1.0 - dip * 0.3;
	// The sides of the pebbles and of the seams catch the light.
	vec3 lean = -dot_at.xyz * smoothstep(0.1, 0.45, dot_at.w) * 0.75 * near * (1.0 - black);
	float step_size = 0.01;
	vec3 down = vec3(seam(p + vec3(step_size, 0.0, 0.0)), seam(p + vec3(0.0, step_size, 0.0)), seam(p + vec3(0.0, 0.0, step_size))) - gap;
	lean -= down / step_size * 0.55 * smoothstep(0.0, 0.02, gap) * (1.0 - smoothstep(0.03, 0.055, gap));
	vec3 n = normalize(p + lean);
	NORMAL = normalize((VIEW_MATRIX * vec4(way_x * n.x + way_y * n.y + way_z * n.z, 0.0)).xyz);
}
