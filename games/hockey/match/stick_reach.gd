class_name StickReach
extends RefCounted
## Bending down for a stick that lies on the ice, and coming up with it: his knees and his back go first, as far as it
## takes, and only then does his arm bring the hand to the end of the shaft. SkaterFigure.Footing runs it before TrueArms,
## which keeps the elbow and the wrist right.

## The furthest his back bends for it, in radians, how much of that for each metre his hand is short of it, and how far
## his hips come down, in metres.
const BENDS := 1.0
const FOR_EACH := 1.7
const MOST_DOWN := 0.42
## An arm reaches this much of its length.
const REACH := 0.95
## How fast his hips go down for it at most, in metres a second.
const GOES_DOWN := 1.8

## Where the end of the shaft is and which way it goes from there, on him, and how far down to it he is, from 0 to 1.
var at := Vector3.ZERO
var along := Vector3.FORWARD
var share := 0.0
var _low := 0.0


func run(skeleton: Skeleton3D, footing: SkaterFigure.Footing, delta: float) -> void:
	if share <= 0.0 and _low <= 0.0:
		return
	var eased := smoothstep(0.0, 1.0, share)
	var arm := footing._top_arm
	var long := (skeleton.get_bone_rest(arm[1]).origin.length() + skeleton.get_bone_rest(arm[2]).origin.length()) * REACH
	var grip := at + Vector3.UP * 0.03
	var wrist := grip + Vector3.UP * SkaterFigure.Footing.FIST * 0.8
	var short := maxf(skeleton.get_bone_global_pose(arm[0]).origin.distance_to(wrist) - long, 0.0)
	# His back, half in the small of it and half in the chest, towards the stick.
	var hips := skeleton.get_bone_global_pose(footing._spine).origin
	var way := wrist - hips
	way.y = 0.0
	if way.length_squared() > 0.001:
		var by := minf(short * FOR_EACH, BENDS) * eased * 0.5
		for bone: int in [footing._spine, footing._chest]:
			var pose := skeleton.get_bone_global_pose(bone)
			pose.basis = Basis(Vector3.UP.cross(way).normalized(), by) * pose.basis
			skeleton.set_bone_global_pose(bone, pose)
	# And his knees for the rest, with his skates where they are.
	var shoulder := skeleton.get_bone_global_pose(arm[0]).origin
	var flat := Vector2(wrist.x - shoulder.x, wrist.z - shoulder.z).length()
	var high := sqrt(maxf(long * long - flat * flat, 0.0))
	var down := clampf(shoulder.y - wrist.y - high, 0.0, MOST_DOWN) * eased
	_low = move_toward(_low, 0.0 if footing.is_down else down, GOES_DOWN * delta)
	if _low > 0.001:
		var feet: Array[Transform3D] = []
		for leg in footing.legs:
			feet.append(skeleton.get_bone_global_pose(leg[2]))
		var pelvis := skeleton.get_bone_global_pose(footing._pelvis)
		pelvis.origin.y -= _low
		skeleton.set_bone_global_pose(footing._pelvis, pelvis)
		for i in 2:
			var foot := skeleton.get_bone_global_pose(footing.legs[i][2])
			footing.move_end(skeleton, footing.legs[i], foot, feet[i].origin - foot.origin)
			skeleton.set_bone_global_pose(footing.legs[i][2], Transform3D(feet[i].basis, skeleton.get_bone_global_pose(footing.legs[i][2]).origin))
	# The fist closes round the shaft the way it holds one, with the arm coming down to it from above.
	var hand := skeleton.get_bone_global_pose(arm[2])
	shoulder = skeleton.get_bone_global_pose(arm[0]).origin
	var shaft := (hand.basis.orthonormalized().inverse() * skeleton.get_bone_global_pose(footing._stick).basis.orthonormalized().y).normalized()
	var comes := shoulder.direction_to(wrist).slide(along)
	if comes.length_squared() < 0.01:
		comes = Vector3.DOWN.slide(along)
	var turned := SkaterFigure.Footing._frame(along, comes) * SkaterFigure.Footing._frame(shaft, Vector3.UP).inverse()
	hand.basis = Basis(hand.basis.orthonormalized().get_rotation_quaternion().slerp(turned.get_rotation_quaternion(), eased))
	var to := hand.origin.lerp(grip - turned.y * SkaterFigure.Footing.FIST, eased)
	footing.move_end(skeleton, arm, hand, to - hand.origin)
