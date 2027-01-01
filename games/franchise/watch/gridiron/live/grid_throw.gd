class_name GridThrow
extends RefCounted
## Made by tools/football_live.mjs from prototypes/ball_sports/football/throw_motion.gd. Change that one, not this.
## How a passer's arms, hips and shoulders go through a throw: measured from five recorded throws and drawn here at a full throw's reach.
##
## The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217.
## Football: 33_01 (at 556 and 1952), 143_22 (at 604 and 866), 79_91 (at 247). They were soft throws, so how far hips and shoulders
## turn and how high the arm comes over lean towards the hard ones: 79_91 and the baseball pitch 124_01.
## What they all do: hands part and the ball goes back; the hips open first, the shoulders follow about a tenth of a second later;
## the elbow comes forward ahead of the hand with the forearm laid back; then the forearm whips over, and the arm goes down across to
## the other hip.
## How he is loaded, about 0.2 to 0.3 seconds before, is set by hand for a hard throw: the elbow back and nearly as high as the shoulder,
## the front arm bent with the hand up before his face.

## Seconds from the moment the ball leaves. Directions are ahead (to his man), up, and out (away from the middle of him).
const TIMES: Array[float] = [-0.48, -0.33, -0.18, -0.12, -0.06, -0.02, 0.00, 0.04, 0.08, 0.14, 0.22, 0.32]
const ELBOW: Array[Vector3] = [
	Vector3(-0.05, -0.28, 0.10), Vector3(-0.23, -0.13, 0.13), Vector3(-0.27, -0.05, 0.11), Vector3(-0.21, 0.00, 0.21),
	Vector3(-0.02, 0.03, 0.30), Vector3(0.12, 0.07, 0.27), Vector3(0.18, 0.09, 0.23), Vector3(0.23, 0.08, 0.17),
	Vector3(0.26, 0.02, 0.13), Vector3(0.23, -0.14, 0.06), Vector3(0.14, -0.25, 0.00), Vector3(0.08, -0.28, 0.02)]
const FOREARM: Array[Vector3] = [
	Vector3(0.14, 0.20, 0.02), Vector3(0.05, 0.22, 0.06), Vector3(0.05, 0.24, 0.05), Vector3(-0.05, 0.25, 0.00),
	Vector3(-0.19, 0.17, 0.02), Vector3(-0.10, 0.24, 0.02), Vector3(0.05, 0.25, 0.03), Vector3(0.20, 0.15, 0.00),
	Vector3(0.21, -0.08, -0.06), Vector3(0.13, -0.18, -0.12), Vector3(0.07, -0.18, -0.17), Vector3(0.12, -0.12, -0.18)]
## The other hand from its own shoulder, in lengths of his arm: out to his man, then pulled in to the chest.
const OTHER: Array[Vector3] = [
	Vector3(0.40, -0.30, -0.25), Vector3(0.50, 0.08, -0.22), Vector3(0.56, 0.12, -0.16), Vector3(0.52, -0.05, -0.14),
	Vector3(0.43, -0.32, -0.12), Vector3(0.36, -0.48, -0.10), Vector3(0.32, -0.50, -0.08), Vector3(0.26, -0.52, -0.04),
	Vector3(0.22, -0.54, 0.00), Vector3(0.18, -0.58, 0.02), Vector3(0.16, -0.62, 0.02), Vector3(0.18, -0.64, 0.02)]
## How far his trunk leans, in radians: to his man, and to the side of his front arm. Back over the rear leg, then over the front one.
const TRUNK: Array[Vector2] = [
	Vector2(0.00, 0.00), Vector2(-0.14, 0.00), Vector2(-0.21, 0.03), Vector2(-0.14, 0.09), Vector2(0.00, 0.17), Vector2(0.12, 0.21),
	Vector2(0.19, 0.22), Vector2(0.28, 0.22), Vector2(0.36, 0.20), Vector2(0.43, 0.15), Vector2(0.40, 0.09), Vector2(0.24, 0.04)]
## How far his hips and his shoulders are turned side on, in degrees: 90 has the front shoulder at his man, 0 is square to him.
const HIPS: Array[float] = [72.0, 72.0, 54.0, 36.0, 17.0, 7.0, 3.0, -3.0, -9.0, -18.0, -27.0, -28.0]
const SHOULDERS: Array[float] = [78.0, 94.0, 97.0, 80.0, 52.0, 24.0, 10.0, -10.0, -25.0, -41.0, -52.0, -52.0]


## Everything at that moment: elbow and forearm as directions, the other hand, hips and shoulders in radians.
static func at(t: float) -> Dictionary:
	var last := TIMES.size() - 1
	var i := 0
	while i < last - 1 and t > TIMES[i + 1]:
		i += 1
	var share := clampf((t - TIMES[i]) / (TIMES[i + 1] - TIMES[i]), 0.0, 1.0)
	return {"elbow": _curve(ELBOW, i, share).normalized(), "forearm": _curve(FOREARM, i, share).normalized(), "other": _curve(OTHER, i, share), "trunk": TRUNK[i].lerp(TRUNK[i + 1], share),
		"hips": deg_to_rad(lerpf(HIPS[i], HIPS[i + 1], share)), "shoulders": deg_to_rad(lerpf(SHOULDERS[i], SHOULDERS[i + 1], share))}


static func _curve(list: Array[Vector3], i: int, share: float) -> Vector3:
	var last := list.size() - 1
	var before := maxi(i - 1, 0)
	var after := mini(i + 2, last)
	return list[i].cubic_interpolate_in_time(list[i + 1], list[before], list[after], share, TIMES[i + 1] - TIMES[i],
		TIMES[before] - TIMES[i] if before < i else -0.1, TIMES[after] - TIMES[i] if after > i + 1 else TIMES[i + 1] - TIMES[i] + 0.1)
