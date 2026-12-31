class_name BallFigure
extends PlayerFigure
## A player of the shared engine in a baseball uniform, with a cap or helmet, a glove, a bat or a catcher's gear.

## What moves him.
var mover := BodyMover.new()
var bat: Node3D
var glove: Node3D
const FLAT_HAIR: Array[String] = ["bald", "buzz cut", "crew cut", "caesar", "waves", "fade", "short"]
var _role := ""
var _batting_gloves := true
var _helmet: MeshInstance3D
var _helmet_right: Mesh
## The uniform of the shared body, by the name a part has there and the one it gets here.
const CLOTHES := {"shirt": "shirt", "pants_long": "trousers_long", "pants_short": "trousers_short", "belt": "belt", "stirrup_L": "stirrup_L", "stirrup_R": "stirrup_R", "skin": "arms", "crew": "crew"}
var _under := _plain("nylon", 0.09)
var _socks := _plain("nylon", 0.12)
var _belt_leather := _plain("leather", 0.12)
## What he wears in the field and at the plate: hat, helmet, armor.
var _worn_as := {}


func _init() -> void:
	super()
	var made: Node3D = load("res://bse/body/clothes/ball.glb").instantiate()
	for part: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
		var name: String = CLOTHES.get(str(part.name), "")
		if name == "":
			continue
		JointSkin.fix(part)
		part.get_parent().remove_child(part)
		part.owner = null
		part.name = name
		skeleton.add_child(part)
		part.skeleton = NodePath("..")
		_parts[name] = part
		_skins[name] = part.skin
		part.material_override = {"shirt": _jersey, "trousers_long": _shorts, "trousers_short": _shorts, "belt": _belt_leather, "arms": _skin_material, "crew": _under}.get(name, _socks)
	made.free()


## Cloth or leather of one color.
static func _plain(picture: String, size: float) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = BLACK
	made.roughness = 0.5 if picture == "leather" else 0.8
	made.normal_enabled = true
	made.normal_texture = load(MATERIALS + picture + ".png")
	made.normal_scale = 0.5
	made.uv1_scale = Vector3.ONE / size
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	return made


func dress(who: Player, club: Team, which: String, role: String) -> void:
	_role = role
	animations.active = false
	skeleton.add_child(mover)
	# Only hair that fits under a cap.
	PlayerRandomizer.fill(who, "%d/%s" % [who.id, who.full_name()])
	if not String(who.looks["hair_style"]) in FLAT_HAIR:
		who.looks["hair_style"] = FLAT_HAIR[1 + who.id % (FLAT_HAIR.size() - 1)]
	# What only basketball players put on.
	for name: String in ["shooting_sleeve", "leg_sleeve", "elbow_pad", "knee_pad", "ankle_brace", "headband", "finger_tape"]:
		who.gear[name] = "none"
	wear(who, club, which)
	ball.visible = false
	_grip.active = false
	var kit := Uniforms.kit(club, which)
	var cloth: Color = kit["base"]
	var pants: Color = kit["shorts"]
	for part: ShaderMaterial in [_jersey, _shorts]:
		part.set_shader_parameter("baseball", true)
		part.set_shader_parameter("lines", 0)
		part.set_shader_parameter("tailored", true)
		_covered(part, "nylon", 0.09, 1.0)
	_shorts.set_shader_parameter("design", 0)
	var piped := hash(club.id) % 5 < 3
	_jersey.set_shader_parameter("piped", piped)
	_shorts.set_shader_parameter("piped", piped)
	_under.albedo_color = (club.primary if cloth.get_luminance() > 0.3 and role != "umpire" else BLACK)
	_show("skin", false)
	# Some wear long sleeves under it, in the color of the undershirt.
	_skin_material.set_shader_parameter("shirt", 0.955 if player.id % 7 == 2 and role != "umpire" else -1.0)
	_skin_material.set_shader_parameter("shirt_color", club.primary)
	_skin_material.set_shader_parameter("sock", 2.0)
	# Two in ten pull their trousers up to show the socks.
	var high := player.id % 10 in [3, 7] and not role in ["umpire", "coach", "catcher"]
	_show("trousers_long", not high)
	_show("trousers_short", high)
	for side: String in ["_L", "_R"]:
		_show("stirrup" + side, high)
	_socks.albedo_color = club.primary
	for name: String in _parts:
		if name.get_slice("_", 0) in ["arm", "shorts", "jersey", "leg", "elbow", "knee", "ankle"] or name.begins_with("wristband"):
			_show(name, false)
	_worn["shoe"].set_shader_parameter("color", BLACK)
	_worn["shoe"].set_shader_parameter("accent", club.primary)
	for name: String in ["shoe", "sock"]:
		_worn[name].set_shader_parameter("mark", null)
	_worn["shoe"].set_shader_parameter("design", 1)
	_worn["sock"].set_shader_parameter("color", club.primary)
	for name: String in looks._headgear:
		(looks._headgear[name] as MeshInstance3D).visible = false
	mover.measure()
	mover.girth = clampf(1.0 + _grip.shape.heavy * 0.085, 0.85, 1.4)
	mover.glove_side = "R" if player.hand == "L" else "L"
	if role in ["umpire", "coach"]:
		for print: String in ["word", "number", "last_name"]:
			_jersey.set_shader_parameter(print, null)
		_hat(club, role)
		return
	# In the field.
	_worn_as["field"] = _together(func() -> void: _hat(club, role); if role == "catcher": _armor())
	_worn_as["bat"] = _together(func() -> void: _hat(club, "batter"))
	glove = Leather.make({"catcher": "mitt", "first": "first", "field": "glove"}.get(role, "webbed"), mover.glove_side, player.id)
	skeleton.add_child(glove)
	bat = Node3D.new()
	bat.name = "Bat"
	skeleton.add_child(bat)
	bat.add_child(_bat(Build.paint(Color(0.36, 0.20, 0.09).lerp(Color(0.55, 0.36, 0.18), fmod(player.id * 0.37, 1.0)) if player.id % 4 else Color(0.05, 0.045, 0.045), 0.32)))
	# Few hit with bare hands. The others wear white, black or the team's colors.
	_batting_gloves = player.id % 17 != 3
	var light := club.primary.lerp(club.secondary, 1.0 if club.secondary.get_luminance() > club.primary.get_luminance() else 0.0)
	var ways: Array = [[Color(0.93, 0.93, 0.92), club.primary], [Color(0.93, 0.93, 0.92), Color(0.05, 0.05, 0.055)], [Color(0.05, 0.05, 0.055), club.primary], [club.primary, Color(0.93, 0.93, 0.92)], [Color(0.60, 0.61, 0.63), Color(0.05, 0.05, 0.055)], [club.primary, light]]
	var worn: Array = ways[(player.id * 7 + player.number) % ways.size()]
	_skin_material.set_shader_parameter("glove_color", worn[0])
	_skin_material.set_shader_parameter("glove_trim", worn[1])
	_skin_material.set_shader_parameter("glove_palm", Color(0.88, 0.86, 0.82) if player.id % 3 else Color(0.09, 0.09, 0.095))
	mover.glove_piece = glove
	mover.bat_piece = bat
	job("field")


## The flap of his helmet covers the ear on the side of the pitcher.
func bats(left: bool) -> void:
	if _helmet:
		_helmet.mesh = Gear.other_side(_helmet_right) if left else _helmet_right


## Dresses him for the field, for the plate ("bat") or for the bases ("run").
func job(which: String) -> void:
	for name: String in _worn_as:
		for piece: Node3D in _worn_as[name]:
			piece.visible = name == ("bat" if which == "run" else which)
	_skin_material.set_shader_parameter("gloved", 1.0 if which != "field" and _batting_gloves else 0.0)
	if glove:
		glove.visible = which == "field"
		bat.visible = which == "bat"


## The new pieces something puts on the bones, each bone's as few as can be, so that a mask isn't sixty things to draw.
func _together(puts_on: Callable) -> Array:
	var before := skeleton.get_children()
	puts_on.call()
	var made: Array = []
	for held in skeleton.get_children():
		if held in before or not held is BoneAttachment3D:
			continue
		var by_look := {}
		for piece in held.get_children():
			if piece is MeshInstance3D and piece.material_override is StandardMaterial3D:
				var key: StandardMaterial3D = piece.material_override
				by_look.get_or_add("%s %s %s" % [key.albedo_color, key.roughness, key.metallic], []).append(piece)
		for key: String in by_look:
			if by_look[key].size() < 2:
				continue
			var tool := SurfaceTool.new()
			for piece: MeshInstance3D in by_look[key]:
				for k in piece.mesh.get_surface_count():
					tool.append_from(piece.mesh, k, piece.transform)
			var whole := MeshInstance3D.new()
			whole.mesh = tool.commit()
			whole.material_override = by_look[key][0].material_override
			held.add_child(whole)
			for piece: MeshInstance3D in by_look[key]:
				piece.free()
		made.append(held)
	return made


func _on(bone: String) -> BoneAttachment3D:
	var held := BoneAttachment3D.new()
	held.bone_name = bone
	skeleton.add_child(held)
	return held


## A round shell from half balls, cut off below. size is half of it in every direction.
static func shell(size: Vector3, low: float, sides := 28, rings := 10) -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in rings:
		for side in sides:
			for k: Vector2i in [Vector2i(ring, side), Vector2i(ring + 1, side + 1), Vector2i(ring + 1, side), Vector2i(ring, side), Vector2i(ring, side + 1), Vector2i(ring + 1, side + 1)]:
				var up := lerpf(low, PI / 2.0, float(k.x) / rings)
				var turn := float(k.y) / sides * TAU
				var n := Vector3(cos(up) * cos(turn), sin(up), cos(up) * sin(turn))
				made.set_normal((n / size).normalized())
				made.set_uv(Vector2(float(k.y) / sides, float(k.x) / rings))
				made.add_vertex(n * size)
	return made.commit()


## The peak of a cap: a curved plate that bends down at the sides.
static func peak(wide: float, long: float) -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var point := func(u: float, v: float, thick: float) -> Vector3:
		var x := (u - 0.5) * 2.0
		var back := sqrt(maxf(1.0 - x * x * 0.96, 0.0))
		return Vector3(x * wide, -0.030 * x * x - 0.016 * v + thick, back * (0.082 + long * v * pow(back, 0.25)))
	for thick: float in [0.0, -0.004]:
		for i in 16:
			for j in 5:
				var c: Array[Vector3] = []
				for k: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
					c.append(point.call(k.x / 16.0, k.y / 5.0, thick))
				for p in c:
					made.add_vertex(p)
	made.index()
	made.generate_normals()
	return made.commit()


static func cloth(color: Color, rough := 0.85) -> StandardMaterial3D:
	var made := Build.paint(color, rough)
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	return made


func _hat(club: Team, role: String) -> void:
	var head := _on("head")
	var size := PlayerLooks.size_of(player)
	var umpire := role == "umpire"
	var kind: String = {"batter": "batting_helmet", "deck": "batting_helmet", "catcher": "catcher_helmet"}.get(role, "cap")
	var main := Color("17181b") if umpire else club.primary
	var hat := Gear.make(kind, main, main if umpire else club.secondary)
	hat.position = HAT
	hat.scale = Vector3(size.x, 1.0, size.z)
	head.add_child(hat)
	if kind == "batting_helmet":
		_helmet = hat
		_helmet_right = hat.mesh
	if umpire:
		var mask := Gear.make("umpire_mask", BLACK, BLACK, Color("a9763c") if player.id % 2 else Color("1d1e21"))
		mask.position = HAT
		mask.scale = hat.scale
		head.add_child(mask)
	elif role != "catcher":
		Build.words(head, club.school.left(1), 0.050, HAT + Vector3(0, 0.052, 0.1165 * size.z + (0.008 if kind == "cap" else 0.014)), club.secondary if club.secondary.get_luminance() > 0.4 else Color.WHITE).rotation.x = -0.36


## Where the middle of a hat is, seen from the head bone.
const HAT := Vector3(0, 0.132, 0.004)


## A bat of 34 inches along +y from its knob, turned like a real one.
static func _bat(wood: Material) -> MeshInstance3D:
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(0.021, 0.002), Vector2(0.025, 0.010), Vector2(0.021, 0.019), Vector2(0.0135, 0.030), Vector2(0.0122, 0.10), Vector2(0.0125, 0.25), Vector2(0.016, 0.38), Vector2(0.023, 0.50), Vector2(0.030, 0.60), Vector2(0.033, 0.70), Vector2(0.033, 0.83), Vector2(0.027, 0.858), Vector2(0.012, 0.862), Vector2(0, 0.855)]
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size() - 1:
		for side in 18:
			for k: Vector2i in [Vector2i(i, side), Vector2i(i + 1, side + 1), Vector2i(i + 1, side), Vector2i(i, side), Vector2i(i, side + 1), Vector2i(i + 1, side + 1)]:
				var turn := k.y * TAU / 18.0
				made.add_vertex(Vector3(cos(turn) * outline[k.x].x, outline[k.x].y, sin(turn) * outline[k.x].x))
	made.index()
	made.generate_normals()
	var piece := MeshInstance3D.new()
	piece.mesh = made.commit()
	piece.material_override = wood
	return piece


## Chest protector and leg guards of the catcher.
func _armor() -> void:
	var chest := _on("chest")
	# White pads can't be told from a white shirt.
	var second := team.secondary if team.secondary.get_luminance() < 0.75 else Color("7d838c")
	var front := Gear.make("chest_protector", team.primary, second)
	front.position += skeleton.get_bone_global_rest(skeleton.find_bone("chest")).basis.orthonormalized().inverse() * Vector3(0, 0.002, 0.004)
	front.scale *= Vector3(1.05, 1.03, 1.07)
	chest.add_child(front)
	for side: String in ["_L", "_R"]:
		var shin := _on("shin" + side)
		# The bone goes down along +y; ahead of it is what was ahead when he stood.
		var rest := skeleton.get_bone_global_rest(skeleton.find_bone("shin" + side)).basis.orthonormalized().inverse()
		var y := Vector3.UP
		var z := (rest * Vector3.BACK).normalized()
		z = (z - y * z.dot(y)).normalized()
		var guard := Gear.make("leg_guard", team.primary, second)
		guard.basis = Basis(y.cross(z), y, z).scaled_local(Vector3(1.0, float(mover._sizes["shin" + side]) / 0.425, 1.0))
		shin.add_child(guard)
