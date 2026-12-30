class_name Backdrop
extends TextureRect
## The gym behind every page: dark, out of focus and tinted with the team's color. The pictures in ui/backdrops
## were taken in the game's own 3D gym.

const FOLDER := "res://ui/backdrops/"
const SHADER := "shader_type canvas_item;
uniform vec4 base : source_color;
uniform vec4 tint : source_color;
uniform float shift = 0.0;
float beam(float away, float thick) { return 1.0 - smoothstep(thick * 0.7, thick * 1.3, abs(away)); }
// One roof beam: two long bars with a zigzag between them.
float truss(vec2 at, float middle, float tall, float bays) {
	float y = (at.y - middle - (at.x - 0.5) * (at.x - 0.5) * 0.18) / tall;
	float zig = abs(fract(at.x * bays) - 0.5) * 2.0 - 0.5;
	float inside = step(abs(y), 0.5);
	return max(max(beam(y - 0.5, 0.07), beam(y + 0.5, 0.07)), inside * max(beam(y - zig, 0.10) * 0.8, beam(fract(at.x * bays + 0.5) - 0.5, 0.025) * 0.6));
}
void fragment() {
	vec3 seen = texture(TEXTURE, UV * vec2(0.96, 1.0) + vec2(shift, 0.0)).rgb;
	float light = dot(seen, vec3(0.3, 0.6, 0.1));
	vec3 mood = mix(seen, tint.rgb * light * 1.9, 0.62) * 0.42;
	// The steel of the roof, tinted like the rest, lit from below.
	vec2 roof = UV + vec2(shift, 0.0);
	mood += (tint.rgb * 0.5 + 0.10) * (truss(roof, 0.10, 0.17, 7.0) * 0.55 + truss(roof + vec2(0.06, 0.0), 0.36, 0.11, 10.0) * 0.30 + truss(roof, 0.58, 0.07, 14.0) * 0.16);
	float dark = smoothstep(1.25, 0.1, length((SCREEN_UV - vec2(0.5, 0.12)) * vec2(1.0, 1.25)));
	COLOR = vec4(mix(base.rgb, mood, 0.25 + 0.55 * dark), 1.0);
}"

static var _shader: Shader

var _material := ShaderMaterial.new()


func _init(team: Team = null) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	_material.shader = _shader
	_material.set_shader_parameter("shift", 0.0)
	material = _material
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	show_team(team)


func show_team(team: Team) -> void:
	texture = arena_picture(team, true)
	_material.set_shader_parameter("base", UiKit.BACKGROUND)
	_material.set_shader_parameter("tint", Palette.mark_color(team.primary, team.secondary, UiKit.PANEL, 3.0) if team else Color("c98a4b"))


## Moves the picture a little, so that every page looks from another spot. `spot` goes from 0 to 1.
func look_from(spot: float) -> void:
	if UiKit.motion:
		create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).tween_property(_material, "shader_parameter/shift", spot * 0.04, 0.45)


## The gym a team plays in. Every school has the same one for now, seen from one of two places.
static func arena_picture(team: Team, soft := false) -> Texture2D:
	var other := team != null and absi(hash(team.id)) % 2 == 1
	var name := ("basket_soft" if other else "court_soft") if soft else ("basket_far" if other else "basket")
	return load("%s%s.webp" % [FOLDER, name])
