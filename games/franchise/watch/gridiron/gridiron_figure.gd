class_name GridironFigure
extends BallFigure
## A player of the shared engine in football gear: a shirt cut over shoulder pads, padded trousers, a helmet with its cage, cleats and
## gloves. The bodies of the physics move him, so he has no moves of his own.

const HELMET := Vector3(0, 0.108, 0.004)

## Lays him over his body in the physics.
var wearer: BseWearer


func _init() -> void:
	super()
	mover.free()
	animations.active = false


func _outfit() -> String:
	return "res://bse/body/clothes/pads.glb"


func _shape() -> BodyShape:
	return GridironShape.new(player)


## job is his place on the team: line, end, back, wide, passer, backer or cover.
func dress(who: Player, club: Team, which: String, job_: String) -> void:
	_role = job_
	wear(who, club, which)
	ball.visible = false
	_grip.active = false
	var kit := Uniforms.kit(club, which)
	for part: ShaderMaterial in [_jersey, _shorts]:
		for flag: String in ["baseball", "tailored", "football"]:
			part.set_shader_parameter(flag, true)
		part.set_shader_parameter("lines", 0)
		part.set_shader_parameter("design", 0)
		_covered(part, "nylon", 0.09, 1.0)
	_jersey.set_shader_parameter("piped", false)
	_shorts.set_shader_parameter("piped", true)
	for name: String in _parts:
		if name.get_slice("_", 0) in ["skin", "arm", "shorts", "jersey", "leg", "elbow", "knee", "ankle"] or name.begins_with("wristband"):
			_show(name, false)
	_show("trousers_short", true)
	_under.albedo_color = BLACK if who.id % 3 else club.primary
	# Never the color of the shirt: a belt that goes into the fold of the hip would look like a shirt that hangs out.
	_belt_leather.albedo_color = WHITE if (kit["shorts"] as Color).get_luminance() < 0.04 else BLACK
	_socks.albedo_color = club.primary
	# The long sock goes into the short white one, not half through it.
	_socks.grow = true
	_socks.grow_amount = -0.005
	_skin_material.set_shader_parameter("shirt", -1.0)
	_skin_material.set_shader_parameter("sock", 2.0)
	_worn["shoe"].set_shader_parameter("color", WHITE if who.id % 3 else BLACK)
	_worn["shoe"].set_shader_parameter("accent", club.primary)
	_worn["shoe"].set_shader_parameter("design", 1)
	_worn["sock"].set_shader_parameter("color", WHITE)
	for name: String in ["shoe", "sock"]:
		_worn[name].set_shader_parameter("mark", null)
	for name: String in looks._headgear:
		(looks._headgear[name] as MeshInstance3D).visible = false
	# Some wear a sleeve on one arm or both. Everyone but the passer has gloves; linemen's are thick, a receiver's sticky.
	var sleeved := who.id % 5
	for i in 2:
		if sleeved == i or sleeved == 2:
			_skin_material.set_shader_parameter(["left_arm", "right_arm"][i], Vector2(0.24, 0.93))
	_skin_material.set_shader_parameter("arm_color", club.primary if who.id % 2 else BLACK)
	_skin_material.set_shader_parameter("gloved", 0.0 if job_ == "passer" else 1.0)
	_skin_material.set_shader_parameter("glove_color", WHITE if who.id % 4 < 2 else BLACK)
	_skin_material.set_shader_parameter("glove_trim", club.primary)
	_skin_material.set_shader_parameter("glove_palm", Color(0.10, 0.10, 0.11) if who.id % 2 else club.secondary)
	_together(func() -> void: _helmet_of(club))
	_under_helmet()
	_model.position = Vector3.ZERO
	wearer = BseWearer.new(skeleton, _model.scale.y)


## Hair and a modelled beard can't be seen inside a helmet, and cost more than all the rest of him. The painted beard stays.
func _under_helmet() -> void:
	for hidden: MeshInstance3D in [looks._hair_mesh, looks._beard_mesh]:
		if hidden:
			hidden.visible = false


func _helmet_of(club: Team) -> void:
	var head := _on("head")
	var own := PlayerLooks.size_of(player)
	var size := Vector3(0.121 * own.x, 0.138, 0.146 * own.z)
	var look := ShaderMaterial.new()
	look.shader = preload("res://watch/gridiron/helmet.gdshader")
	var light := club.id == "MAD"
	var main := club.secondary if light else club.primary
	var second := club.primary if light else club.secondary
	look.set_shader_parameter("color", main)
	look.set_shader_parameter("stripe", second)
	look.set_shader_parameter("ink", second)
	look.set_shader_parameter("mark", 1 if light else 2)
	look.set_shader_parameter("size", size)
	Build.mesh(head, shell(size, -1.15, 36, 20), HELMET, look)
	# The cage: bars round the face, held by uprights. Linemen have more of them than a passer.
	var steel := Build.paint(second if light else Color("e8e6df"), 0.35, 0.1)
	var ring := func(high: float, wide: float, deep: float, far: float) -> void:
		var last := Vector3.ZERO
		for i in 11:
			var turn := lerpf(-far, far, i / 10.0)
			var next := HELMET + Vector3(sin(turn) * wide, high - 0.012 * cos(turn), cos(turn) * deep)
			if i > 0:
				Build.bar(head, last, next, 0.0042, steel)
			last = next
	ring.call(-0.030, 0.112, 0.178, 1.25)
	ring.call(-0.068, 0.108, 0.182, 1.22)
	ring.call(-0.104, 0.098, 0.172, 1.15)
	for x: float in [-0.030, 0.030] if _role in ["line", "end", "backer"] else [0.0]:
		Build.bar(head, HELMET + Vector3(x, 0.040, 0.140), HELMET + Vector3(x, -0.042, 0.175), 0.0042, steel)
	for x: float in [-0.036, 0.036]:
		Build.bar(head, HELMET + Vector3(x, -0.040, 0.172), HELMET + Vector3(x, -0.115, 0.163), 0.0042, steel)
	for side: float in [-1.0, 1.0]:
		Build.bar(head, HELMET + Vector3(side * 0.106, -0.034, 0.056), HELMET + Vector3(side * 0.089, -0.110, 0.072), 0.0042, steel)
	# The strap under the chin.
	var strap := cloth(Color("ececea"), 0.6)
	for side: float in [-1.0, 1.0]:
		Build.bar(head, HELMET + Vector3(side * 0.106, -0.070, 0.050), HELMET + Vector3(side * 0.028, -0.128, 0.104), 0.006, strap)
	Build.mesh(head, shell(Vector3(0.034, 0.018, 0.020), -PI / 2.0, 14, 8), HELMET + Vector3(0, -0.128, 0.104), strap)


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
