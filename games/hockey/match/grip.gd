class_name Grip
extends RefCounted
## Where a skater's hands are on his stick and what the other arm does when he has only one of them on it, taken from
## pictures of real players with the puck. With the puck beside him on his forehand the top hand is beside his hip. The
## further it is round in front of him, the further that hand is out in front too, so that the lower one still gets to the
## shaft without his arm going through himself.

## The top hand from its shoulder with the puck on his forehand and with it in front of him or on his backhand: out to the
## side, down and in front, in metres.
const BESIDE := Vector3(0.12, 0.48, 0.10)
const BEFORE := Vector3(-0.06, 0.40, 0.33)
## Where his blade is for the one and for the other: metres from the middle of him towards the side of his top hand.
const FOREHAND := -0.75
const IN_FRONT := -0.10
## The closest together his fists get, for a puck he only just reaches with both, in metres.
const CLOSEST := 0.17
## A free arm from its shoulder: out to the side, down and in front, how far it swings for each metre between his feet and at most.
const FREE := Vector3(0.20, 0.43, 0.05)
const SWINGS := 0.30
const MOST_SWING := 0.14


## Where his top hand is at ease with the blade there. `aside` points out on the side of that hand.
static func at_ease(hips: Vector3, blade: Vector3, aside: Vector3) -> Vector3:
	return BESIDE.lerp(BEFORE, smoothstep(FOREHAND, IN_FRONT, (blade - hips).dot(aside)))


## Where the wrist of the arm that has let go belongs: hanging a little bent beside his hip, going with his stride.
static func free_wrist(skeleton: Skeleton3D, footing: SkaterFigure.Footing, limb: PackedInt32Array) -> Vector3:
	var level := (footing._front(skeleton) * Vector3(1, 0, 1)).normalized()
	var shoulder := skeleton.get_bone_global_pose(limb[0]).origin
	var step := skeleton.get_bone_global_pose(footing.legs[0][2]).origin - skeleton.get_bone_global_pose(footing.legs[1][2]).origin
	var swing := clampf(step.dot(level) * SWINGS, -MOST_SWING, MOST_SWING)
	return shoulder + _aside(skeleton, footing, level, shoulder) * FREE.x + Vector3.DOWN * (FREE.y - maxf(-swing, 0.0) * 0.5) + level * (FREE.z - swing)


## Turns the elbow and the hand of that arm the way they hang by themselves: the elbow back and a little out, the hand in line
## with the forearm and the thumb in front.
static func ease_arm(skeleton: Skeleton3D, footing: SkaterFigure.Footing, limb: PackedInt32Array, share: float) -> void:
	var level := (footing._front(skeleton) * Vector3(1, 0, 1)).normalized()
	var shoulder := skeleton.get_bone_global_pose(limb[0]).origin
	var aside := _aside(skeleton, footing, level, shoulder)
	var wrist := skeleton.get_bone_global_pose(limb[2]).origin
	footing._swing_elbow(skeleton, limb, (shoulder + wrist) * 0.5 - level * 0.25 + aside * 0.12, share)
	var hand := skeleton.get_bone_global_pose(limb[2])
	var elbow := skeleton.get_bone_global_pose(limb[1]).origin
	var fore := elbow.direction_to(hand.origin)
	var thumb := level * 0.9 - aside * 0.4 + Vector3.UP * 0.2
	thumb = (thumb - fore * thumb.dot(fore)).normalized()
	var easy := Basis(fore.cross(thumb), fore, thumb)
	hand.basis = Basis(hand.basis.get_rotation_quaternion().slerp(easy.get_rotation_quaternion(), share))
	skeleton.set_bone_global_pose(limb[2], hand)


static func _aside(skeleton: Skeleton3D, footing: SkaterFigure.Footing, level: Vector3, shoulder: Vector3) -> Vector3:
	var aside := Vector3.UP.cross(level)
	return aside * signf(aside.dot(shoulder - skeleton.get_bone_global_pose(footing._chest).origin))
