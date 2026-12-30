shader_type canvas_item;
#include "common.gdshaderinc"
// An old wool blanket with stripes, a row of pennants and worn, faded paper colors. Light, so that dark ink reads on it.
void fragment() {
	vec2 p = UV * vec2(1920.0, 1080.0);
	vec3 cream = vec3(0.89, 0.81, 0.655);
	vec3 c = cream;
	vec3 red = vec3(0.80, 0.60, 0.48); vec3 green = vec3(0.70, 0.70, 0.52); vec3 gold = vec3(0.88, 0.73, 0.45);
	// Broad stripes across, as on an old blanket.
	float y = p.y;
	if (y > 640.0 && y < 740.0) c = red;
	if (y > 760.0 && y < 780.0) c = green;
	if (y > 600.0 && y < 620.0) c = green;
	if (y > 860.0 && y < 960.0) c = gold;
	if (y > 980.0 && y < 990.0) c = red;
	if (y > 830.0 && y < 840.0) c = red;
	// Pennants on a string.
	float along = mod(p.x + 40.0, 120.0) - 60.0;
	float line = 150.0 + 26.0 * cos((p.x - 960.0) / 960.0 * 3.14159 * 2.0);
	float down = y - line;
	float which = mod(floor((p.x + 40.0) / 120.0), 3.0);
	vec3 felt = which < 0.5 ? red : (which < 1.5 ? green : gold);
	if (down > 0.0 && down < 130.0 && abs(along) < 46.0 * (1.0 - down / 130.0)) c = felt * (down < 12.0 ? 1.07 : 1.0);
	if (abs(down) < 2.0) c = vec3(0.62, 0.50, 0.36);
	// Knitted wool: small Vs.
	vec2 k = vec2(mod(p.x, 10.0) - 5.0, mod(p.y + abs(mod(p.x, 10.0) - 5.0) * 0.9, 8.0));
	c *= 0.95 + 0.06 * smoothstep(0.0, 3.0, min(k.y, 8.0 - k.y)) * smoothstep(0.0, 1.5, abs(k.x));
	c *= 0.93 + 0.12 * cloud(UV * vec2(9.0, 5.0));
	c *= 0.98 + 0.04 * hash(p);
	COLOR = vec4(min(c, vec3(1.0)), 1.0);
}
