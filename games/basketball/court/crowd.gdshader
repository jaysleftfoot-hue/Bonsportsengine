shader_type spatial;
render_mode cull_disabled;
// People in the seats, see crowd.gd. Custom data is the shirt (rgb) and in a: a random number under 1, plus 1 for the visitors' people
// and 2 for the students. The vertex color's red says what a point is (0 = shirt, 0.25 = trousers, 0.5 = skin, 0.75 = hair, 1 = shoes),
// green how far down the arm it is. CUSTOM0 is where the point goes when he stands up, and CUSTOM1 when his arms go up as well.

// How loud the people of the home team (x) and of the visitors (y) are, 0 to 1.
uniform vec2 joy = vec2(0.0);
// 0 = leaning back, 1 = on the edge of the seat.
uniform float tense = 0.0;
// Seconds that went by, so that they stop with the game.
uniform float now = 0.0;
varying vec3 paint;

void vertex() {
	float kind = floor(INSTANCE_CUSTOM.a);
	float luck = fract(INSTANCE_CUSTOM.a);
	float other = fract(luck * 7.31);
	float third = fract(luck * 23.17);
	float glad = kind == 1.0 ? joy.y : joy.x;
	glad = kind == 2.0 ? max(min(glad * 1.6, 1.0), 0.45) : glad;
	// Some are on their feet at once, some clap where they sit.
	float up = smoothstep(0.30 + 0.5 * other, 0.50 + 0.5 * other, glad);
	float arms = up * step(0.45, third) * smoothstep(0.5, 0.7, glad);
	float claps = smoothstep(0.15 + 0.3 * other, 0.35 + 0.3 * other, glad) * (1.0 - arms);
	vec3 seated = VERTEX;
	// Nobody sits quite like his neighbour.
	float high = smoothstep(0.45, 1.2, seated.y);
	seated.z += high * (0.10 * (other - 0.6) + 0.13 * tense * third + 0.012 * sin(now * (0.5 + 0.6 * luck) + luck * 50.0));
	seated.x += high * (0.06 * (third - 0.5) + 0.02 * sin(now * (0.33 + 0.4 * other) + luck * 90.0));
	vec3 cheering = CUSTOM1.xyz;
	cheering.x += COLOR.g * 0.10 * sin(now * (7.0 + 3.0 * other) + luck * 40.0);
	vec3 at = mix(seated, mix(CUSTOM0.xyz, cheering, arms), up);
	at.y += up * arms * 0.06 * abs(sin(now * (5.0 + 2.5 * luck) + luck * 40.0)) * step(0.5, fract(luck * 3.7));
	// Hands together in front of the chest.
	float beat = 0.5 + 0.5 * sin(now * (13.0 + 4.0 * other) + luck * 60.0);
	float hand = smoothstep(0.4, 1.0, COLOR.g) * claps;
	at = mix(at, vec3(sign(VERTEX.x) * (0.03 + 0.09 * beat) + (at.x - sign(VERTEX.x) * 0.15) * 0.3, mix(0.92, 1.30, up) + (at.y - mix(0.62, 1.0, up)) * 0.5, mix(0.18, 0.38, up)), hand);
	VERTEX = at;
	vec3 tones[5] = vec3[](vec3(0.56, 0.35, 0.25), vec3(0.48, 0.29, 0.20), vec3(0.33, 0.19, 0.12), vec3(0.17, 0.09, 0.055), vec3(0.10, 0.052, 0.033));
	vec3 skin = tones[int(fract(luck * 11.3) * 4.99)];
	vec3 hair = mix(vec3(0.012, 0.009, 0.007), vec3(0.16, 0.09, 0.04), step(0.6, fract(luck * 13.7)) * fract(luck * 31.0));
	// Some caps in the shirt's color, and some grey hair.
	hair = mix(hair, INSTANCE_CUSTOM.rgb * 0.8, step(0.82, fract(luck * 41.3)));
	hair = mix(hair, vec3(0.30, 0.29, 0.28), step(0.90, fract(luck * 53.9)));
	vec3 legs = mix(vec3(0.030, 0.042, 0.075), mix(vec3(0.018), vec3(0.22, 0.17, 0.11), step(0.7, fract(luck * 17.9))), step(0.5, fract(luck * 5.7)));
	float part = COLOR.r;
	paint = part < 0.125 ? INSTANCE_CUSTOM.rgb : (part < 0.375 ? legs : (part < 0.625 ? skin : (part < 0.875 ? hair : vec3(0.05 + 0.4 * step(0.5, third)))));
	// Half of them have long sleeves.
	paint = COLOR.g > 0.35 && COLOR.g < 0.85 && fract(luck * 19.1) > 0.5 ? INSTANCE_CUSTOM.rgb : paint;
	// Under the seats and between the knees it is dark.
	paint *= mix(0.45, 1.0, smoothstep(0.0, 0.7, VERTEX.y));
}

void fragment() {
	ALBEDO = paint;
	ROUGHNESS = 0.92;
	SPECULAR = 0.12;
}
