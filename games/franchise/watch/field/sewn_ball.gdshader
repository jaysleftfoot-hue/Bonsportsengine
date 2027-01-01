shader_type spatial;
// A baseball: two strips of white leather, held together by 108 pairs of red stitches along one closed seam.

// How far it turns while one picture is taken, as an axis on the ball times an angle. A fast ball smears its seams.
uniform vec3 sweep = vec3(0.0);

// The seam on a ball of size 1 is (A cos t + B cos 3t, A sin t - B sin 3t, 2 sqrt(A B) sin 2t). It leaves the strips as narrow
// as on a real ball: an inch and a bit between the two bends.
const float A = 0.68;
const float B = 0.32;
const float C = 0.93295;
// A stitch on either side of the seam, from and to, with the ball's radius as 1, and how much later its outer end comes.
const float IN = 0.014;
const float OUT = 0.112;
const float LEANS = 5.5;

varying vec3 spot;

void vertex() {
	spot = VERTEX;
}

// How far beside the seam, and how far along it from 0 to TAU.
vec2 seam(vec3 p) {
	// Half the ball is like the other half turned round, so half the seam is enough to start from.
	float best = -2.0;
	float t = 0.0;
	for (int i = 0; i < 20; i++) {
		float at = float(i) * (TAU / 20.0);
		float c = cos(at);
		float s = sin(at);
		float near = dot(p, vec3(A * c + B * c * (4.0 * c * c - 3.0), A * s - B * s * (3.0 - 4.0 * s * s), C * 2.0 * s * c));
		if (near > best) {
			best = near;
			t = at;
		}
	}
	vec3 on = vec3(0.0);
	vec3 way = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		vec3 c = cos(t * vec3(1.0, 3.0, 2.0));
		vec3 s = sin(t * vec3(1.0, 3.0, 2.0));
		on = vec3(A * c.x + B * c.y, A * s.x - B * s.y, C * s.z);
		way = vec3(-A * s.x - 3.0 * B * s.y, A * c.x - 3.0 * B * c.y, 2.0 * C * c.z);
		vec3 bends = vec3(-A * c.x - 9.0 * B * c.y, -A * s.x + 9.0 * B * s.y, -4.0 * C * s.z);
		float turns = dot(p, bends);
		t -= clamp(dot(p, way) / (turns < -0.1 ? turns : -0.1), -0.16, 0.16);
	}
	return vec2(dot(p - on, normalize(cross(on, way))), t);
}

// How much of a pixel of this width lies between two lines.
float share(float at, float low, float high, float pixel) {
	return max(min(at + pixel * 0.5, high) - max(at - pixel * 0.5, low), 0.0) / pixel;
}

// Red thread, the dark line where the leather meets, and how high it stands.
vec3 sewn(vec3 p, float pixel) {
	vec2 at = seam(p);
	float off = abs(at.x);
	float band = share(off, IN, OUT, pixel);
	float along = abs(fract(at.y * 108.0 / TAU + off * LEANS) - 0.5);
	float wide = pixel * 9.8;
	// Too small to tell one thread from the next: their mean.
	float thread = mix(smoothstep(0.17 + wide * 0.5, 0.17 - wide * 0.5, along), 0.34, smoothstep(0.45, 0.9, wide));
	float line = share(off, -0.007, 0.007, pixel);
	float high = smoothstep(0.15, 0.03, off) * 0.6 - smoothstep(0.012, 0.0, off) * 0.5 + band * thread * 0.5;
	return vec3(band * thread, line, high);
}

void fragment() {
	vec3 p = normalize(spot);
	float pixel = max(length(fwidth(p)) * 0.75, 0.0005);
	vec3 drawn = vec3(0.0);
	float angle = length(sweep);
	if (angle < 0.03) {
		drawn = sewn(p, pixel);
	} else {
		vec3 axis = sweep / angle;
		vec3 across = cross(axis, p);
		vec3 rest = axis * dot(axis, p);
		for (int i = 0; i < 10; i++) {
			float turn = angle * (float(i) + 0.5) / 10.0 - angle * 0.5;
			drawn += sewn(rest + (p - rest) * cos(turn) + across * sin(turn), max(pixel, angle * 0.08)) * 0.1;
		}
	}
	vec3 leather = vec3(0.86, 0.84, 0.78);
	// Rubbed with mud before the game.
	leather *= 0.985 + 0.015 * sin(p.x * 7.0 + p.y * 5.0) * sin(p.z * 6.0);
	vec3 color = mix(leather, vec3(0.30, 0.25, 0.22), drawn.y * 0.55);
	ALBEDO = mix(color, vec3(0.52, 0.018, 0.028), drawn.x);
	float near = smoothstep(0.05, 0.015, pixel) * smoothstep(0.3, 0.0, angle);
	if (near > 0.0) {
		vec3 a = dFdx(VERTEX);
		vec3 b = dFdy(VERTEX);
		vec3 one = cross(b, NORMAL);
		vec3 two = cross(NORMAL, a);
		float area = dot(a, one);
		float high = drawn.z * 0.0011 * near;
		float limit = 0.6 * max(length(a), length(b));
		vec3 slope = sign(area) * (clamp(dFdx(high), -limit, limit) * one + clamp(dFdy(high), -limit, limit) * two);
		NORMAL = normalize(max(abs(area), 1e-12) * NORMAL - slope);
	}
	ROUGHNESS = mix(0.50, 0.72, drawn.x);
	SPECULAR = 0.4;
}
