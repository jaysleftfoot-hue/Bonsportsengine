class_name Backdrop
extends TextureRect
## The coach's office at night behind every page: dark, nearly in one color, with the light of the game tape flickering on the
## walls. Pages about a team or a conference color it their own way. The picture was made in the game's engine with tools/render_office.gd.

const FOLDER := "res://assets/basketball/college/backdrops/"
const NIGHT := Color("2b4f9c")
const SHADER := "shader_type canvas_item;
uniform vec4 base : source_color;
uniform vec4 tint : source_color;
uniform float shift = 0.0;
uniform float alive = 1.0;
void fragment() {
	vec3 seen = texture(TEXTURE, UV * vec2(0.94, 0.94) + vec2(shift, 0.02)).rgb;
	float light = dot(seen, vec3(0.3, 0.6, 0.1));
	// The game tape: its light changes with every cut.
	float cut = floor(TIME * 1.7);
	float now = fract(sin(cut * 12.9) * 4375.5);
	float next = fract(sin((cut + 1.0) * 12.9) * 4375.5);
	float tape = mix(now, next, smoothstep(0.75, 1.0, fract(TIME * 1.7)));
	float near = smoothstep(0.75, 0.0, length((UV - vec2(0.02, 0.62)) * vec2(1.0, 0.7)));
	light *= 1.0 + alive * (tape - 0.4) * 0.7 * near;
	vec3 mood = mix(seen * light * 0.6, tint.rgb * light * 1.25, 0.86);
	// A slow beam, like a car going by outside.
	float beam = smoothstep(0.10, 0.0, abs(UV.x + UV.y * 0.35 - fract(TIME * 0.035) * 2.4 + 0.5));
	mood += alive * tint.rgb * beam * (0.05 + light * 0.22);
	float edge = smoothstep(1.35, 0.25, length((UV - vec2(0.5, 0.45)) * vec2(1.1, 1.3)));
	COLOR = vec4(mix(base.rgb, mood, 0.22 + 0.55 * edge), 1.0);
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
	texture = load(FOLDER + "office.webp")
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	show_team(team)


## Blue as the night, or in the colors of a team.
func show_team(team: Team) -> void:
	_material.set_shader_parameter("base", UiKit.BACKGROUND)
	_material.set_shader_parameter("tint", tint_of(team.primary, team.secondary) if team else NIGHT)
	_material.set_shader_parameter("alive", 1.0 if UiKit.motion else 0.0)


## Changes the color of the room, softly.
func tint_to(color: Color) -> void:
	if UiKit.motion:
		create_tween().tween_property(_material, "shader_parameter/tint", color, 0.35)
	else:
		_material.set_shader_parameter("tint", color)


static func tint_of(first: Color, second: Color) -> Color:
	return Palette.mark_color(first, second, Color("0a0c10"), 2.4)


## Moves the picture a little, so that every page looks from another spot. `spot` goes from 0 to 1.
func look_from(spot: float) -> void:
	if UiKit.motion:
		create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).tween_property(_material, "shader_parameter/shift", spot * 0.06, 0.45)


## The gym a team plays in. Every school has the same one for now, seen from one of two places.
static func arena_picture(team: Team, soft := false) -> Texture2D:
	var other := team != null and absi(hash(team.id)) % 2 == 1
	var name := ("basket_soft" if other else "court_soft") if soft else ("basket_far" if other else "basket")
	return load("%s%s.webp" % [FOLDER, name])
