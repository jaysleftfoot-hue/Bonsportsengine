shader_type spatial;
render_mode unshaded, blend_mix, fog_disabled;
// A polished floor. The boxes stand upside down below it and are seen through it, less the farther down they are.
uniform vec3 tint : source_color = vec3(0.16, 0.24, 0.42);
uniform float shine = 0.46;
varying vec3 at;

float speck(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float cloud(vec2 p) {
	vec2 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(speck(i), speck(i + vec2(1, 0)), f.x), mix(speck(i + vec2(0, 1)), speck(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float worn = cloud(at.xz * vec2(1.3, 5.0)) * 0.4 + cloud(at.xz * vec2(9.0, 31.0)) * 0.35 + cloud(at.xz * vec2(31.0, 9.0)) * 0.25;
	float far = smoothstep(5.0, -9.0, at.z);
	vec3 color = tint * mix(0.10, 0.55, far) * (0.7 + 0.6 * worn);
	// The floodlights, drawn out toward the viewer on the floor.
	float from = SCREEN_UV.x + (cloud(at.xz * vec2(5.0, 14.0)) - 0.5) * 0.03;
	float beams = 0.0;
	for (int i = 0; i < 5; i++) {
		float middle = 0.5 + (float(i) - 2.0) * 0.235;
		beams += exp(-pow((from - middle) * 17.0, 2.0)) * (i == 2 ? 1.0 : 0.75);
	}
	float reach = smoothstep(0.02, 0.26, SCREEN_UV.y - 0.5) * smoothstep(1.02, 0.62, SCREEN_UV.y);
	color += beams * reach * vec3(0.20, 0.29, 0.52) * (0.35 + 0.9 * worn);
	ALBEDO = color;
	float fades = smoothstep(3.2, 0.3, at.z) * smoothstep(0.92, 0.64, SCREEN_UV.y);
	ALPHA = 1.0 - shine * fades * (0.75 + 0.5 * worn);
}
