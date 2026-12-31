class_name BaseballStance
extends SkeletonModifier3D
## Puts a figure in a baseball stance on top of whatever it is doing, so that it keeps breathing. Hips and feet are placed first,
## then hands, and the elbows and knees follow with their real lengths. Places are for a model of 1.93 m, in the figure's space.

## hips: moved by. lean: trunk forward. twist: trunk to the left. feet and hands: left, right. knees: how far they point out.
const STANCES := {
	"field": {"hips": Vector3(0, -0.24, -0.16), "lean": 0.62, "feet": [Vector3(0.34, 0, 0.04), Vector3(-0.34, 0, -0.02)], "hands": [Vector3(0.24, 0.74, 0.40), Vector3(-0.24, 0.76, 0.38)], "knees": 0.35, "look": -0.45},
	"deep": {"hips": Vector3(0, -0.12, -0.10), "lean": 0.42, "feet": [Vector3(0.27, 0, 0.03), Vector3(-0.27, 0, -0.03)], "hands": [Vector3(0.25, 0.84, 0.27), Vector3(-0.25, 0.85, 0.26)], "knees": 0.3, "look": -0.32},
	"pitcher": {"hips": Vector3(0, -0.05, -0.02), "lean": 0.10, "feet": [Vector3(0.17, 0, 0.0), Vector3(-0.17, 0, 0.0)], "hands": [Vector3(0.055, 1.24, 0.30), Vector3(-0.075, 1.23, 0.27)], "knees": 0.1, "look": 0.0, "turn": 1.05},
	"batter": {"hips": Vector3(-0.04, -0.15, -0.06), "lean": 0.26, "feet": [Vector3(0.36, 0, 0.03), Vector3(-0.36, 0, 0.0)], "hands": [Vector3(-0.17, 1.42, 0.27), Vector3(-0.22, 1.50, 0.23)], "knees": 0.12, "look": -0.12, "turn": 1.10, "twist": -0.22},
	"deck": {"hips": Vector3(0, -0.02, 0), "lean": 0.05, "feet": [Vector3(0.18, 0, 0.0), Vector3(-0.18, 0, 0.05)], "hands": [Vector3(0.05, 1.10, 0.34), Vector3(-0.03, 1.17, 0.33)], "knees": 0.1, "look": 0.0},
	"catcher": {"hips": Vector3(0, -0.70, -0.20), "lean": 0.42, "feet": [Vector3(0.30, 0, 0.02), Vector3(-0.30, 0, -0.02)], "hands": [Vector3(0.10, 0.72, 0.62), Vector3(-0.30, 0.42, 0.02)], "knees": 1.0, "look": -0.30},
	"umpire": {"hips": Vector3(0, -0.24, -0.18), "lean": 0.55, "feet": [Vector3(0.32, 0, 0.05), Vector3(-0.32, 0, -0.05)], "hands": [Vector3(0.31, 0.72, 0.23), Vector3(-0.31, 0.72, 0.17)], "knees": 0.35, "look": -0.42},
	"coach": {"hips": Vector3(0, -0.10, -0.10), "lean": 0.45, "feet": [Vector3(0.24, 0, 0.0), Vector3(-0.24, 0, 0.0)], "hands": [Vector3(0.26, 0.76, 0.21), Vector3(-0.26, 0.76, 0.21)], "knees": 0.25, "look": -0.38},
}

var role := "field"
var bat: Node3D
var glove: Node3D
var glove_side := "L"
var _phase := randf() * TAU
var _time := 0.0


func _process_modification_with_delta(delta: float) -> void:
	_time += delta
	var on := get_skeleton()
	var how: Dictionary = STANCES[role]
	var size := on.get_bone_global_rest(on.find_bone("pelvis")).origin.y / 1.0868
	size = maxf((on.get_bone_global_pose(on.find_bone("pelvis")).origin.y) / 1.07, 0.85) if size <= 0.0 else size
	# A little weight from foot to foot, and breath.
	var sway := Vector3(sin(_time * 1.1 + _phase) * 0.018, sin(_time * 2.2 + _phase) * 0.006, 0)
	var breath := sin(_time * 1.7 + _phase)
	var pelvis := on.find_bone("pelvis")
	var rest := on.get_bone_rest(pelvis)
	on.set_bone_pose_position(pelvis, Vector3(0, on.get_bone_pose_position(pelvis).y, 0) + ((how["hips"] as Vector3) + sway) * size)
	var twist: float = how.get("twist", 0.0)
	on.set_bone_pose_rotation(pelvis, Quaternion(Vector3.RIGHT, how["lean"] * 0.55) * rest.basis.get_rotation_quaternion())
	for part: Array in [["spine", 0.25, 0.4], ["chest", 0.20, 0.6]]:
		var bone := on.find_bone(part[0])
		var own := on.get_bone_rest(bone).basis.get_rotation_quaternion()
		on.set_bone_pose_rotation(bone, own * Quaternion(Vector3.UP, twist * part[2]) * Quaternion(Vector3.RIGHT, how["lean"] * part[1] + breath * 0.008))
	for part: Array in [["neck", 0.45], ["head", 0.55]]:
		var bone := on.find_bone(part[0])
		var own := on.get_bone_rest(bone).basis.get_rotation_quaternion()
		var glance := sin(_time * 0.55 + _phase * 3.0) * 0.07
		on.set_bone_pose_rotation(bone, own * Quaternion(Vector3.UP, (float(how.get("turn", 0.0)) - twist + glance) * part[1]) * Quaternion(Vector3.RIGHT, float(how["look"]) * part[1]))
	for i in 2:
		var side: String = ["_L", "_R"][i]
		var way: float = [1.0, -1.0][i]
		var foot: Vector3 = how["feet"][i]
		var ankle := Vector3(foot.x * size, 0.099, foot.z * size - 0.03)
		var knees: float = how["knees"]
		var flat := on.get_bone_global_rest(on.find_bone("foot" + side)).basis
		_reach(on, "thigh" + side, "shin" + side, "foot" + side, ankle, Vector3(way * (0.12 + knees), 0.1, 1.0))
		_turn(on, "foot" + side, Basis(Vector3.UP, way * (0.12 + knees * 0.45)) * flat)
	var hands: Array = how["hands"]
	var moved := Vector3(0, breath * 0.006, 0) + sway * 0.8
	for i in 2:
		var side: String = ["_L", "_R"][i]
		var way: float = [1.0, -1.0][i]
		_reach(on, "upper_arm" + side, "forearm" + side, "hand" + side, ((hands[i] as Vector3) + moved) * size, Vector3(way * 0.8, -0.75, -0.55) if role != "batter" else Vector3(way * (0.35 if i == 0 else 1.0), -0.9, 0.25 if i == 0 else -0.5))
	match role:
		"batter", "deck":
			_hold_bat(on)
		"umpire", "coach":
			_palms(on, [Vector3(0.05, -0.85, 0.5), Vector3(-0.05, -0.85, 0.5)], [Vector3(0, -0.5, -0.85), Vector3(0, -0.5, -0.85)], 0.35)
		"pitcher":
			_palms(on, [Vector3(-0.25, 0.95, 0.10), Vector3(0.35, 0.90, 0.15)], [Vector3(-0.75, 0.0, -0.6), Vector3(0.7, 0.0, 0.5)], 0.9)
		"catcher":
			_palms(on, [Vector3(0.05, 0.95, 0.10), Vector3(0.1, -0.9, -0.2)], [Vector3(0, -0.1, 1), Vector3(0.9, 0.0, 0.0)], 1.1)
		_:
			_palms(on, [Vector3(-0.05, -0.55, 0.85), Vector3(0.05, -0.55, 0.85)], [Vector3(-0.35, 0.75, 0.6), Vector3(0.80, 0.15, 0.50)], 0.45)
	if glove:
		var hand := on.get_bone_global_pose(on.find_bone("hand_" + glove_side))
		var y := (_middle(on, "_" + glove_side) - hand.origin).normalized()
		var z := _palm_way(on, "_" + glove_side)
		z = (z - y * z.dot(y)).normalized()
		glove.transform = Transform3D(Basis(y.cross(z), y, z), hand.origin + y * 0.012 + z * 0.010)


func _middle(on: Skeleton3D, side: String) -> Vector3:
	return on.get_bone_global_pose(on.find_bone("middle_1" + side)).origin


## Out of the palm.
func _palm_way(on: Skeleton3D, side: String) -> Vector3:
	var hand := on.get_bone_global_pose(on.find_bone("hand" + side)).origin
	var index := on.get_bone_global_pose(on.find_bone("index_1" + side)).origin - hand
	var pinky := on.get_bone_global_pose(on.find_bone("pinky_1" + side)).origin - hand
	return (pinky.cross(index) if side == "_L" else index.cross(pinky)).normalized()


## Turns a bone in the skeleton's space.
func _turn(on: Skeleton3D, bone: String, to: Basis) -> void:
	var i := on.find_bone(bone)
	var above := on.get_bone_global_pose(on.get_bone_parent(i)).basis.orthonormalized()
	on.set_bone_pose_rotation(i, (above.inverse() * to.orthonormalized()).get_rotation_quaternion())


func _swing(on: Skeleton3D, bone: String, from: Vector3, to: Vector3) -> void:
	var own := on.get_bone_global_pose(on.find_bone(bone)).basis.orthonormalized()
	_turn(on, bone, Basis(Quaternion(from.normalized(), to.normalized())) * own)


## Bends a limb so that its end is at a place, with the joint in the middle towards `out`.
func _reach(on: Skeleton3D, upper: String, lower: String, end: String, to: Vector3, out: Vector3) -> void:
	var a := on.get_bone_global_pose(on.find_bone(upper)).origin
	var b := on.get_bone_global_pose(on.find_bone(lower)).origin
	var c := on.get_bone_global_pose(on.find_bone(end)).origin
	var one := a.distance_to(b)
	var two := b.distance_to(c)
	var far := clampf(a.distance_to(to), absf(one - two) + 0.02, (one + two) * 0.995)
	var way := (to - a).normalized()
	var aside := (out - way * out.dot(way)).normalized()
	var share := (one * one - two * two + far * far) / (2.0 * far)
	var joint := a + way * share + aside * sqrt(maxf(one * one - share * share, 0.0))
	_swing(on, upper, b - a, joint - a)
	b = on.get_bone_global_pose(on.find_bone(lower)).origin
	c = on.get_bone_global_pose(on.find_bone(end)).origin
	_swing(on, lower, c - b, a + way * far - b)


## Points both hands and closes the fingers this far.
func _palms(on: Skeleton3D, fingers: Array[Vector3], palms: Array[Vector3], shut: float) -> void:
	for i in 2:
		_aim_hand(on, ["_L", "_R"][i], fingers[i], palms[i])
		_close(on, ["_L", "_R"][i], shut if not (glove and glove_side == ["L", "R"][i]) else 0.5)


func _aim_hand(on: Skeleton3D, side: String, fingers: Vector3, palm: Vector3) -> void:
	var bone := on.find_bone("hand" + side)
	var pose := on.get_bone_global_pose(bone)
	var y := (_middle(on, side) - pose.origin).normalized()
	var z := _palm_way(on, side)
	z = (z - y * z.dot(y)).normalized()
	var ty := fingers.normalized()
	var tz := (palm - ty * palm.dot(ty)).normalized()
	_turn(on, "hand" + side, Basis(ty.cross(tz), ty, tz) * Basis(y.cross(z), y, z).inverse() * pose.basis.orthonormalized())


func _close(on: Skeleton3D, side: String, shut: float) -> void:
	if glove and side == "_" + glove_side:
		# These fingers are inside the leather.
		for finger: String in ["index", "middle", "ring", "pinky", "thumb"]:
			on.set_bone_pose_scale(on.find_bone(finger + "_1" + side), Vector3.ONE * 0.05)
		return
	for finger: String in ["index", "middle", "ring", "pinky"]:
		for part in 3:
			var name := "%s_%d%s" % [finger, part + 1, side]
			var bone := on.find_bone(name)
			on.set_bone_pose_rotation(bone, on.get_bone_rest(bone).basis.get_rotation_quaternion())
			var pose := on.get_bone_global_pose(bone)
			var ahead := pose.basis.y.normalized()
			var axis := ahead.cross(_palm_way(on, side)).normalized()
			_turn(on, name, Basis(axis, shut * [0.75, 1.0, 0.7][part]) * pose.basis.orthonormalized())


## The hands hold the bat: it goes through both fists.
func _hold_bat(on: Skeleton3D) -> void:
	var way := Vector3(-0.30, 0.86, -0.36 + sin(_time * 2.6 + _phase) * 0.05).normalized() if role == "batter" else Vector3(0.10 + sin(_time * 1.3) * 0.10, 0.95, 0.42).normalized()
	for i in 2:
		var side: String = ["_L", "_R"][i]
		var x: float = [1.0, -1.0][i]
		# Fingers lie across the handle, the palms from both sides of it.
		var toward := Vector3(-x * 0.75, 0.1, 0.35) if role == "batter" else Vector3(-x, 0.0, -0.2)
		var palm := (toward - way * toward.dot(way)).normalized()
		var fingers := palm.cross(way) * -x
		_aim_hand(on, side, (fingers + way * 0.25).normalized(), palm)
		_close(on, side, 1.30)
	# From the lower fist to the upper one.
	var low := _fist(on, "_L")
	var high := _fist(on, "_R")
	var along := (high - low).normalized() if high.distance_to(low) > 0.02 else way
	along = way.lerp(along, 0.25).normalized()
	bat.transform = Transform3D(Build.along(along), low - along * 0.075)


func _fist(on: Skeleton3D, side: String) -> Vector3:
	var hand := on.get_bone_global_pose(on.find_bone("hand" + side)).origin
	return hand.lerp(_middle(on, side), 0.86) + _palm_way(on, side) * 0.034
