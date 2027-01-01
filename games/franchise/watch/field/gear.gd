class_name Gear
extends RefCounted
## Helmets, caps, masks, a chest protector and leg guards in a team's colors. watch/tools/gear.js makes the models, after photos
## of real ones. Head pieces sit round the middle of a hat, the leg guard's y goes down the shin and its z forward.

static var _looks := {}


static func make(kind: String, main: Color, second: Color, pads := Color.BLACK, steel := Color("9da1a6")) -> MeshInstance3D:
	var key := "%s %s %s %s" % [main.to_html(), second.to_html(), pads.to_html(), kind == "umpire_mask"]
	if not _looks.has(key):
		var look := ShaderMaterial.new()
		look.shader = load("res://watch/field/gear.gdshader")
		look.set_shader_parameter("main", main)
		look.set_shader_parameter("second", pads if kind == "umpire_mask" else second)
		look.set_shader_parameter("steel", steel)
		look.set_shader_parameter("grain", load("res://assets/shared/players/materials/leather.png"))
		_looks[key] = look
	var made := MeshInstance3D.new()
	made.mesh = load("res://assets/baseball/shared/gear/%s.res" % kind)
	made.material_override = _looks[key]
	return made
