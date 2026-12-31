class_name FootballStance
extends SkeletonModifier3D
## Puts a figure in a football stance on top of whatever it is doing, so that it keeps breathing. Hips and feet are placed first,
## then hands, and the elbows and knees follow with their real lengths. Places are for a model of 1.93 m, in the figure's space.

## hips: moved by. lean: trunk forward. twist: trunk to the left. feet and hands: left, right. knees: how far they point out.
const STANCES := {
	"three": {"hips": Vector3(0, -0.51, -0.20), "lean": 1.56, "feet": [Vector3(0.23, 0, 0.02), Vector3(-0.25, 0, -0.22)], "hands": [Vector3(0.27, 0.50, 0.20), Vector3(-0.14, 0.13, 0.42)], "knees": 0.16, "look": -1.05},
	"center": {"hips": Vector3(0, -0.47, -0.28), "lean": 1.50, "feet": [Vector3(0.30, 0, -0.02), Vector3(-0.30, 0, -0.05)], "hands": [Vector3(0.28, 0.50, 0.14), Vector3(-0.02, 0.21, 0.47)], "knees": 0.28, "look": -1.05},
	"two": {"hips": Vector3(0, -0.27, -0.24), "lean": 0.86, "feet": [Vector3(0.29, 0, 0.05), Vector3(-0.29, 0, -0.14)], "hands": [Vector3(0.23, 0.70, 0.26), Vector3(-0.23, 0.70, 0.22)], "knees": 0.24, "look": -0.66},
	"quarterback": {"hips": Vector3(0, -0.09, -0.06), "lean": 0.24, "feet": [Vector3(0.20, 0, 0.06), Vector3(-0.21, 0, -0.06)], "hands": [Vector3(0.095, 1.06, 0.40), Vector3(-0.095, 1.05, 0.40)], "knees": 0.2, "look": -0.14},
	"back": {"hips": Vector3(0, -0.21, -0.17), "lean": 0.60, "feet": [Vector3(0.24, 0, 0.03), Vector3(-0.24, 0, -0.03)], "hands": [Vector3(0.25, 0.74, 0.21), Vector3(-0.25, 0.74, 0.17)], "knees": 0.25, "look": -0.44},
	"wide": {"hips": Vector3(0, -0.13, 0.02), "lean": 0.46, "feet": [Vector3(0.10, 0, 0.27), Vector3(-0.12, 0, -0.27)], "hands": [Vector3(0.26, 0.87, 0.30), Vector3(-0.26, 0.88, 0.22)], "knees": 0.08, "look": -0.34},
	"backer": {"hips": Vector3(0, -0.20, -0.14), "lean": 0.55, "feet": [Vector3(0.28, 0, 0.04), Vector3(-0.28, 0, -0.04)], "hands": [Vector3(0.27, 0.84, 0.42), Vector3(-0.27, 0.85, 0.40)], "knees": 0.28, "look": -0.42},
	"cover": {"hips": Vector3(0, -0.17, -0.12), "lean": 0.48, "feet": [Vector3(0.19, 0, 0.12), Vector3(-0.19, 0, -0.12)], "hands": [Vector3(0.25, 0.92, 0.33), Vector3(-0.25, 0.92, 0.29)], "knees": 0.18, "look": -0.36},
	"judge": {"hips": Vector3(0, -0.03, 0), "lean": 0.06, "feet": [Vector3(0.16, 0, 0.02), Vector3(-0.16, 0, -0.02)], "hands": [Vector3(0.29, 0.87, 0.06), Vector3(-0.29, 0.87, 0.06)], "knees": 0.12, "look": -0.03},
}

var role := "field"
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
		_reach(on, "upper_arm" + side, "forearm" + side, "hand" + side, ((hands[i] as Vector3) + moved) * size, Vector3(way * 0.8, -0.75, -0.55))
	match role:
		"three":
			_palms(on, [Vector3(0.1, -0.5, 0.85), Vector3(0.0, -0.93, 0.36)], [Vector3(-0.5, -0.8, 0), Vector3(0, -0.36, -0.93)], [0.9, 0.25])
		"center":
			_palms(on, [Vector3(0.1, -0.5, 0.85), Vector3(0.10, -0.30, 0.95)], [Vector3(-0.5, -0.8, 0), Vector3(0.15, -0.95, -0.28)], [0.9, 0.45])
		"two", "back":
			_palms(on, [Vector3(0.05, -0.75, 0.65), Vector3(-0.05, -0.75, 0.65)], [Vector3(-0.1, -0.65, -0.75), Vector3(0.1, -0.65, -0.75)], [0.35, 0.35])
		"quarterback":
			_palms(on, [Vector3(-0.05, 0.35, 0.93), Vector3(0.05, 0.35, 0.93)], [Vector3(-0.75, 0.6, -0.1), Vector3(0.75, 0.6, -0.1)], [0.3, 0.3])
		"judge", "wide":
			_palms(on, [Vector3(0, -0.98, 0.18), Vector3(0, -0.98, 0.18)], [Vector3(-1, 0, 0), Vector3(1, 0, 0)], [0.5, 0.5])
		_:
			_palms(on, [Vector3(-0.05, 0.1, 0.95), Vector3(0.05, 0.1, 0.95)], [Vector3(-0.75, -0.55, 0.1), Vector3(0.75, -0.55, 0.1)], [0.45, 0.45])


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
func _palms(on: Skeleton3D, fingers: Array[Vector3], palms: Array[Vector3], shut: Array[float]) -> void:
	for i in 2:
		_aim_hand(on, ["_L", "_R"][i], fingers[i], palms[i])
		_close(on, ["_L", "_R"][i], shut[i])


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
	for finger: String in ["index", "middle", "ring", "pinky"]:
		for part in 3:
			var name := "%s_%d%s" % [finger, part + 1, side]
			var bone := on.find_bone(name)
			on.set_bone_pose_rotation(bone, on.get_bone_rest(bone).basis.get_rotation_quaternion())
			var pose := on.get_bone_global_pose(bone)
			var ahead := pose.basis.y.normalized()
			var axis := ahead.cross(_palm_way(on, side)).normalized()
			_turn(on, name, Basis(axis, shut * [0.75, 1.0, 0.7][part]) * pose.basis.orthonormalized())

