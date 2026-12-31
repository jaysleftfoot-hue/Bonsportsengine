shader_type spatial;
// Fans in the sun. Custom data is the shirt (rgb) and a random number (a). Vertex red marks the head. From BonHockey's crowd.
uniform float excitement : hint_range(0.0, 1.0) = 0.0;
varying vec3 paint;

void vertex() {
	vec3 shirt = INSTANCE_CUSTOM.rgb;
	float luck = INSTANCE_CUSTOM.a;
	vec3 tones[4] = vec3[](vec3(0.62, 0.40, 0.29), vec3(0.50, 0.31, 0.21), vec3(0.30, 0.17, 0.11), vec3(0.15, 0.085, 0.055));
	vec3 skin = tones[int(fract(luck * 7.31) * 3.99)];
	vec3 hair = mix(vec3(0.03, 0.02, 0.015), vec3(0.30, 0.19, 0.09), step(0.7, fract(luck * 13.7)));
	// Every other one wears a cap.
	hair = mix(hair, vec3(0.045, 0.06, 0.14), step(0.5, fract(luck * 23.1)));
	vec3 head = mix(skin, hair, max(step(1.10, VERTEX.y), step(0.04, -VERTEX.z) * step(0.96, VERTEX.y)));
	paint = mix(shirt, head, step(0.5, COLOR.r));
	paint = mix(paint, mix(vec3(0.05, 0.07, 0.14), vec3(0.25, 0.20, 0.13), step(0.5, fract(luck * 5.7))), step(VERTEX.y, 0.44));
	float eager = excitement * step(0.12, fract(luck * 5.3));
	VERTEX.y += eager * (0.28 + 0.16 * abs(sin(TIME * (6.0 + 2.0 * luck) + luck * 40.0)));
	VERTEX.x += 0.03 * sin(TIME * (0.6 + luck) + luck * 50.0) * smoothstep(0.3, 1.2, VERTEX.y);
}

void fragment() {
	ALBEDO = paint;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
}
