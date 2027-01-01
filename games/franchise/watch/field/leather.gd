class_name Leather
extends RefCounted
## Baseball gloves: an infielder's with a post web, a "webbed" one with a woven web for pitchers and the outfield, the mitt for
## first base and the catcher's. watch/tools/gloves.js makes the models, after photos of real ones.
##
## A glove points along +y from the wrist and its pocket opens towards +z. On a left hand the thumb is at -x; for a right hand
## it is mirrored.

const KINDS: Array[String] = ["glove", "webbed", "first", "mitt"]
## Leather, palm, laces, binding.
const COLORS: Array = [["a8602c", "93501f", "c79458", "1c1512"], ["1f1c1b", "2a2422", "c39a62", "141211"], ["cf9f62", "bd8a4e", "54301a", "2f1d12"], ["6f3b1e", "5b2e17", "b98550", "15100e"], ["232020", "2c2725", "a3231d", "a3231d"], ["bd7a38", "a5652b", "e6cfa4", "e6cfa4"]]
## Where a ball lies in the pocket.
const POCKET := Vector3(-0.030, 0.140, 0.052)

static var _looks := {}


static func make(kind: String, side: String, color: int) -> MeshInstance3D:
	var key := color % COLORS.size()
	if not _looks.has(key):
		var look := ShaderMaterial.new()
		look.shader = load("res://watch/field/leather.gdshader")
		for i in 4:
			look.set_shader_parameter(["leather", "palm", "lace", "edge"][i], Color(COLORS[key][i]))
		look.set_shader_parameter("grain", load("res://assets/shared/players/materials/leather.png"))
		_looks[key] = look
	var made := MeshInstance3D.new()
	made.mesh = load("res://assets/baseball/shared/gloves/%s.res" % kind)
	made.material_override = _looks[key]
	if side == "R":
		made.scale.x = -1.0
	return made
