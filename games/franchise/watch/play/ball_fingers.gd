class_name BallFingers
extends BseFingers
## Hands that also hold a small ball the way it is thrown: first and second finger on top of it, the thumb under it, the third
## finger folded against its side and the last one into the hand, with air between the ball and the palm.

## Where the middle of the ball is in the hand: along the fingers and out of the palm, in meters from the wrist, and to the side of
## the thumb. Found together with the joints by tests/bake_ball.gd.
const ALONG := 0.158
const OUT := 0.052
const ASIDE := 0.013
## To the side, then the three joints, for thumb, index, middle, ring and pinky.
const HOLD: Array = [[0.344, 0.461, -0.05, 0.336], [0.05, -0.111, 0.412, 0.627], [0.0, -0.186, 0.824, 0.418], [-0.1, 0.781, 1.338, 0.732], [-0.12, 1.004, 1.338, 0.732]]


## share 0 leaves the hand as it is.
func hold(skeleton: Skeleton3D, i: int, share: float, how: Array = HOLD) -> void:
	for finger: Dictionary in _fingers[i]:
		var row: Array = how[finger["at"]]
		var to_side := Quaternion(finger["aside"], row[0])
		for part in 3:
			var bone: int = finger["bones"][part]
			var turn := (to_side if part == 0 else Quaternion.IDENTITY) * Quaternion(finger["hinges"][part], row[part + 1]) * (finger["turns"][part] as Quaternion)
			skeleton.set_bone_pose_rotation(bone, turn if share >= 1.0 else skeleton.get_bone_pose_rotation(bone).slerp(turn, share))
