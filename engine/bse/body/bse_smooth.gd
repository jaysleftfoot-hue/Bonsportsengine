class_name BseSmooth
extends RefCounted
## Follows both arms of one figure and tells how abruptly each part moved, seen from the chest.

## What is measured, and from where on a change from one picture to the next is seen as a jerk (degrees or millimetres).
const NAMES := {"hand turn": 12.0, "hand place": 25.0, "forearm turn": 8.0, "finger turn": 14.0}

var _skeleton: Skeleton3D
var _bones: Array[int] = []
var _chest := -1
var _was: Array = []
var _moved: Array = []
var _took := EVEN

## The picture that every change is counted for, in seconds.
const EVEN := 1.0 / 60.0


func _init(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton
	_chest = skeleton.find_bone("chest")
	for side: String in ["_L", "_R"]:
		for name: String in ["hand", "forearm", "middle_2"]:
			_bones.append(skeleton.find_bone(name + side))


## Only right while the skeleton is being posed. The worst of both arms for this picture. Empty for the first two.
## time is how long the picture took: what counts is how much the pace changes in a 60th of a second, so that a slow computer
## doesn't look like an abrupt arm. For even pictures at 60 a second that is just the change from one to the next.
func step(time := EVEN) -> Dictionary:
	if time <= 0.0:
		return {}
	var share := EVEN / time
	var over := EVEN / ((time + _took) * 0.5)
	_took = time
	var skeleton := _skeleton
	var chest := skeleton.get_bone_global_pose(_chest).orthonormalized().affine_inverse()
	var now: Array = []
	for index in _bones.size():
		var own := skeleton.get_bone_global_pose(_bones[index]).orthonormalized()
		# Fingers are seen from their hand.
		now.append(skeleton.get_bone_global_pose(_bones[index - 2]).orthonormalized().affine_inverse() * own if index % 3 == 2 else chest * own)
	var found := {}
	var moved: Array = []
	if not _was.is_empty():
		for index in now.size():
			var turn := ((now[index].basis as Basis) * (_was[index].basis as Basis).inverse()).get_rotation_quaternion()
			if turn.w < 0.0:
				turn = -turn
			moved.append([rad_to_deg(turn.get_angle()) * turn.get_axis() * share if turn.get_angle() > 0.0001 else Vector3.ZERO, (now[index].origin - _was[index].origin) * 1000.0 * share])
		if not _moved.is_empty():
			for index in now.size():
				var name: String = ["hand turn", "forearm turn", "finger turn"][index % 3]
				found[name] = maxf(found.get(name, 0.0), (moved[index][0] as Vector3).distance_to(_moved[index][0]) * over)
				if index % 3 == 0:
					found["hand place"] = maxf(found.get("hand place", 0.0), (moved[index][1] as Vector3).distance_to(_moved[index][1]) * over)
	_was = now
	_moved = moved
	return found
