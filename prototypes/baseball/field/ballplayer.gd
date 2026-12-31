class_name Ballplayer
extends PlayerFigure
## A player of the shared engine in a baseball uniform, with a cap or helmet, a glove, a bat or a catcher's gear.

var stance: BaseballStance
var _role := ""


func dress(who: Player, club: Team, which: String, role: String) -> void:
	_role = role
	stance = BaseballStance.new()
	stance.role = role
	skeleton.add_child(stance)
	wear(who, club, which)
	ball.visible = false
	_grip.picture = null
	var kit := Uniforms.kit(club, which)
	var cloth: Color = kit["base"]
	var pants: Color = kit["shorts"]
	for part: ShaderMaterial in [_jersey, _shorts]:
		part.set_shader_parameter("baseball", true)
		part.set_shader_parameter("lines", 0)
	_shorts.set_shader_parameter("design", 0)
	_show("shorts_short", true)
	_show("shorts_medium", false)
	_show("shorts_long", false)
	# Sleeves to over the elbow, trousers to the ankle.
	_skin_material.set_shader_parameter("shirt", 0.43)
	_skin_material.set_shader_parameter("shirt_color", cloth)
	_skin_material.set_shader_parameter("loose_arm", 0.013)
	_skin_material.set_shader_parameter("loose_leg", 0.024)
	_skin_material.set_shader_parameter("left_leg", Vector2(0.0, 0.88))
	_skin_material.set_shader_parameter("right_leg", Vector2(0.0, 0.88))
	_skin_material.set_shader_parameter("leg_color", pants)
	_skin_material.set_shader_parameter("sock", 0.80)
	_skin_material.set_shader_parameter("sock_color", club.primary)
	for name: String in _parts:
		if name.get_slice("_", 0) in ["arm", "leg", "elbow", "knee", "ankle"] or name.begins_with("wristband"):
			_show(name, false)
	_worn["shoe"].set_shader_parameter("color", BLACK)
	_worn["shoe"].set_shader_parameter("accent", club.primary)
	_worn["sock"].set_shader_parameter("color", club.primary)
	for name: String in looks._headgear:
		(looks._headgear[name] as MeshInstance3D).visible = false
	_hat(club, role)
	_hands(role)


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
	var color := Color("17181b") if umpire else club.primary
	var helmet := role in ["batter", "deck", "catcher"]
	var middle := Vector3(0, HAT.y, HAT.z)
	var shape := Vector3(0.0880 * size.x, 0.110, 0.1110 * size.z) + (Vector3.ONE * 0.012 if helmet else Vector3.ZERO)
	Build.mesh(head, shell(shape, -0.16 if not helmet else -0.45), middle, cloth(color, 0.22 if helmet else 0.85))
	if role != "catcher":
		Build.mesh(head, peak(shape.x * 0.90, 0.070), middle + Vector3(0, 0.002, shape.z - 0.098), cloth(color if umpire else club.secondary, 0.3 if helmet else 0.85))
	if not helmet:
		var button := SphereMesh.new()
		button.radius = 0.007
		button.height = 0.010
		Build.mesh(head, button, middle + Vector3(0, shape.y, 0), cloth(club.secondary))
	if not umpire and role != "catcher":
		Build.words(head, club.school.left(1), 0.055, middle + Vector3(0, 0.046, shape.z * 0.915 + 0.004), club.secondary if club.secondary.get_luminance() > 0.4 else Color.WHITE).rotation.x = -0.42
	if helmet and role != "catcher":
		# The flap over the ear that faces the pitcher.
		var flap := Build.mesh(head, shell(Vector3(0.020, 0.062, 0.050), -PI / 2.0), middle + Vector3(shape.x - 0.006, -0.060, 0.012), cloth(color, 0.22))
		flap.name = "Flap"
	if role in ["catcher", "umpire"]:
		var steel := Build.paint(Color("22252a"), 0.4, 0.6)
		var pad := cloth(club.primary if not umpire else Color("17181b"), 0.6)
		for k in 5:
			var high := 0.020 - k * 0.043
			for i in 8:
				var a := lerpf(-1.05, 1.05, i / 8.0)
				var b := lerpf(-1.05, 1.05, (i + 1) / 8.0)
				Build.bar(head, middle + Vector3(sin(a) * 0.098, high - 0.02, cos(a) * 0.150), middle + Vector3(sin(b) * 0.098, high - 0.02, cos(b) * 0.150), 0.0035, steel)
		for x: float in [-0.085, -0.032, 0.032, 0.085]:
			var z := sqrt(1.0 - pow(x / 0.098, 2.0)) * 0.150
			Build.bar(head, middle + Vector3(x, 0.005, z), middle + Vector3(x, -0.180, z), 0.0035, steel)
		for side: float in [-1.0, 1.0]:
			Build.bar(head, middle + Vector3(side * 0.092, 0.000, 0.075), middle + Vector3(side * 0.082, -0.165, 0.085), 0.014, pad)
		Build.bar(head, middle + Vector3(-0.070, 0.012, 0.118), middle + Vector3(0.070, 0.012, 0.118), 0.015, pad)
		Build.bar(head, middle + Vector3(-0.050, -0.195, 0.118), middle + Vector3(0.050, -0.195, 0.118), 0.014, pad)


## Where the middle of a hat is, seen from the head bone.
const HAT := Vector3(0, 0.132, 0.004)


func _hands(role: String) -> void:
	if role in ["batter", "deck"]:
		var held := Node3D.new()
		held.name = "Bat"
		skeleton.add_child(held)
		var wood := Build.paint(Color(0.36, 0.20, 0.09) if role == "batter" else Color(0.07, 0.06, 0.06), 0.32)
		held.add_child(_bat(wood))
		stance.bat = held
		return
	if role == "umpire" or role == "coach":
		return
	var side := "R" if player.hand == "L" else "L"
	stance.glove_side = side
	var glove := Node3D.new()
	glove.name = "Glove"
	skeleton.add_child(glove)
	stance.glove = glove
	_glove(glove, role == "catcher", side)
	if role == "catcher":
		_armor()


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


## A leather glove. It points along +y with the open palm towards +z; the thumb is at +x on a left hand.
func _glove(on: Node3D, mitt: bool, side: String) -> void:
	var way := 1.0 if side == "L" else -1.0
	var leather := cloth(Color(0.33, 0.15, 0.06) if player.id % 3 else Color(0.09, 0.055, 0.04), 0.55)
	var inner := cloth(Color(0.40, 0.20, 0.09) if player.id % 3 else Color(0.13, 0.08, 0.055), 0.6)
	var lace := cloth(Color(0.62, 0.42, 0.22), 0.7)
	var finger := func(from: Vector3, to: Vector3, thick: float) -> void:
		var shape := CapsuleMesh.new()
		shape.radius = thick
		shape.height = from.distance_to(to) + thick * 2.0
		shape.radial_segments = 14
		shape.rings = 4
		Build.mesh(on, shape, (from + to) / 2.0, leather).basis = Build.along(to - from) * Basis.from_scale(Vector3(1.0, 1.0, 0.8))
	# The palm is a dish: thick round the edge, thin in the pocket.
	var palm := Build.mesh(on, shell(Vector3(0.088, 0.034, 0.100), -PI / 2.0), Vector3(0, 0.085, -0.004), leather)
	palm.rotation.x = PI / 2.0
	var pocket := Build.mesh(on, shell(Vector3(0.066, 0.016, 0.078), -PI / 2.0), Vector3(way * 0.008, 0.100, 0.022), inner)
	pocket.rotation.x = PI / 2.0
	if mitt:
		for i in 13:
			var a := lerpf(-0.5, PI + 0.5, i / 13.0)
			var b := lerpf(-0.5, PI + 0.5, (i + 1) / 13.0)
			finger.call(Vector3(cos(a) * 0.098, 0.105 + sin(a) * 0.105, 0.024), Vector3(cos(b) * 0.098, 0.105 + sin(b) * 0.105, 0.024), 0.027)
		return
	for i in 4:
		var x := way * (0.026 - i * 0.031)
		var tall: float = [0.262, 0.270, 0.258, 0.232][i]
		finger.call(Vector3(x * 0.95, 0.115, 0.006), Vector3(x * 1.32, tall - 0.045, 0.014), 0.0185)
		finger.call(Vector3(x * 1.32, tall - 0.045, 0.014), Vector3(x * 1.38, tall, 0.036), 0.0175)
	finger.call(Vector3(way * 0.058, 0.055, 0.010), Vector3(way * 0.108, 0.135, 0.032), 0.022)
	finger.call(Vector3(way * 0.108, 0.135, 0.032), Vector3(way * 0.112, 0.180, 0.050), 0.019)
	# The web between thumb and finger.
	for k in 5:
		var high := 0.135 + k * 0.022
		Build.bar(on, Vector3(way * 0.034, high + 0.018, 0.018), Vector3(way * 0.110, high - 0.004, 0.036), 0.0055, inner)
	for k in 3:
		var share := 0.25 + k * 0.25
		Build.bar(on, Vector3(way * lerpf(0.034, 0.110, share), 0.128, 0.026), Vector3(way * lerpf(0.034, 0.110, share), 0.236, 0.030), 0.005, inner)
	Build.bar(on, Vector3(way * -0.098, 0.215, 0.030), Vector3(way * 0.036, 0.228, 0.030), 0.004, lace)
	var cuff := TorusMesh.new()
	cuff.inner_radius = 0.034
	cuff.outer_radius = 0.052
	Build.mesh(on, cuff, Vector3(0, 0.004, -0.004), leather).scale = Vector3(1.15, 1.3, 0.8)


## Chest protector and leg guards of the catcher.
func _armor() -> void:
	var color := cloth(team.primary, 0.6)
	var edge := cloth(team.secondary, 0.6)
	var chest := _on("chest")
	for k in 5:
		var high := 0.165 - k * 0.075
		var wide := [0.115, 0.150, 0.158, 0.150, 0.130][k] as float
		var shape := CapsuleMesh.new()
		shape.radius = 0.042
		shape.height = wide * 2.0
		Build.mesh(chest, shape, Vector3(0, high, 0.122 + [-0.012, 0.012, 0.018, 0.014, 0.006][k]), color if k % 4 else edge).basis = Basis(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 0.62))
	for side: String in ["_L", "_R"]:
		var shin := _on("shin" + side)
		var rest := skeleton.get_bone_global_rest(skeleton.find_bone("shin" + side)).basis.orthonormalized().inverse()
		var ahead := rest * Vector3(0, 0, 1)
		for k in 4:
			var guard := SphereMesh.new()
			guard.radius = 0.066 - k * 0.004
			guard.height = guard.radius * 2.0
			Build.mesh(shin, guard, Vector3(0, 0.005 + k * 0.098, 0) + ahead * (0.034 - k * 0.003), color if k else edge).basis = Basis.from_scale(Vector3(0.95, 1.05, 0.80))
