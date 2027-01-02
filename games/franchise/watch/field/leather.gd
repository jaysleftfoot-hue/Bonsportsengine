class_name Leather
extends RefCounted
## Baseball gloves: an infielder's, an outfielder's, the mitt for first base and the catcher's, some with more than one web.
## watch/tools/leather.js builds the models round the hand of our players, after photos of real ones. What a man's own looks like is in
## GloveStyle.
##
## A glove points along +y from the wrist and its pocket opens towards +z. On a left hand the thumb is at -x; for a right hand
## it is mirrored.

## Where the middle of a ball is that lies in the pocket of each, on the leather and not in it: to the thumb, along the fingers and out
## of the palm, in meters from the wrist. The models are built so that it is there.
const POCKETS := {"mitt": Vector3(0.004, 0.132, 0.0725), "first": Vector3(0.004, 0.112, 0.0660), "first_h": Vector3(0.004, 0.112, 0.0660), "glove": Vector3(0.004, 0.124, 0.0535), "post": Vector3(0.004, 0.124, 0.0535), "basket": Vector3(0.004, 0.131, 0.0494), "webbed": Vector3(0.004, 0.140, 0.0475), "webbed_h": Vector3(0.004, 0.140, 0.0475)}

static var _looks := {}


## The model for what he does on the field, with the web he likes where there is a choice. An infielder's is short and shallow, so that he
## has the ball out at once; an outfielder's long and deep for fly balls; a pitcher hides the ball in his, so nobody can look through it.
static func kind(role: String, word: String) -> String:
	var web := str(GloveStyle.WEBS[GloveStyle.read(word)[4]][1])
	match role:
		"catcher":
			return "mitt"
		"first":
			return "first_h" if web in ["h", "closed"] else "first"
		"pitcher":
			return "basket"
		"field":
			return "post" if web in ["post", "trapeze"] else "glove"
	return "webbed_h" if web in ["h", "post"] else "webbed"


static func make(model: String, side: String, word: String, team: Color) -> MeshInstance3D:
	var key := word + team.to_html()
	if not _looks.has(key):
		if _looks.size() > 160:
			_looks.clear()
		var look := ShaderMaterial.new()
		look.shader = load("res://watch/field/leather.gdshader")
		var colors := GloveStyle.colors(word, team)
		for i in 4:
			look.set_shader_parameter(["leather", "palm", "lace", "edge"][i], colors[i])
		look.set_shader_parameter("grain", load("res://assets/shared/players/materials/leather.png"))
		look.set_shader_parameter("label", load("res://assets/baseball/shared/gloves/label.png"))
		look.set_shader_parameter("stamp", load("res://assets/baseball/shared/gloves/stamp.png"))
		look.set_shader_parameter("maker", GloveStyle.read(word)[5])
		_looks[key] = look
	var made := MeshInstance3D.new()
	made.mesh = load("res://assets/baseball/shared/gloves/%s.res" % model)
	made.material_override = _looks[key]
	if side == "R":
		made.scale.x = -1.0
	return made
