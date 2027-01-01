class_name GridironFigure
extends BallFigure
## A player of the shared engine in football gear: a shirt cut over shoulder pads, padded trousers, a helmet with its cage, cleats and
## gloves. The bodies of the physics move him, so he has no moves of his own.

const HELMET := Vector3(0, 0.108, 0.004)
const WARDROBE := "res://bse/body/clothes/pads.glb"
const GEAR_SHADER := preload("res://watch/gridiron/gear.gdshader")
const TOWEL_SHADER := preload("res://watch/gridiron/towel.gdshader")
const CLOTH_SHADER := preload("res://watch/gridiron/gridiron_cloth.gdshader")
## Whose clothes each job wears: they are sewn for four different bodies. The others wear those of the plain strong one.
const SEWN := {"line": "_line", "back": "_back", "backer": "_back", "wide": "_lean", "cover": "_lean"}
## The shoes and socks of the basketball player he is made from.
const INDOORS: Array[String] = ["shoe", "sole", "lace", "sock"]

## Lays him over his body in the physics.
var wearer: BseWearer


func _init() -> void:
	super()
	mover.free()
	animations.active = false
	GridironWearer.prepare(skeleton, _rest)
	_put("cleats", "cleats", _cleats)
	for pair: Array in [[_cleats, 0, "leather", 0.14, 0.6], [_strap, 1, "leather", 0.10, 0.5], [_long_socks, 2, "nylon", 0.12, 0.5]]:
		pair[0].shader = GEAR_SHADER
		pair[0].set_shader_parameter("part", pair[1])
		_covered(pair[0], pair[2], pair[3], pair[4])


var _cleats := ShaderMaterial.new()
var _strap := ShaderMaterial.new()
var _long_socks := ShaderMaterial.new()

## Everything that hangs in the wardrobe, ready to wear, by its name there: [mesh, skin]. Everybody shares it.
static var _hung_up := {}


static func _from_wardrobe(what: String) -> Array:
	if _hung_up.is_empty():
		var made: Node3D = load(WARDROBE).instantiate()
		for part: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
			# They were hung on his bones with care in build_pads.py.
			_hung_up[str(part.name)] = [part.mesh, part.skin]
		made.free()
	return _hung_up[what]


## Puts a piece from the wardrobe on him, in place of what he wears there. Before wear(), which fits it to him.
func _put(what: String, as_: String, paint: Material) -> void:
	if not _parts.has(as_):
		var part := MeshInstance3D.new()
		part.name = as_
		skeleton.add_child(part)
		part.skeleton = NodePath("..")
		_parts[as_] = part
	var found := _from_wardrobe(what)
	_parts[as_].mesh = found[0]
	_skins[as_] = found[1]
	_parts[as_].material_override = paint


func _outfit() -> String:
	return WARDROBE


## The clothes that were sewn for a man of his build.
func _sewn_for(job_: String) -> void:
	var build: String = SEWN.get(job_, "")
	_put("shirt" + build, "shirt", _jersey)
	_put("pants_short" + build, "trousers_short", _shorts)
	_put("belt" + build, "belt", _strap)
	for side: String in ["_L", "_R"]:
		_put("stirrup" + side, "stirrup" + side, _long_socks)
	for part: ShaderMaterial in [_jersey, _shorts]:
		part.shader = CLOTH_SHADER


func _shape() -> BodyShape:
	return GridironShape.new(player, _role)


## job is his place on the team: line, end, back, wide, passer, backer or cover.
func dress(who: Player, club: Team, which: String, job_: String) -> void:
	_role = job_
	_sewn_for(job_)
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
	# How much of the field is on him, and where.
	soil({"line": 0.55, "end": 0.55, "back": 0.5, "backer": 0.45}.get(job_, 0.25) * (0.4 + 0.2 * _pick("dirt", 4)))
	for part: ShaderMaterial in [_jersey, _shorts]:
		part.set_shader_parameter("luck", fmod(who.id * 0.377, 1.0))
	_jersey.set_shader_parameter("piped", false)
	_shorts.set_shader_parameter("piped", true)
	for name: String in _parts:
		if name.get_slice("_", 0) in ["skin", "arm", "shorts", "jersey", "leg", "elbow", "knee", "ankle"] + INDOORS or name.begins_with("wristband"):
			_show(name, false)
	_show("trousers_short", true)
	_under.albedo_color = BLACK if who.id % 3 else club.primary
	_strap.set_shader_parameter("accent", kit["shorts"])
	_strap.set_shader_parameter("color", WHITE if (kit["shorts"] as Color).get_luminance() < 0.04 else BLACK)
	for side: String in ["_L", "_R"]:
		_parts["stirrup" + side].material_override = _long_socks
	# White up to the calf or in one color, as he likes it.
	_long_socks.set_shader_parameter("color", club.primary)
	_long_socks.set_shader_parameter("accent", WHITE)
	_long_socks.set_shader_parameter("half_way", [0.30, 0.255, 0.0][_pick("socks", 3)])
	_skin_material.set_shader_parameter("shirt", -1.0)
	_skin_material.set_shader_parameter("sock", 2.0)
	_skin_material.set_shader_parameter("strong", {"passer": 0.5, "line": 0.55, "wide": 0.8, "cover": 0.9}.get(job_, 1.0))
	_skin_material.set_shader_parameter("under_sleeve", 0.245)
	_worn["elbow"].set_shader_parameter("outward", 0.0100)
	_worn["wristband"].set_shader_parameter("outward", 0.0015)
	var dark := _pick("cleats", 3) > 0
	_cleats.set_shader_parameter("color", BLACK if dark else WHITE)
	_cleats.set_shader_parameter("accent", [club.primary, WHITE if dark else BLACK, club.primary][_pick("overlay", 3)])
	_cleats.set_shader_parameter("plate", Color("dcdcd8") if _pick("plate", 2) else Color("1c1d20"))
	_cleats.set_shader_parameter("lace", WHITE if _pick("lace", 2) or not dark else BLACK)
	_cleats.set_shader_parameter("design", _pick("cut", 3))
	_jersey.set_shader_parameter("number", Uniforms.block_picture(kit, who.number) if who.number > 0 else null)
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
	_extras(club, sleeved)
	_model.position = Vector3.ZERO
	wearer = GridironWearer.new(skeleton, _model.scale.y)


## How dirty his clothes are, from 0 (just washed) to 1.
func soil(much: float) -> void:
	for part: ShaderMaterial in [_jersey, _shorts]:
		part.set_shader_parameter("dirt", much)


## One of `many` choices that stays the same for this player, and has nothing to do with his other choices.
func _pick(what: String, many: int) -> int:
	return absi(hash("%s %d" % [what, player.id])) % many


## What some wear and others don't: bands at the elbow and wrist, a passer's card with the plays, a towel in the belt.
func _extras(club: Team, sleeved: int) -> void:
	var tint := [WHITE, BLACK, club.primary][_pick("bands", 3)] as Color
	_worn["elbow"].set_shader_parameter("color", tint)
	_worn["wristband"].set_shader_parameter("color", BLACK if _role == "passer" else tint)
	var bare := [sleeved != 0 and sleeved != 2, sleeved != 1 and sleeved != 2]
	var elbows := _pick("elbows", 8) if _role in ["line", "end", "backer", "back"] else 0
	for i in 2:
		var side: String = ["L", "R"][i]
		_show("elbow_pad_" + side, bare[i] and elbows in [1 + i, 3])
		if _role == "passer":
			_show("wristband_long_" + side, i == 0 and bare[i])
		else:
			_show("wristband_short_" + side, bare[i] and _pick("wrist", 5) in [i, 2] and _role in ["back", "wide", "cover", "backer"])
	if _pick("towel", 5) < {"passer": 4, "wide": 3, "cover": 3, "back": 3, "line": 1}.get(_role, 1):
		_towel = _on("pelvis")
		_towel_side = -1.0 if _pick("towel side", 2) else 1.0
		var hung := MeshInstance3D.new()
		hung.mesh = _cloth_strip()
		var woven := ShaderMaterial.new()
		woven.shader = TOWEL_SHADER
		hung.material_override = woven
		_towel.add_child(hung)


var _towel: BoneAttachment3D
var _towel_side := 1.0
var _swings := Vector2.ZERO
var _swung := Vector2.ZERO


## A hand towel folded once, hanging down from where it is tucked in: gathered at the belt, in soft folds below, with a woven border at
## both ends. The half behind hangs lower, so that one sees it is cloth folded over and not a tag.
static func _cloth_strip() -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in 2:
		made.set_smooth_group(layer)
		var long := 0.215 + 0.040 * layer
		for row in 10:
			for col in 9:
				for k: Vector2i in [Vector2i(col, row), Vector2i(col + 1, row), Vector2i(col + 1, row + 1), Vector2i(col, row), Vector2i(col + 1, row + 1), Vector2i(col, row + 1)]:
					var down := k.y / 10.0
					var across := k.x / 9.0 - 0.5
					var fold := sin(across * 17.0 + layer * 1.3 + down * 0.8)
					var border := absf(long * (1.0 - down) - 0.022) < 0.012
					made.set_color(Color.WHITE * ((0.84 if border else 0.96) + 0.08 * fold * (1.0 - 0.5 * down) - 0.10 * layer))
					made.add_vertex(Vector3(across * lerpf(0.046, 0.098, sqrt(down)) + layer * 0.007 * down, -long * down - 0.006 * across * down, 0.0065 * fold * (0.5 + down * 0.7) - layer * 0.005))
	made.index()
	made.generate_normals()
	return made.commit()


## The towel hangs down, trails behind when he runs, and lies on the thigh that lifts it. Call it after the wearer has laid him.
func hang(delta: float, speed: Vector3) -> void:
	if _towel == null or not is_inside_tree():
		return
	var hips := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("pelvis"))
	var side := "L" if _towel_side > 0.0 else "R"
	var hip := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("thigh_" + side)).origin
	var knee := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("shin_" + side)).origin
	var own := hips.basis.orthonormalized()
	var pull := own.inverse() * (Vector3.DOWN * 9.8 - speed * 0.9)
	var leg := own.inverse() * (knee - hip).normalized()
	# How far it hangs forward and out, in radians, with a little weight of its own.
	var wants := Vector2(atan2(pull.z, maxf(-pull.y, 0.5)), clampf(atan2(pull.x, maxf(-pull.y, 0.5)), -0.5, 0.5))
	var least := atan2(leg.z, maxf(-leg.y, 0.05))
	# A thigh that is up stands higher than the belt, with its pad on top.
	var lift := 0.085 * smoothstep(0.75, 1.40, least)
	least += 0.10
	var h := minf(delta, 0.05)
	_swung += ((wants - _swings) * 90.0 - _swung * 15.0) * h
	_swings += _swung * h
	if _swings.x < least:
		_swings.x = least
		_swung.x = maxf(_swung.x, 0.0)
	_swings = _swings.clamp(Vector2(-0.6, -0.7), Vector2(2.2, 0.7))
	var hung := _towel.get_child(0) as MeshInstance3D
	hung.set_instance_shader_parameter("lift", lift)
	hung.transform = Transform3D(Basis(Vector3.BACK, _swings.y) * Basis(Vector3.RIGHT, -_swings.x), Vector3(_towel_side * 0.085, 0.066, 0.126 + 0.016 * maxf(_shape_heavy(), 0.0)))


func _shape_heavy() -> float:
	return clampf((player.weight / 200.0 - 1.0) * 2.0, -0.5, 1.6)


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
	# Who has to see and catch has an open cage; who hits with his head up in the trenches has a closed one.
	var open := _role in ["wide", "cover", "passer"] and _pick("cage", 3) > 0
	if not open:
		ring.call(-0.068, 0.108, 0.182, 1.22)
	ring.call(-0.104, 0.098, 0.172, 1.15)
	for x: float in [-0.030, 0.030] if _role in ["line", "end", "backer"] else [0.0]:
		Build.bar(head, HELMET + Vector3(x, 0.040, 0.140), HELMET + Vector3(x, -0.042, 0.175), 0.0042, steel)
	if _role == "line":
		for x: float in [-0.066, 0.066]:
			Build.bar(head, HELMET + Vector3(x, -0.036, 0.158), HELMET + Vector3(x, -0.110, 0.146), 0.0042, steel)
	if _pick("visor", 10) < {"back": 5, "wide": 4, "cover": 4, "backer": 2}.get(_role, 0):
		Build.mesh(head, _visor(), HELMET, _tinted(_pick("tint", 3) > 0))
	for x: float in [-0.036, 0.036]:
		Build.bar(head, HELMET + Vector3(x, -0.040, 0.172), HELMET + Vector3(x, -0.115, 0.163), 0.0042, steel)
	for side: float in [-1.0, 1.0]:
		Build.bar(head, HELMET + Vector3(side * 0.106, -0.034, 0.056), HELMET + Vector3(side * 0.089, -0.110, 0.072), 0.0042, steel)
	# The strap under the chin.
	var strap := cloth(Color("ececea") if _pick("strap", 3) else BLACK, 0.6)
	for side: float in [-1.0, 1.0]:
		Build.bar(head, HELMET + Vector3(side * 0.106, -0.070, 0.050), HELMET + Vector3(side * 0.028, -0.128, 0.104), 0.006, strap)
	Build.mesh(head, shell(Vector3(0.034, 0.018, 0.020), -PI / 2.0, 14, 8), HELMET + Vector3(0, -0.128, 0.104), strap)


## The shield before the eyes: a bent pane behind the cage.
static func _visor() -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		for j in 3:
			for k: Vector2i in [Vector2i(i, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i + 1, j)]:
				var turn := lerpf(-1.10, 1.10, k.x / 16.0)
				var high := lerpf(0.046, -0.036 + 0.010 * absf(turn), k.y / 3.0)
				made.add_vertex(Vector3(sin(turn) * 0.108, high, cos(turn) * lerpf(0.150, 0.166, k.y / 3.0)))
	made.index()
	made.generate_normals()
	return made.commit()


static func _tinted(dark: bool) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = Color(0.02, 0.025, 0.035, 0.93) if dark else Color(0.75, 0.82, 0.88, 0.16)
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	made.roughness = 0.05
	made.metallic_specular = 0.8
	return made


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
