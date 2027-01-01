class_name GridironWearer
extends BseWearer
## Lays a player over his body like the others, and then turns the bones that only his clothes hang on: each sits in a joint and goes
## half as far as the limb below it, so that trousers bend round a knee in an arc and a pad stays on the kneecap. The same bones are
## in the clothes (FOLDS in tools/body/build_pads.py).

const HALF := {"knee_fold": "shin", "hip_fold": "thigh", "arm_fold": "upper_arm"}

## The bone, the one it follows, and how that one is turned when he stands as he was modelled.
var _halves: Array = []


## Gives a skeleton these bones. `rest` gets their rests too.
static func prepare(on: Skeleton3D, rest: Dictionary) -> void:
	for name: String in HALF:
		for side in SIDES:
			var like := on.find_bone(HALF[name] + side)
			var own := on.add_bone(name + side)
			on.set_bone_parent(own, on.get_bone_parent(like))
			on.set_bone_rest(own, on.get_bone_rest(like))
			on.reset_bone_pose(own)
			rest[name + side] = on.get_bone_rest(like)


func _init(on: Skeleton3D, scale := 1.0) -> void:
	super(on, scale)
	for name: String in HALF:
		for side in SIDES:
			_halves.append([on.find_bone(name + side), on.find_bone(HALF[name] + side), on.get_bone_rest(on.find_bone(HALF[name] + side)).basis.get_rotation_quaternion()])


func lay(p: PackedVector3Array, limp: bool, delta: float) -> void:
	super(p, limp, delta)
	for one: Array in _halves:
		skeleton.set_bone_pose_position(one[0], skeleton.get_bone_pose_position(one[1]))
		skeleton.set_bone_pose_rotation(one[0], (one[2] as Quaternion).slerp(skeleton.get_bone_pose_rotation(one[1]), 0.5))
