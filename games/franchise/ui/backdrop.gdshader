shader_type canvas_item;
// The four backdrops: 0 pale plaster (pro baseball), 1 plaster in the school's color, 2 dark glass over a stadium
// (pro football), 4 a dark hall over a court (pro basketball), 3 the school's color between torn black paper (college football).
uniform int kind = 0;
uniform vec4 main : source_color;
uniform vec4 second : source_color;
uniform sampler2D photo : source_color, filter_linear_mipmap;
uniform float moving = 1.0;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float cloud(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.03 + 17.0; a *= 0.5; } return v; }
// 1 inside a slanted stroke of a dry brush.
float brush(vec2 p, float at, float wide, float rough) {
	float along = p.y + p.x * 0.55; float across = p.x - p.y * 0.42 - at;
	float edge = wide + (cloud(vec2(along * 5.0, across * 2.0)) - 0.5) * rough;
	float hair = smoothstep(0.30, 0.62, noise(vec2(across * 150.0, along * 3.0)) + 0.35 * (1.0 - abs(across) / wide) + 0.16);
	return smoothstep(edge, edge - 0.006, abs(across)) * hair;
}

void fragment() {
	vec2 uv = UV; vec2 p = vec2(UV.x * 1.7778, UV.y);
	vec3 color;
	if (kind < 2) {
		float wall = cloud(p * 3.0) * 0.6 + cloud(p * 14.0) * 0.4;
		float pits = smoothstep(0.70, 0.80, noise(p * 90.0)) * 0.5 + smoothstep(0.78, 0.86, noise(p * 210.0)) * 0.5;
		vec3 base = kind == 0 ? vec3(0.70, 0.69, 0.665) : main.rgb * 0.62 + 0.012;
		color = base * (0.72 + 0.50 * wall) * (1.0 - 0.22 * pits);
		vec3 paint = kind == 0 ? main.rgb : mix(main.rgb, vec3(0.0), 0.45);
		color = mix(color, paint * (0.85 + 0.3 * wall), brush(p, 1.62, 0.105, 0.16) * 0.95);
		color = mix(color, second.rgb * (0.85 + 0.25 * wall), brush(p, 1.44, 0.022, 0.05) * 0.9);
		color = mix(color, paint * (0.85 + 0.3 * wall), brush(p, -0.34, 0.11, 0.18) * 0.95);
		color = mix(color, second.rgb * (0.85 + 0.25 * wall), brush(p, -0.165, 0.014, 0.05) * 0.9);
		float dots = smoothstep(0.90, 0.93, noise(p * 60.0 + 8.0)) * smoothstep(0.45, 0.0, min(abs(p.x - p.y * 0.42 - 1.42), abs(p.x - p.y * 0.42 + 0.14)));
		color = mix(color, paint, dots * 0.8);
	} else if (kind == 2) {
		vec3 seen = textureLod(photo, uv * vec2(1.0, 0.92) + vec2(0.0, 0.05), 2.6).rgb;
		float light = dot(seen, vec3(0.3, 0.6, 0.1));
		vec3 night = mix(vec3(0.008, 0.013, 0.026), main.rgb, 0.10);
		color = night + mix(vec3(light) * vec3(0.30, 0.44, 0.75), main.rgb * light * 1.8, 0.45) * 0.28 * smoothstep(0.1, 1.0, uv.y);
		float t = TIME * 0.012 * moving;
		for (int i = 0; i < 7; i++) {
			float k = float(i);
			float at = fract(hash(vec2(k, 3.0)) + t * (0.4 + hash(vec2(k, 9.0)))) * 2.6 - 0.35;
			float wide = 0.03 + 0.20 * hash(vec2(k, 5.0));
			float across = (p.x - p.y * 0.62 - at) / wide;
			float glass = smoothstep(0.5, 0.49, abs(across)) * (0.25 + 0.75 * smoothstep(-0.5, 0.5, across));
			vec3 tint = i % 3 == 1 ? second.rgb : mix(main.rgb, vec3(0.35, 0.6, 1.0), 0.35);
			color += tint * glass * (0.050 + 0.045 * hash(vec2(k, 7.0))) * (0.45 + 0.8 * uv.y);
			color += tint * smoothstep(0.012, 0.0, abs(across - 0.5) * wide * 4.0) * 0.16 * (1.0 - uv.y * 0.6);
		}
		color *= 1.0 - 0.35 * smoothstep(0.35, 0.95, abs(uv.x - 0.5) * 1.4);
	} else if (kind == 4) {
		// A dark wall with leaning planes of light, and a wooden floor that shines below.
		color = mix(vec3(0.010, 0.010, 0.014), main.rgb * 0.20, smoothstep(1.1, 0.0, length((uv - vec2(0.52, 0.34)) * vec2(1.25, 1.0))));
		float t = TIME * 0.010 * moving;
		for (int i = 0; i < 5; i++) {
			float k = float(i);
			float at = fract(hash(vec2(k, 13.0)) + t * (0.5 + hash(vec2(k, 19.0)))) * 2.7 - 0.45;
			float wide = 0.10 + 0.26 * hash(vec2(k, 15.0));
			float across = (p.x + p.y * 0.34 - at) / wide;
			vec3 tint = i % 2 == 0 ? main.rgb : second.rgb * 0.6;
			color += tint * smoothstep(0.5, 0.492, abs(across)) * (0.030 + 0.05 * hash(vec2(k, 17.0))) * (0.3 + 0.9 * smoothstep(-0.5, 0.5, across));
		}
		if (uv.y > 0.70) {
			float far = 0.12 / (uv.y - 0.62);
			vec2 floor_at = vec2((uv.x - 0.5) * far * 9.0, far * 7.0);
			float plank = floor(floor_at.x * 5.0);
			float wood = 0.75 + 0.25 * hash(vec2(plank, floor(floor_at.y * 0.8 + hash(vec2(plank, 2.0)) * 5.0)));
			vec3 boards = vec3(0.20, 0.105, 0.045) * wood * 0.55;
			float ring = abs(length(vec2(floor_at.x, (floor_at.y - 3.6) * 1.1)) - 1.25);
			boards = mix(boards, main.rgb * 0.55, smoothstep(0.07, 0.05, ring));
			boards += main.rgb * 0.10 * smoothstep(0.5, 0.0, abs(uv.x - 0.52));
			color = mix(color, boards, 0.75 * smoothstep(0.70, 0.80, uv.y));
		}
		color *= 1.0 - 0.45 * smoothstep(0.35, 0.95, abs(uv.x - 0.5) * 1.4);
	} else {
		float grain = cloud(p * 7.0) * 0.55 + noise(p * 320.0) * 0.45;
		vec3 seen = textureLod(photo, uv, 2.2).rgb;
		color = main.rgb * (0.40 + 0.42 * grain) + main.rgb * dot(seen, vec3(0.33)) * 0.55;
		color = mix(color, second.rgb * 0.8, brush(p, 1.58, 0.05, 0.10) * 0.45);
		color *= 1.0 - 0.5 * smoothstep(0.2, 0.9, length((uv - 0.5) * vec2(1.0, 0.8)));
		float tear = (cloud(vec2(p.x * 9.0, 2.0)) - 0.5) * 0.045 + (noise(vec2(p.x * 90.0, 4.0)) - 0.5) * 0.007;
		float low = uv.y - 0.950 + tear; float up = 0.146 - uv.y + tear;
		float paper = max(low, up);
		color = mix(color, vec3(0.80, 0.79, 0.76) * (0.75 + 0.3 * grain), smoothstep(-0.0095, -0.0075, paper));
		color = mix(color, vec3(0.012, 0.012, 0.014) + 0.012 * grain, smoothstep(-0.0010, 0.0015, paper));
	}
	COLOR = vec4(color, 1.0);
}
