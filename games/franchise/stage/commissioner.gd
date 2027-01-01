class_name Commissioner
extends BallFigure
## Commissioner Bon, who announces the picks of every draft, in a suit and tie. Modelled by eye after the man himself.

const SUIT := preload("res://assets/shared/wear/suit.res")
const SUIT_SHADER := preload("res://stage/suit.gdshader")
const CLOTH := Color(0.040, 0.050, 0.085)
const LOOKS := {
	"skin": 1, "face": 4, "complexion": 2, "eyes": "green", "hair": "dark brown", "hair_style": "messy", "fade": "none", "lineup": "natural", "hair_design": "none", "hair_tips": "none", "hairline": "low",
	"brows": "heavy", "beard": "trimmed beard", "beard_density": 58, "scar": "none", "expression": "relaxed", "face_width": 66, "face_length": 46, "jaw": 60, "chin": 48, "cheeks": 88, "nose_size": 52, "nose_width": 62,
	"nose_bridge": 42, "mouth_width": 48, "eye_size": 46, "ears": 44, "redness": 70, "freckles": 38, "details": 211, "shoulders": 46, "legs": 44, "jersey_fit": "regular",
}
## What he does with his body, by name.
const POSES := {
	"desk": {"hips": Vector3(0, -0.02, 0), "pelvis": Vector3(0, 0.03, 0), "trunk": Vector3(0, 0.05, 0), "hl": Vector3(0.27, 1.165, 0.30), "hr": Vector3(-0.27, 1.165, 0.30), "pl": Vector3(-0.25, -1, 0), "pr": Vector3(0.25, -1, 0), "gl": Vector3(-0.25, 0, 1), "gr": Vector3(0.25, 0, 1), "grip": Vector2(0.22, 0.22), "el": Vector3(1, -0.2, -0.6), "er": Vector3(-1, -0.2, -0.6)},
	"read": {"hips": Vector3(0, -0.02, 0), "pelvis": Vector3(0, 0.03, 0), "trunk": Vector3(0, 0.04, 0), "head": Vector2(0, 0.38), "hl": Vector3(0.115, 1.24, 0.30), "hr": Vector3(-0.115, 1.24, 0.30), "pl": Vector3(-0.75, 0, -0.65), "pr": Vector3(0.75, 0, -0.65), "gl": Vector3(-0.15, 0.55, 0.8), "gr": Vector3(0.15, 0.55, 0.8), "grip": Vector2(0.5, 0.5), "el": Vector3(1, -0.7, -0.4), "er": Vector3(-1, -0.7, -0.4)},
	"apart": {"hl": Vector3(0.13, 1.34, 0.33), "hr": Vector3(-0.13, 1.33, 0.33), "pl": Vector3(-1, 0.05, -0.1), "pr": Vector3(1, 0.05, -0.1), "gl": Vector3(0.05, 0.75, 0.65), "gr": Vector3(-0.05, 0.75, 0.65), "grip": Vector2(0.08, 0.08), "el": Vector3(1, -0.7, -0.3), "er": Vector3(-1, -0.7, -0.3)},
	"clap": {"hl": Vector3(0.034, 1.34, 0.34), "hr": Vector3(-0.034, 1.33, 0.34), "pl": Vector3(-1, 0.05, -0.1), "pr": Vector3(1, 0.05, -0.1), "gl": Vector3(0.05, 0.75, 0.65), "gr": Vector3(-0.05, 0.75, 0.65), "grip": Vector2(0.08, 0.08), "el": Vector3(1, -0.7, -0.3), "er": Vector3(-1, -0.7, -0.3)},
}

static var _made := {}
static var _bare: Mesh
var _jacket := ShaderMaterial.new()
var _mouths: Array[Mesh] = []
var _mouth := 0
var _paint := {}
var _now := PackedFloat32Array()
var _card: MeshInstance3D


## Once he is in the scene.
func suit_up() -> void:
	var who := Player.new()
	who.id = 1
	who.first_name = "Commissioner"
	who.last_name = "Bon"
	who.hand = "R"
	who.age = 26
	who.looks = LOOKS.duplicate()
	PlayerRandomizer.fill(who, "commissioner")
	who.height = 72
	who.wingspan = 72
	who.weight = 205
	var club := Team.new()
	club.id = "BON"
	club.school = "Bon"
	club.name = "Sports"
	club.primary = Color("16233f")
	club.secondary = Color("c9a24a")
	club.uniform = {"home": {"design": "classic", "base": "#e9eaec", "shorts": "#0b0e17", "word": " ", "lines": 0}}
	dress(who, club, "home", "coach")
	# His own hair, which needs no cap.
	who.looks["hair_style"] = LOOKS["hair_style"]
	looks.wear(who, club)
	for name: String in looks._headgear:
		(looks._headgear[name] as MeshInstance3D).visible = false
	_jacket.shader = SUIT_SHADER
	_jacket.set_shader_parameter("grain", PlayerLooks.grain())
	_jacket.set_shader_parameter("cloth", CLOTH)
	tie(Color("7c1420"), Color("d9b45c"))
	var jacket := MeshInstance3D.new()
	jacket.name = "Jacket"
	jacket.mesh = SUIT
	skeleton.add_child(jacket)
	jacket.skin = BodyShape.new(who).fitted(_skins["shirt"])
	jacket.skeleton = NodePath("..")
	var white := Build.paint(Color("dfe1e5"), 0.8)
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	for piece: Array in [[0, _jacket], [1, white], [2, _jacket]]:
		jacket.set_surface_override_material(piece[0], piece[1])
	for name: String in ["shirt", "belt", "crew"]:
		if _parts.has(name):
			_show(name, false)
	(_parts["trousers_long"] as MeshInstance3D).material_override = Build.paint(CLOTH * 0.45, 0.9)
	# Of his own arms only the hands: the jacket covers the rest.
	(_parts["arms"] as MeshInstance3D).mesh = _hands((_parts["arms"] as MeshInstance3D).mesh, _skins["arms"])
	_skin_material.set_shader_parameter("shirt", 0.955)
	_skin_material.set_shader_parameter("shirt_color", CLOTH * 0.8)
	for part: String in ["shoe", "sole", "lace"]:
		_worn[part].set_shader_parameter("color", BLACK)
		_worn[part].set_shader_parameter("accent", BLACK)
	# His mouth, from shut to open.
	for wide: float in [0.0, 0.22, 0.45, 0.30]:
		var shapes := PlayerLooks.shapes_of(who)
		shapes["parted"] = wide
		if wide == 0.30:
			shapes["grin"] = 0.3
		_mouths.append(HeadShapes.made(shapes))
	_card = Build.box(self, Vector3(0.20, 0.13, 0.002), Vector3.ZERO, Build.paint(Color("f2efe6"), 0.8))
	_now = pose("desk").duplicate()
	_card.visible = false


## The mesh of his arms without everything that is under the jacket.
func _hands(whole: Mesh, skin: Skin) -> Mesh:
	if _bare:
		return _bare
	var shown := {}
	for i in skin.get_bind_count():
		var bone := str(skin.get_bind_name(i))
		if bone == "":
			bone = skeleton.get_bone_name(skin.get_bind_bone(i))
		for under: String in ["pelvis", "hips", "spine", "chest", "trunk", "clavicle", "shoulder", "upper_arm", "neck", "thigh", "shin"]:
			shown[i] = shown.get(i, true) and not bone.begins_with(under)
	_bare = ArrayMesh.new()
	for surface in whole.get_surface_count():
		var arrays := whole.surface_get_arrays(surface)
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var shares: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var each := bones.size() / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var kept := PackedInt32Array()
		var old: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in range(0, old.size(), 3):
			var seen := 0.0
			for k in 3:
				for j in each:
					if shown[bones[old[i + k] * each + j]]:
						seen += shares[old[i + k] * each + j]
			if seen > 2.0:
				kept.append_array([old[i], old[i + 1], old[i + 2]])
		arrays[Mesh.ARRAY_INDEX] = kept
		(_bare as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, whole.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	return _bare


func _hat(_club: Team, _role: String) -> void:
	pass


## A tie in the colors of the team that picks.
func tie(main: Color, line: Color) -> void:
	if main.get_luminance() > 0.5:
		var other := main
		main = line if line.get_luminance() < 0.5 else main.darkened(0.55)
		line = other
	_jacket.set_shader_parameter("tie", main)
	_jacket.set_shader_parameter("tie_stripe", line)


static func pose(name: String) -> PackedFloat32Array:
	if not _made.has(name):
		_made[name] = BodyPose.make(POSES[name])
	return _made[name]


## One picture further. does: desk, read or clap; speaks: whether he talks; sees: where he looks, in the world.
func go(step: float, clock: float, does: String, speaks: bool, sees: Vector3) -> void:
	var goal := pose("desk").duplicate() if does != "read" else pose("read").duplicate()
	var quick := 6.0
	if does == "clap":
		goal = pose("apart").duplicate()
		BodyPose.mix(goal, pose("clap"), pow(0.5 + 0.5 * sin(clock * 21.0), 1.5))
		quick = 30.0 if _now[BodyPose.HAND_L + 1] > 1.28 else 7.0
	goal[BodyPose.HIPS] += sin(clock * 0.8) * 0.006
	goal[BodyPose.TRUNK + 1] += sin(clock * 1.6) * 0.010
	if speaks:
		goal[BodyPose.HEAD + 1] += sin(clock * 5.1) * 0.03
		goal[BodyPose.HEAD] += sin(clock * 2.3) * 0.05
	BodyPose.mix(_now, goal, 1.0 if step <= 0.0 else 1.0 - exp(-quick * step))
	BodyPose.mix(mover.pose, _now, 1.0)
	mover.looks_at = sees
	mover.look = move_toward(mover.look, 0.0 if does == "read" else 0.85, maxf(step, 0.0) * 3.0)
	mover.advance(step)
	# He lifts the card between both hands.
	var left := _hand("L")
	var right := _hand("R")
	_card.visible = does == "read" and left.distance_to(right) < 0.34 and _now[BodyPose.HAND_L + 1] > 1.19
	if _card.visible:
		_card.position = (left + right) / 2.0 + Vector3(0, 0.045, 0.02)
		_card.rotation = Vector3(-0.75, 0, 0)
	var open := 0
	if speaks:
		open = [0, 1, 2, 1, 3, 1, 2, 0, 1, 3][int(clock * 9.0) % 10]
	if open != _mouth:
		_mouth = open
		var worn := {}
		for i in looks.head.mesh.get_surface_count():
			worn[looks.head.mesh.surface_get_material(i).resource_name] = looks.head.get_surface_override_material(i)
		_paint.merge(worn, true)
		looks.head.mesh = _mouths[open]
		# An open mouth shows teeth, which moves every other part of the head up by one.
		for i in looks.head.mesh.get_surface_count():
			var part := looks.head.mesh.surface_get_material(i).resource_name
			looks.head.set_surface_override_material(i, _paint.get(part, looks._teeth() if part == "teeth" else null))


## The middle of a hand, in his own frame.
func _hand(side: String) -> Vector3:
	return global_transform.affine_inverse() * (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("middle_1_" + side)).origin)
