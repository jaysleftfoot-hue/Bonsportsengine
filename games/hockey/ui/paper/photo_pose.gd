class_name PhotoPose
extends RefCounted
## Poses a figure by hand for a picture: feet on the ground, his weight on one leg, head up, and his arms the way
## people really hold them. It starts from the model's own upright pose. Everything small about it comes from `luck`,
## so no two players stand the same way and the same picture always comes out the same.
##
## In here "forward" is +z, his left is +x and up is +y, in metres from the ground between his feet.

const STANDING: Array[String] = ["behind", "front", "sides", "round_left", "round_right", "round_both", "hips"]
const SITTING: Array[String] = ["knees", "clasped", "lap", "one_knee"]
## For the men round the one with the cup, in the order of their places.
const CHEERING: Array[String] = ["clap", "both_up", "fist_left", "clap", "fist_right", "sides"]
## From the wrist to the middle of the palm: along the fingers, and out of the palm.
const PALM := Vector2(0.085, 0.022)
## How high the ankle is above the ice in skates.
const ANKLE := 0.14

static var _upright := {}
static var _hands: ArrayMesh
static var _hands_skin: Skin
static var _collar: ArrayMesh

var _skeleton: Skeleton3D
var _size := 1.0
var _luck := RandomNumberGenerator.new()
var _is_goalie := false


## Poses a figure that is in the tree and stands at `ground`. `person` holds { style, luck, seat (height, when he
## sits), look (a place in the world), hands (by "L" and "R": { at, palm, fingers }, in the world) }.
## Returns how far each palm ended up from the place it was meant to be, by side.
func pose(figure: SkaterFigure, person: Dictionary) -> Dictionary:
	var tree: AnimationTree = figure.find_children("*", "AnimationTree", true, false)[0]
	tree.active = false
	figure.process_mode = Node.PROCESS_MODE_DISABLED
	_skeleton = figure.find_children("*", "Skeleton3D", true, false)[0]
	_is_goalie = figure.is_goalie()
	for helper: SkeletonModifier3D in _skeleton.find_children("*", "SkeletonModifier3D", false, false):
		helper.active = false
	_luck.seed = hash("photo/%s" % person.get("luck", 0))
	_read(_is_goalie)
	for bone in _skeleton.get_bone_count():
		_skeleton.set_bone_pose_rotation(bone, (_upright[_skeleton.get_bone_name(bone)] as Array)[0])
		_skeleton.set_bone_pose_position(bone, _skeleton.get_bone_rest(bone).origin)
	_skeleton.force_update_all_bone_transforms()
	_size = _skeleton.global_basis.get_scale().y
	# The ground in the skeleton's own space.
	var floor_at := (_skeleton.global_transform.affine_inverse() * figure.global_position).y
	var style := str(person.get("style", "sides"))
	if person.has("seat"):
		_sit(floor_at, float(person["seat"]) / _size, bool(person.get("wide", false)))
	else:
		_stand(floor_at, bool(person.get("effort", false)))
	if person.has("look"):
		_look(person["look"])
	var hands: Dictionary = person.get("hands", {})
	_arms(style, hands)
	var missed := {}
	var into := _skeleton.global_transform.affine_inverse()
	for side: String in hands:
		var grip: Dictionary = hands[side]
		var fingers := (into.basis * (grip["fingers"] as Vector3)).normalized()
		var palm := (into.basis * (grip["palm"] as Vector3)).normalized()
		_hold(side, into * (grip["at"] as Vector3), palm, fingers, float(grip.get("out", 0.5)))
		missed[side] = _palm(side).distance_to(into * (grip["at"] as Vector3)) * _size
	return missed


# --- The whole body ---

func _stand(floor_at: float, effort: bool) -> void:
	# His weight is on one leg: the hips go that way and the other knee is loose.
	var weight := signf(_luck.randf() - 0.5)
	var relaxed := _luck.randf_range(0.3, 1.0)
	var pelvis := _skeleton.find_bone("pelvis")
	var start := _skeleton.get_bone_pose_position(pelvis)
	var stance := _luck.randf_range(0.10, 0.17) + (0.06 if effort else 0.0)
	start.x += weight * 0.030 * relaxed
	start.y -= 0.025 + 0.02 * relaxed + (0.03 if effort else 0.0)
	var foot := _skeleton.get_bone_global_pose(_skeleton.find_bone("foot_L")).origin.y
	# As tall as he is, over the ground.
	start.y += floor_at + ANKLE - foot
	_skeleton.set_bone_pose_position(pelvis, start)
	_skeleton.force_update_all_bone_transforms()
	_turn("pelvis", Vector3(0, 0, 1), -weight * 2.5 * relaxed)
	_turn("spine", Vector3(0, 0, 1), weight * 3.5 * relaxed)
	_turn("spine", Vector3(0, 1, 0), _luck.randf_range(-9.0, 9.0))
	_turn("chest", Vector3(1, 0, 0), _luck.randf_range(-3.0, 3.0) - (5.0 if effort else 0.0))
	for side: String in ["L", "R"]:
		var out := 1.0 if side == "L" else -1.0
		var ahead := _luck.randf_range(-0.02, 0.07) + (0.05 if out != weight else 0.0)
		_step(side, Vector3(out * stance, floor_at + ANKLE, ahead - 0.015), out * _luck.randf_range(8.0, 24.0), out * 0.25)


func _sit(floor_at: float, seat: float, wide: bool) -> void:
	var pelvis := _skeleton.find_bone("pelvis")
	var start := _skeleton.get_bone_pose_position(pelvis)
	start.y = floor_at + seat + 0.115
	_skeleton.set_bone_pose_position(pelvis, start)
	_skeleton.force_update_all_bone_transforms()
	_turn("pelvis", Vector3(1, 0, 0), -8.0)
	# Someone with the cup between his feet leans over it.
	_turn("spine", Vector3(1, 0, 0), _luck.randf_range(9.0, 17.0) if not wide else 24.0)
	_turn("spine", Vector3(0, 1, 0), _luck.randf_range(-7.0, 7.0))
	_turn("spine", Vector3(0, 0, 1), _luck.randf_range(-3.0, 3.0))
	_turn("chest", Vector3(1, 0, 0), _luck.randf_range(0.0, 6.0))
	var apart := _luck.randf_range(0.14, 0.21) if not wide else 0.33
	for side: String in ["L", "R"]:
		var out := 1.0 if side == "L" else -1.0
		var ahead := _luck.randf_range(0.38, 0.50)
		_step(side, Vector3(out * apart, floor_at + ANKLE, ahead), out * _luck.randf_range(6.0, 22.0), out * (0.35 if not wide else 0.9))


## Turns his face to a place, give or take a little, the neck and the head sharing it.
func _look(place: Vector3) -> void:
	var head := _skeleton.get_bone_global_pose(_skeleton.find_bone("head")).origin
	var way := (_skeleton.global_transform.affine_inverse() * place - head).normalized()
	var across := clampf(rad_to_deg(atan2(way.x, way.z)), -45.0, 45.0) + _luck.randf_range(-7.0, 7.0)
	var up := clampf(rad_to_deg(asin(clampf(way.y, -1.0, 1.0))), -30.0, 34.0) + _luck.randf_range(-3.5, 3.5)
	# Whatever the body leans and turns, the head makes up for.
	var chest := _skeleton.get_bone_global_pose(_skeleton.find_bone("chest")).basis * _model("chest").inverse()
	var tilt := _luck.randf_range(-6.0, 6.0)
	var wanted := Basis(Vector3.UP, deg_to_rad(across)) * Basis(Vector3.RIGHT, deg_to_rad(-up)) * Basis(Vector3.BACK, deg_to_rad(tilt))
	var from := chest.get_rotation_quaternion()
	_put("neck", Basis(from.slerp(wanted.get_rotation_quaternion(), 0.45)) * _model("neck"))
	_put("head", wanted * _model("head"))


# --- Arms ---

func _arms(style: String, taken: Dictionary) -> void:
	for side: String in ["L", "R"]:
		if taken.has(side):
			continue
		var out := 1.0 if side == "L" else -1.0
		var kind := style
		if style == "round_left":
			kind = "round" if side == "L" else ["sides", "behind"][_luck.randi() % 2]
		elif style == "round_right":
			kind = "round" if side == "R" else ["sides", "behind"][_luck.randi() % 2]
		elif style == "round_both":
			kind = "round"
		elif style == "fist_left":
			kind = "fist" if side == "L" else "sides"
		elif style == "fist_right":
			kind = "fist" if side == "R" else "sides"
		elif style == "both_up":
			kind = "fist"
		elif style == "one_knee":
			kind = "knees" if side == "L" else "lap"
		var shoulder := _at("upper_arm_" + side)
		var hips := _at("pelvis")
		var knee := _at("shin_" + side)
		var thigh := _at("thigh_" + side)
		var some := _luck.randf_range(-1.0, 1.0)
		match kind:
			"sides":
				_hold(side, Vector3(shoulder.x + out * (0.105 + 0.02 * some), hips.y - 0.13 + 0.015 * some, 0.02 + 0.03 * some), Vector3(-out, 0, -0.15), Vector3(0, -1, 0.12), 0.35)
			"behind":
				_hold(side, Vector3(out * 0.03, hips.y - 0.06 + 0.02 * out, -0.235), Vector3(0, 0, -1), Vector3(-out * 0.8, -0.6, 0), 1.2)
			"front":
				var high := hips.y - 0.10 + 0.01 * some
				_hold(side, Vector3(out * 0.01, high, 0.235 if side == "L" else 0.200), Vector3(0, -0.1, -1), Vector3(-out * 0.62, -0.78, 0), 1.1)
			"hips":
				_hold(side, Vector3(hips.x + out * 0.205, hips.y + 0.05, 0.03), Vector3(-out, 0, 0), Vector3(0, -0.45, 0.9), 2.2)
			"round":
				# Across the back of the man next to him, on his near shoulder.
				_hold(side, Vector3(shoulder.x + out * 0.36, shoulder.y - 0.02 + 0.03 * some, -0.20), Vector3(0, -0.1, 1), Vector3(out, -0.12, 0.05), 0.2)
			"fist":
				var high := 0.40 + 0.05 * some
				_hold(side, shoulder + Vector3(out * (0.16 + 0.05 * some), high, 0.12), Vector3(-out * 0.3, 0, 1), Vector3(-out * 0.1, 1, 0.05), 1.0)
			"clap":
				_hold(side, Vector3(out * 0.028, shoulder.y - 0.10 + 0.02 * out, 0.36), Vector3(-out, 0, 0), Vector3(-out * 0.1, 0.75, 0.6), 0.6)
			"knees":
				# On the thigh, just behind the knee.
				var along := (knee - thigh).normalized()
				_hold(side, knee - along * (0.07 + 0.03 * some) + Vector3(0, 0.085, 0), Vector3(0, -1, 0), (along + Vector3(-out * 0.25, -0.15, 0)).normalized(), 1.0)
			"lap":
				var along := (knee - thigh).normalized()
				_hold(side, thigh + along * (0.24 + 0.03 * some) + Vector3(-out * 0.03, 0.095, 0), Vector3(0, -1, 0), Vector3(-out * 0.75, -0.05, 0.65), 1.1)
			"clasped":
				var between := (_at("shin_L") + _at("shin_R")) / 2.0
				_hold(side, Vector3(between.x + out * 0.012, between.y + 0.03, between.z - 0.02 + 0.015 * out), Vector3(-out, -0.2, 0), Vector3(-out * 0.35, -0.55, 0.75), 0.9)


## Puts the palm of a hand on a place, facing it, with the fingers pointing along `fingers`. `out` says how far the
## elbow points away from the body rather than down.
func _hold(side: String, place: Vector3, palm: Vector3, fingers: Vector3, out: float) -> void:
	var side_way := 1.0 if side == "L" else -1.0
	palm = palm.normalized()
	fingers = (fingers - palm * fingers.dot(palm)).normalized()
	var wrist := place - fingers * PALM.x - palm * PALM.y
	var elbow := Vector3(side_way * out, -1.0, -0.35)
	_bend("upper_arm_" + side, "forearm_" + side, "hand_" + side, wrist, elbow)
	var rest := _model("hand_" + side)
	var rest_fingers := (_model_at("hand_" + side) - _model_at("forearm_" + side)).normalized()
	var rest_palm := Vector3(-side_way, -1, 0).normalized()
	rest_palm = (rest_palm - rest_fingers * rest_palm.dot(rest_fingers)).normalized()
	var from := Basis(rest_fingers, rest_palm, rest_fingers.cross(rest_palm))
	var to := Basis(fingers, palm, fingers.cross(palm))
	var turned := to * from.transposed()
	# The forearm turns with the hand, as a real one does, so that the wrist never wrings.
	var fore := _pose("forearm_" + side)
	var along := (_at("hand_" + side) - fore.origin).normalized()
	var now := (fore.basis * _model("forearm_" + side).inverse()) * rest_palm
	var flat := now - along * now.dot(along)
	var wanted := palm - along * palm.dot(along)
	if flat.length() > 0.2 and wanted.length() > 0.3:
		_put("forearm_" + side, Basis(along, flat.signed_angle_to(wanted, along) * 0.6) * fore.basis)
	_put("hand_" + side, turned * rest)


func _palm(side: String) -> Vector3:
	var way := _pose("hand_" + side)
	var turned := way.basis * _model("hand_" + side).inverse()
	var fingers := (_model_at("hand_" + side) - _model_at("forearm_" + side)).normalized()
	var palm := Vector3(-1.0 if side == "L" else 1.0, -1, 0).normalized()
	palm = (palm - fingers * palm.dot(fingers)).normalized()
	return way.origin + turned * (fingers * PALM.x + palm * PALM.y)


# --- Bones ---

func _step(side: String, ankle: Vector3, toes: float, knee_out: float) -> void:
	_bend("thigh_" + side, "shin_" + side, "foot_" + side, ankle, Vector3(knee_out, 0.0, 1.0))
	_put("foot_" + side, Basis(Vector3.UP, deg_to_rad(toes)) * _model("foot_" + side))


## Bends a limb so that its end lands on `goal`, or as near as it reaches, with the joint towards `pole`.
func _bend(first: String, second: String, third: String, goal: Vector3, pole: Vector3) -> void:
	var root := _at(first)
	var upper := root.distance_to(_at(second))
	var lower := _at(second).distance_to(_at(third))
	var way := goal - root
	var far := clampf(way.length(), absf(upper - lower) + 0.02, (upper + lower) * 0.997)
	way = way.normalized()
	var aside := (pole - way * pole.dot(way)).normalized()
	var angle := acos(clampf((upper * upper + far * far - lower * lower) / (2.0 * upper * far), -1.0, 1.0))
	_aim(first, second, way * cos(angle) + aside * sin(angle))
	_aim(second, third, (root + way * far - _at(second)).normalized())


func _aim(bone: String, next: String, way: Vector3) -> void:
	var from := _pose(bone)
	_put(bone, Basis(Quaternion((_at(next) - from.origin).normalized(), way.normalized())) * from.basis)


func _turn(bone: String, axis: Vector3, degrees: float) -> void:
	_put(bone, Basis(axis, deg_to_rad(degrees)) * _pose(bone).basis)


func _put(bone: String, basis: Basis) -> void:
	var index := _skeleton.find_bone(bone)
	var parent := _skeleton.get_bone_parent(index)
	var above := _skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	_skeleton.set_bone_pose_rotation(index, (above.inverse() * basis).get_rotation_quaternion())
	_skeleton.force_update_all_bone_transforms()


func _pose(bone: String) -> Transform3D:
	return _skeleton.get_bone_global_pose(_skeleton.find_bone(bone))


func _at(bone: String) -> Vector3:
	return _pose(bone).origin


## How a bone is turned, and where it is, on the model itself.
func _model(bone: String) -> Basis:
	return (_upright[bone] as Array)[1]


func _model_at(bone: String) -> Vector3:
	return (_upright[bone] as Array)[2]


# --- Without gloves ---

## Gives him bare hands in place of his gloves. A goalie keeps his: they are part of his gear in every picture.
static func take_gloves_off(figure: SkaterFigure, player: Player) -> void:
	if player.is_goalie():
		return
	var body: MeshInstance3D = figure.find_children("Player", "MeshInstance3D", true, false)[0]
	if _hands == null:
		_read_hands(body)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = PlayerLooks.TONES[int(player.looks["skin"]) - 1]
	skin.roughness = 0.6
	var trim: Material
	for surface in body.mesh.get_surface_count():
		if body.mesh.surface_get_material(surface).resource_name == "glove_trim":
			trim = body.get_surface_override_material(surface)
	for part: Array in [[_hands, _hands_skin, skin], [_collar, body.skin, trim]]:
		var worn := MeshInstance3D.new()
		worn.mesh = part[0]
		worn.skin = player_skin(player, part[1]) if part[1] == _hands_skin else part[1]
		worn.material_override = part[2]
		body.get_parent().add_child(worn)
		worn.transform = body.transform
		worn.skeleton = body.skeleton


static func player_skin(player: Player, from: Skin) -> Skin:
	return BodyShape.new(player).fitted(from)


## The referee's hands fit every figure. The trim of the gloves shares a surface with the edge of the collar, so the
## collar is cut out of it.
static func _read_hands(body: MeshInstance3D) -> void:
	var model: Node3D = OfficialFigure.OFFICIAL_MODEL.instantiate()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			if mesh.mesh.surface_get_material(surface).resource_name == "hand":
				_hands = ArrayMesh.new()
				_hands.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.mesh.surface_get_arrays(surface))
				_hands_skin = mesh.skin
	model.free()
	_collar = ArrayMesh.new()
	for surface in body.mesh.get_surface_count():
		if body.mesh.surface_get_material(surface).resource_name != "glove_trim":
			continue
		var arrays := body.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var kept := PackedInt32Array()
		var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for corner in range(0, corners.size(), 3):
			if absf(points[corners[corner]].x) < 0.3:
				kept.append_array(corners.slice(corner, corner + 3))
		arrays[Mesh.ARRAY_INDEX] = kept
		_collar.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


static func _read(_goalie: bool) -> void:
	if not _upright.is_empty():
		return
	var model: Node3D = SkaterFigure.SKATER_MODEL.instantiate()
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	for bone in skeleton.get_bone_count():
		var whole := skeleton.get_bone_global_rest(bone)
		_upright[skeleton.get_bone_name(bone)] = [skeleton.get_bone_rest(bone).basis.get_rotation_quaternion(), Basis(whole.basis.get_rotation_quaternion()), whole.origin]
	model.free()
