class_name LiveDunk
extends RefCounted
## What a dunk looks like: where the ball goes on the way up, and what his back, his hips and his legs do. Worked out from photos of
## real dunks and from the take-offs in the recordings. How high and how hard he goes is up to his ratings and the engine.
## Everything runs over `on`: 0 as he leaves the floor, 1 as the ball goes through the rim, and 2 when he has swung out after it.

## How long he needs from the slam until he has swung out, in seconds.
const AFTER := 0.45
## How far his face turns away from the rim in a reverse, in radians.
const AWAY := 1.7

## Where the ball is on the way up: when, and then ahead of him and out to the side of his dunking hand in metres. Then its height
## from the shoulder: metres, and shares of his arm.
const PATHS := {
	# Up past the ear and cocked beside his head with a long arm.
	"one": [[0.0, 0.39, 0.05, -0.30, 0.0], [0.28, 0.36, 0.13, 0.0, 0.05], [0.58, 0.24, 0.25, 0.0, 0.66], [0.82, 0.10, 0.23, 0.0, 0.93], [1.0, 0.24, 0.18, 0.0, 0.96]],
	# Further back and longer, then it comes down like an axe.
	"tomahawk": [[0.0, 0.39, 0.05, -0.30, 0.0], [0.22, 0.36, 0.15, 0.0, 0.05], [0.48, 0.20, 0.27, 0.0, 0.72], [0.80, 0.0, 0.23, 0.0, 0.97], [1.0, 0.24, 0.18, 0.0, 0.97]],
	# In front of his face and over his head with both hands.
	"two": [[0.0, 0.39, 0.0, -0.30, 0.0], [0.30, 0.36, 0.0, 0.02, 0.05], [0.60, 0.25, 0.0, 0.0, 0.70], [0.82, 0.12, 0.0, 0.0, 0.90], [1.0, 0.24, 0.0, 0.0, 0.94]],
	# Down past his hip, round beside him and over the top.
	"windmill": [[0.0, 0.39, 0.05, -0.30, 0.0], [0.18, 0.36, 0.22, -0.52, 0.0], [0.36, 0.14, 0.44, -0.52, 0.0], [0.53, 0.02, 0.62, -0.08, 0.0], [0.68, 0.04, 0.50, 0.0, 0.62], [0.84, 0.08, 0.26, 0.0, 0.94], [1.0, 0.24, 0.18, 0.0, 0.96]],
	# Straight up, while he turns his back on the rim.
	"reverse": [[0.0, 0.39, 0.05, -0.30, 0.0], [0.28, 0.36, 0.10, 0.0, 0.05], [0.60, 0.24, 0.18, 0.0, 0.70], [0.82, 0.10, 0.24, 0.0, 0.93], [1.0, 0.0, 0.30, 0.0, 0.95]],
}

## Hips bent forward, back bent forward, hips turned, back turned and to the side, in radians, for a right-handed man.
## He opens up like a bow on the way up and snaps shut over the rim.
const BODY := {
	1: [[0.0, 0.14, 0.12, 0.0, 0.0, 0.0], [0.35, 0.0, -0.06, -0.24, -0.34, 0.02], [0.76, -0.12, -0.26, -0.34, -0.60, 0.04], [1.0, 0.04, 0.14, 0.30, 0.50, 0.08], [1.25, 0.10, 0.26, 0.44, 0.64, 0.10], [1.6, 0.04, 0.12, 0.30, 0.44, 0.06], [2.0, 0.02, 0.04, 0.10, 0.20, 0.0]],
	2: [[0.0, 0.18, 0.16, 0.0, 0.0, 0.0], [0.35, 0.0, -0.06, 0.0, 0.0, 0.0], [0.76, -0.14, -0.30, 0.0, 0.0, 0.0], [1.0, 0.08, 0.20, 0.0, 0.0, 0.0], [1.25, 0.14, 0.34, 0.0, 0.0, 0.0], [1.6, 0.04, 0.14, 0.0, 0.0, 0.0], [2.0, 0.02, 0.04, 0.0, 0.0, 0.0]],
}

## Where an ankle is under the hips: ahead and how far it is pulled up, both in legs, and how far the toes point down.
## The knee that goes up first, the leg he jumped off, and each leg when he jumped off both.
const KNEE := [[0.0, 0.10, 0.14, 0.3], [0.22, 0.24, 0.42, 0.45], [0.60, 0.12, 0.40, 0.6], [1.0, -0.04, 0.28, 0.7], [1.3, 0.14, 0.24, 0.6], [2.0, 0.10, 0.08, 0.45]]
const PUSHES := [[0.0, -0.20, 0.0, 0.85], [0.25, -0.26, 0.02, 0.95], [0.62, -0.34, 0.16, 0.95], [1.0, -0.26, 0.24, 0.9], [1.3, 0.02, 0.18, 0.7], [2.0, -0.02, 0.05, 0.45]]
const BOTH := [[0.0, 0.0, 0.0, 0.85], [0.22, -0.08, 0.02, 0.95], [0.62, -0.34, 0.28, 0.95], [1.0, -0.12, 0.34, 0.8], [1.3, 0.18, 0.28, 0.6], [2.0, 0.08, 0.07, 0.45]]


## The values of a table at a moment, with a smooth line through them.
static func _at(rows: Array, on: float) -> PackedFloat32Array:
	var last := rows.size() - 1
	var out := PackedFloat32Array()
	var i := 0
	while i < last - 1 and on > float(rows[i + 1][0]):
		i += 1
	var from: Array = rows[i]
	var to: Array = rows[i + 1]
	var before: Array = rows[maxi(i - 1, 0)]
	var after: Array = rows[mini(i + 2, last)]
	var long: float = to[0] - from[0]
	var share := clampf((on - from[0]) / long, 0.0, 1.0)
	for k in range(1, from.size()):
		var leaves: float = (to[k] - before[k]) / maxf(to[0] - before[0], 0.001) * long
		var comes: float = (after[k] - from[k]) / maxf(after[0] - from[0], 0.001) * long
		var a := share * share
		var b := a * share
		out.append((2.0 * b - 3.0 * a + 1.0) * from[k] + (b - 2.0 * a + share) * leaves + (3.0 * a - 2.0 * b) * to[k] + (b - a) * comes)
	return out


## Where he wants the ball on the way up, in the world.
static func ball_place(man: LiveMan, style: String, on: float) -> Vector3:
	var at := _at(PATHS[style], on)
	var high := man.shoulder(0).y - man.high + at[2] + man.arm * at[3]
	return man.from_him(at[0], at[1] * (1.0 if man.ball_hand == 1 else -1.0), high)


## His free arm keeps the balance: it leaves the ball, opens to the side, and flies out behind him with the slam.
static func free_hand(man: LiveMan, on: float) -> Vector3:
	var out := -1.0 if man.ball_hand == 1 else 1.0
	var opens := smoothstep(0.15, 0.60, on)
	var flies := smoothstep(0.95, 1.30, on)
	return man.from_him(lerpf(lerpf(0.34, 0.26, opens), -0.10, flies), out * lerpf(lerpf(0.16, 0.46, opens), 0.60, flies), man.tall * lerpf(lerpf(0.70, 0.76, opens), 0.66, flies))


## With both hands or in a reverse he doesn't twist.
static func body(feet: int, square: bool, on: float) -> PackedFloat32Array:
	return _at(BODY[2 if square else feet], on)


## One leg: ahead, pulled up, and the toes. `first` is the leg whose knee goes up.
static func leg(feet: int, first: bool, on: float) -> PackedFloat32Array:
	return _at(BOTH if feet == 2 else (KNEE if first else PUSHES), on)
