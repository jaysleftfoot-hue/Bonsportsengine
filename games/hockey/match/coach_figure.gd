class_name CoachFigure
extends OfficialFigure
## A coach in 3D: the officials' figure in a suit and tie and with shoes instead of skates. The tie is in his team's
## color, and the same coach always wears the same suit.

const SUIT_SHADER := preload("res://match/suit.gdshader")
const SUITS: Array[Color] = [Color(0.045, 0.060, 0.115), Color(0.075, 0.080, 0.092), Color(0.030, 0.030, 0.036), Color(0.150, 0.158, 0.172), Color(0.055, 0.085, 0.160)]
const LEATHER: Array[Color] = [Color(0.022, 0.020, 0.020), Color(0.085, 0.040, 0.020)]
## What he does without.
const NOT_WORN: Array[String] = ["holder", "steel", "helmet", "visor", "fitting", "lace"]
## How far his ankles are above the soles of his shoes, in metres.
const ANKLES := 0.080

## The lower half of the jacket: from and to this height on the model, in so many rings and slices, and how loosely it hangs.
const SKIRT_FROM := 1.215
const SKIRT_TO := 0.880
const RINGS := 9
const SLICES := 48
const LOOSE := 0.007

static var _skirt: ArrayMesh

var _coach_team: Team
var _person_made: Player
var _suit: ShaderMaterial


## `person` is only for his face and build, see person_for().
func dress_coach(person: Player, team: Team, prints: JerseyPrints) -> void:
	_coach_team = team
	_person_made = person
	dress(false, 0, "", prints)
	bare_head()
	# What dressing him like a player has put back on.
	for surface in _body.mesh.get_surface_count():
		if _body.mesh.surface_get_material(surface).resource_name in NOT_WORN:
			_body.set_surface_override_material(surface, _nothing())
	_hang_skirt()


func _person(_number: int, _seed_text: String) -> Player:
	return _person_made


## A person with the looks of a coach with this name. He is the same every time.
static func person_for(name: String, age: int, team: Team) -> Player:
	var person := Player.new()
	var key := "coach/%s/%s" % [team.id, name]
	person.id = -absi(hash(key)) - 1
	person.position = "D"
	person.age = age
	PlayerRandomizer.fill(person, key)
	var parts := name.split(" ", false, 1)
	person.first_name = parts[0] if parts.size() > 1 else ""
	person.last_name = parts[-1]
	person.looks["jersey_fit"] = "regular"
	person.gear["neck_guard"] = "no"
	person.gear["undershirt"] = "white"
	person.gear["visor"] = "none"
	return person


func _dress_official(model: Node3D, is_referee: bool) -> Dictionary:
	var worn := super(model, is_referee)
	var pick := absi(hash("suit/%d" % _person_made.id))
	var cloth := SUITS[pick % SUITS.size()]
	var suit := ShaderMaterial.new()
	suit.shader = SUIT_SHADER
	suit.set_shader_parameter("grain", Rink.grain())
	suit.set_shader_parameter("cloth", cloth)
	# The team's color, as long as it can be told from the shirt.
	var tie := _coach_team.primary
	var line := _coach_team.secondary
	if tie.get_luminance() > 0.55:
		tie = _coach_team.secondary
		line = _coach_team.primary
	if tie.get_luminance() > 0.55:
		tie = tie.darkened(0.55)
	suit.set_shader_parameter("tie", tie)
	suit.set_shader_parameter("tie_stripe", line)
	suit.set_shader_parameter("is_striped", pick / 7 % 3 > 0)
	_jersey = suit
	_suit = suit
	worn["jersey"] = suit
	var shoe := _gear(LEATHER[pick / 11 % LEATHER.size()], 0.3)
	worn["pants"] = _gear(cloth, 0.85, 0.0, 0.003)
	worn["collar"] = suit
	worn["base"] = _gear(Color(0.88, 0.89, 0.91), 0.8)
	worn["boot"] = shoe
	worn["toe"] = shoe
	for surface in _body.mesh.get_surface_count():
		var made_of := _body.mesh.surface_get_material(surface).resource_name
		if not made_of in NOT_WORN:
			_body.set_surface_override_material(surface, worn[made_of])
	return worn


func _nothing() -> Material:
	var hidden := StandardMaterial3D.new()
	hidden.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hidden.albedo_color = Color.TRANSPARENT
	return hidden


## The model's shirt is tucked in, so the jacket gets its own lower half. It uses the body's skin, which makes it as
## wide as he is.
func _hang_skirt() -> void:
	var bones := {}
	for bind in _body.skin.get_bind_count():
		var bone := _body.skin.get_bind_bone(bind)
		bones[_skeleton.get_bone_name(bone) if bone >= 0 else String(_body.skin.get_bind_name(bind))] = bind
	if _skirt == null:
		_skirt = _make_skirt(int(bones["pelvis"]), int(bones["spine"]))
	var skirt := MeshInstance3D.new()
	skirt.name = "Skirt"
	skirt.mesh = _skirt
	skirt.skin = _body.skin
	skirt.material_override = _suit
	_body.get_parent().add_child(skirt)
	skirt.transform = _body.transform
	skirt.skeleton = skirt.get_path_to(_skeleton)


## Rings round the body, each just outside the shirt and trousers and never narrower than the one above it. The first
## is under the shirt, so that no edge shows.
func _make_skirt(pelvis: int, spine: int) -> ArrayMesh:
	var far: Array[PackedFloat32Array] = []
	for ring in RINGS:
		var row := PackedFloat32Array()
		row.resize(SLICES)
		far.append(row)
	var step := (SKIRT_FROM - SKIRT_TO) / (RINGS - 1)
	for surface in _body.mesh.get_surface_count():
		if not _body.mesh.surface_get_material(surface).resource_name in ["jersey", "pants"]:
			continue
		var arrays := _body.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var parts: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		for index in points.size():
			var at := points[index]
			if at.y > SKIRT_FROM + step or at.y < SKIRT_TO - step or parts[index].x > 0.001:
				continue
			var slice := posmod(roundi(atan2(at.x, at.z) / TAU * SLICES), SLICES)
			var ring := clampi(roundi((SKIRT_FROM - at.y) / step), 0, RINGS - 1)
			far[ring][slice] = maxf(far[ring][slice], Vector2(at.x, at.z).length())
	for ring in RINGS:
		var row := far[ring]
		var even := row.duplicate()
		for slice in SLICES:
			var most := 0.0
			for near in [-1, 0, 1]:
				most = maxf(most, row[posmod(slice + near, SLICES)])
			even[slice] = maxf(most, far[ring - 1][slice] if ring > 0 else 0.0)
		far[ring] = even
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in RINGS:
		var high := SKIRT_FROM - ring * step
		var share := float(ring) / (RINGS - 1)
		for slice in SLICES + 1:
			var here := slice % SLICES
			var wide := (far[ring][here] * 2.0 + far[ring][posmod(here - 1, SLICES)] + far[ring][(here + 1) % SLICES]) / 4.0 + lerpf(-0.012, LOOSE, minf(share * 5.0, 1.0)) + share * 0.010
			var turn := TAU * slice / SLICES
			var at := Vector3(sin(turn) * wide, high, cos(turn) * wide)
			tool.set_uv(Vector2(at.x, 1.0 - at.y))
			tool.set_uv2(Vector2(0.0, 1.0 + at.z))
			tool.set_color(Color.WHITE)
			var on_spine := clampf((high - 1.08) / 0.13, 0.0, 1.0)
			tool.set_bones(PackedInt32Array([pelvis, spine, 0, 0]))
			tool.set_weights(PackedFloat32Array([1.0 - on_spine, on_spine, 0.0, 0.0]))
			tool.add_vertex(at)
	for ring in RINGS - 1:
		for slice in SLICES:
			var a := ring * (SLICES + 1) + slice
			for corner: int in [a, a + 1, a + SLICES + 1, a + 1, a + SLICES + 2, a + SLICES + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()


## Standing still with straight legs and his arms at his sides, his shoes on the ground at `spot`.
func stand_at(spot: Vector3) -> void:
	position = spot
	_tree.advance(0.4)
	_tree.active = false
	process_mode = Node.PROCESS_MODE_DISABLED
	# Nothing keeps his balance or holds a stick for him.
	for helper: SkeletonModifier3D in _skeleton.find_children("*", "SkeletonModifier3D", false, false):
		helper.active = false
	# The model itself stands upright with his arms out. The figure rests in a skating stance.
	var model: Node3D = OFFICIAL_MODEL.instantiate()
	var upright: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	for bone in _skeleton.get_bone_count():
		var same := upright.find_bone(_skeleton.get_bone_name(bone))
		if same >= 0:
			_skeleton.set_bone_pose_rotation(bone, upright.get_bone_rest(same).basis.get_rotation_quaternion())
			_skeleton.set_bone_pose_position(bone, _skeleton.get_bone_rest(bone).origin)
	model.free()
	_skeleton.force_update_all_bone_transforms()
	for side: String in ["L", "R"]:
		_hang(_skeleton.find_bone("upper_arm_" + side), _skeleton.find_bone("forearm_" + side), 0.20)
		_hang(_skeleton.find_bone("forearm_" + side), _skeleton.find_bone("hand_" + side), 0.09)
	var ankle := (_skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone("foot_L"))).origin.y
	position.y += spot.y + ANKLES - ankle


## Turns a bone so that the next one hangs under it, and a little away from the body.
func _hang(bone: int, next: int, out: float) -> void:
	var pose := _skeleton.get_bone_global_pose(bone)
	var now := (_skeleton.get_bone_global_pose(next).origin - pose.origin).normalized()
	var way := Vector3(signf(pose.origin.x) * out, -1.0, 0.03).normalized()
	var turned := Basis(Quaternion(now, way)) * pose.basis
	var above := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis
	_skeleton.set_bone_pose_rotation(bone, (above.inverse() * turned).get_rotation_quaternion())
	_skeleton.force_update_all_bone_transforms()
