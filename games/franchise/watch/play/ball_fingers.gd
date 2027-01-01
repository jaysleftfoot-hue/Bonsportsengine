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
const HOLD: Array = [[0.323, 0.511, -0.05, 0.36], [0.069, -0.204, 0.466, 0.691], [-0.117, -0.204, 0.876, 0.335], [-0.1, 0.781, 1.338, 0.732], [-0.12, 1.004, 1.338, 0.732]]
## The same hand as it comes to the ball and closes on it: there is room for the ball between the fingers and the thumb.
const OPEN: Array = [[0.106, 0.401, 0.256, 0.101], [0.222, -0.26, 0.507, 0.095], [-0.20, -0.26, 0.448, 0.209], [-0.1, 0.781, 1.338, 0.732], [-0.12, 1.004, 1.338, 0.732]]


## share 0 leaves the hand as it is. open 1 is the hand before it closes on the ball.
func hold(skeleton: Skeleton3D, i: int, share: float, open := 0.0) -> void:
	for finger: Dictionary in _fingers[i]:
		var row: Array = HOLD[finger["at"]]
		if open > 0.0:
			var wide: Array = OPEN[finger["at"]]
			row = [lerpf(row[0], wide[0], open), lerpf(row[1], wide[1], open), lerpf(row[2], wide[2], open), lerpf(row[3], wide[3], open)]
		var to_side := Quaternion(finger["aside"], row[0])
		for part in 3:
			var bone: int = finger["bones"][part]
			var turn := (to_side if part == 0 else Quaternion.IDENTITY) * Quaternion(finger["hinges"][part], row[part + 1]) * (finger["turns"][part] as Quaternion)
			skeleton.set_bone_pose_rotation(bone, turn if share >= 1.0 else skeleton.get_bone_pose_rotation(bone).slerp(turn, share))
