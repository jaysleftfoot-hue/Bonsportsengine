class_name Footballer
extends PlayerFigure
## A player of the shared engine in football gear: helmet with a face mask, shoulder pads and tight trousers. Officials too.

## Where the middle of a helmet is, seen from the head bone.
const HAT := Vector3(0, 0.108, 0.004)

var stance: FootballStance
## Lays him over a body of the physics, when he plays instead of standing.
var wearer: BseWearer
var _plays := false


func dress(who: Player, club: Team, which: String, role: String) -> void:
	if role != "play":
		stance = FootballStance.new()
		stance.role = role
		skeleton.add_child(stance)
	else:
		animations.active = false
		_grip.active = false
	_plays = role == "play"
	wear(who, club, which)
	if _plays:
		_model.position = Vector3.ZERO
		wearer = BseWearer.new(skeleton, _model.scale.y)
	ball.visible = false
	_grip.picture = null
	var judge := club.id == "OFF"
	var kit := Uniforms.kit(club, which)
	var pants: Color = kit["shorts"]
	for part: ShaderMaterial in [_jersey, _shorts]:
		part.set_shader_parameter("baseball", true)
		part.set_shader_parameter("football", true)
		part.set_shader_parameter("striped", judge)
		part.set_shader_parameter("lines", 0)
	_shorts.set_shader_parameter("design", 0)
	_show("shorts_short", true)
	_show("shorts_medium", false)
	_show("shorts_long", false)
	var legs := Vector2(0.0, 0.88 if judge else 0.585)
	for part: Array in [["shirt", 0.40 if judge else 0.33], ["shirt_color", kit["base"]], ["loose_arm", 0.014 if judge else 0.022], ["loose_leg", 0.022 if judge else 0.013], ["left_leg", legs], ["right_leg", legs], ["leg_color", pants], ["sock", 0.80 if judge else 0.565], ["sock_color", Color("141518") if judge else club.primary], ["rings", judge]]:
		_skin_material.set_shader_parameter(part[0], part[1])
	if not judge:
		var side: Color = kit["trim"]
		_skin_material.set_shader_parameter("stripe", Color(side, 1.0))
	for name: String in _parts:
		if name.get_slice("_", 0) in ["arm", "leg", "elbow", "knee", "ankle"] or name.begins_with("wristband"):
			_show(name, false)
	_worn["shoe"].set_shader_parameter("color", BLACK if judge else Color("e9e9e6"))
	_worn["shoe"].set_shader_parameter("accent", club.primary)
	_worn["sock"].set_shader_parameter("color", Color("141518") if judge else club.primary)
	for name: String in looks._headgear:
		(looks._headgear[name] as MeshInstance3D).visible = false
	if judge:
		_cap(who.number == 1)
	else:
		# Some wear a sleeve on their arms, most wear gloves.
		var sleeve := Vector2(0.30, 0.90)
		if who.id % 4 == 1:
			_skin_material.set_shader_parameter("left_arm", sleeve)
		if who.id % 4 in [1, 2]:
			_skin_material.set_shader_parameter("right_arm", sleeve)
		_skin_material.set_shader_parameter("arm_color", club.primary if who.id % 2 else Color("15171b"))
		_helmet(club)
		_pads(kit["base"], kit["trim"])


func _shape() -> BodyShape:
	return GridironShape.new(player) if _plays else super()


func _on(bone: String) -> BoneAttachment3D:
	var held := BoneAttachment3D.new()
	held.bone_name = bone
	skeleton.add_child(held)
	return held


## A round shell, cut off below. size is half of it in every direction.
static func shell(size: Vector3, low: float, sides := 36, rings := 20) -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in rings:
		for side in sides:
			for k: Vector2i in [Vector2i(ring, side), Vector2i(ring + 1, side + 1), Vector2i(ring + 1, side), Vector2i(ring, side), Vector2i(ring, side + 1), Vector2i(ring + 1, side + 1)]:
				var up := lerpf(low, PI / 2.0, float(k.x) / rings)
				var turn := float(k.y) / sides * TAU
				var n := Vector3(cos(up) * cos(turn), sin(up), cos(up) * sin(turn))
				made.set_normal((n / size).normalized())
				made.add_vertex(n * size)
	return made.commit()


static func cloth(color: Color, rough := 0.85) -> StandardMaterial3D:
	var made := Build.paint(color, rough)
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	return made


func _helmet(club: Team) -> void:
	var head := _on("head")
	var own := PlayerLooks.size_of(player)
	var size := Vector3(0.121 * own.x, 0.138, 0.146 * own.z)
	var middle := HAT
	var look := ShaderMaterial.new()
	look.shader = preload("res://field/helmet.gdshader")
	var gold := club.id == "MAD"
	look.set_shader_parameter("color", club.secondary if gold else club.primary)
	look.set_shader_parameter("stripe", club.primary if gold else club.secondary)
	look.set_shader_parameter("ink", club.primary if gold else club.secondary)
	look.set_shader_parameter("mark", 1 if gold else 2)
	look.set_shader_parameter("size", size)
	Build.mesh(head, shell(size, -1.15), middle, look)
	# The cage: bars round the face, held by two uprights.
	var steel := Build.paint(club.primary if gold else Color("e8e6df"), 0.35, 0.1)
	var ring := func(high: float, wide: float, deep: float, far: float) -> void:
		var last := Vector3.ZERO
		for i in 11:
			var turn := lerpf(-far, far, i / 10.0)
			var next := middle + Vector3(sin(turn) * wide, high - 0.012 * cos(turn), cos(turn) * deep)
			if i > 0:
				Build.bar(head, last, next, 0.0042, steel)
			last = next
	ring.call(-0.030, 0.112, 0.178, 1.25)
	ring.call(-0.068, 0.108, 0.182, 1.22)
	ring.call(-0.104, 0.098, 0.172, 1.15)
	for x: float in [-0.030, 0.030] if player.weight > 260 else [0.0]:
		Build.bar(head, middle + Vector3(x, 0.040, 0.140), middle + Vector3(x, -0.042, 0.175), 0.0042, steel)
	for x: float in [-0.036, 0.036]:
		Build.bar(head, middle + Vector3(x, -0.040, 0.172), middle + Vector3(x, -0.115, 0.163), 0.0042, steel)
	for side: float in [-1.0, 1.0]:
		Build.bar(head, middle + Vector3(side * 0.106, -0.034, 0.056), middle + Vector3(side * 0.089, -0.110, 0.072), 0.0042, steel)
	# The strap under the chin.
	var strap := cloth(Color("ececea"), 0.6)
	for side: float in [-1.0, 1.0]:
		Build.bar(head, middle + Vector3(side * 0.106, -0.070, 0.050), middle + Vector3(side * 0.028, -0.128, 0.104), 0.006, strap)
	Build.mesh(head, shell(Vector3(0.034, 0.018, 0.020), -PI / 2.0, 14, 8), middle + Vector3(0, -0.128, 0.104), strap)


## The caps of the shoulder pads under the shirt.
func _pads(color: Color, trim: Color) -> void:
	var chest := _on("chest")
	var from := skeleton.get_bone_global_rest(skeleton.find_bone("chest"))
	for side: String in ["_L", "_R"]:
		var way := 1.0 if side == "_L" else -1.0
		var joint := from.affine_inverse() * skeleton.get_bone_global_rest(skeleton.find_bone("upper_arm" + side)).origin
		var cap := Build.mesh(chest, shell(Vector3(0.108, 0.068, 0.118), -0.55, 24, 10), joint + Vector3(-way * 0.006, 0.020, 0.0), cloth(color))
		cap.rotation.z = -way * 0.42
		var band := Build.mesh(chest, shell(Vector3(0.1095, 0.0695, 0.022), -0.55, 24, 10), joint + Vector3(-way * 0.006, 0.0205, 0.0), cloth(trim))
		band.rotation.z = -way * 0.42


## A black cap for an official; the referee's is white.
func _cap(white: bool) -> void:
	var head := _on("head")
	var own := PlayerLooks.size_of(player)
	var color := cloth(Color("e9e8e4") if white else Color("15161a"))
	var shape := Vector3(0.0880 * own.x, 0.110, 0.1110 * own.z)
	var middle := Vector3(0, 0.132, 0.004)
	Build.mesh(head, shell(shape, -0.16, 28, 10), middle, color)
	var visor := SurfaceTool.new()
	visor.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		for k: Vector2i in [Vector2i(i, 0), Vector2i(i + 1, 0), Vector2i(i + 1, 1), Vector2i(i, 0), Vector2i(i + 1, 1), Vector2i(i, 1)]:
			var x := (k.x / 16.0 - 0.5) * 2.0
			var back := sqrt(maxf(1.0 - x * x * 0.96, 0.0))
			visor.add_vertex(Vector3(x * shape.x * 0.9, -0.030 * x * x - 0.016 * k.y, back * (0.082 + 0.070 * k.y * pow(back, 0.25))))
	visor.index()
	visor.generate_normals()
	Build.mesh(head, visor.commit(), middle + Vector3(0, 0.002, shape.z - 0.098), color)


## A football lying along +x, 11 inches long, with laces on top.
static func football() -> Node3D:
	var made := Node3D.new()
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		for side in 24:
			for k: Vector2i in [Vector2i(i, side), Vector2i(i + 1, side), Vector2i(i + 1, side + 1), Vector2i(i, side), Vector2i(i + 1, side + 1), Vector2i(i, side + 1)]:
				var x := k.x / 10.0 - 1.0
				var wide := 0.085 * pow(maxf(1.0 - x * x, 0.0), 0.72)
				var turn := k.y * TAU / 24.0
				body.add_vertex(Vector3(x * 0.140, cos(turn) * wide, sin(turn) * wide))
	body.index()
	body.generate_normals()
	Build.mesh(made, body.commit(), Vector3.ZERO, cloth(Color(0.23, 0.085, 0.035), 0.55))
	var white := cloth(Color("eeeeea"), 0.7)
	Build.bar(made, Vector3(-0.052, 0.085, 0), Vector3(0.052, 0.085, 0), 0.0028, white)
	for k in 8:
		Build.bar(made, Vector3(-0.046 + k * 0.0131, 0.083, -0.013), Vector3(-0.046 + k * 0.0131, 0.083, 0.013), 0.0026, white)
	return made
