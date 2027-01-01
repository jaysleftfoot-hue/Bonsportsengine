class_name LiveDunk
extends RefCounted
## What a dunk looks like. His hips, back, legs and free arm are recorded: running leaps, jumps off both feet and jumps from a stand
## (LiveMotion.jump). Nobody recorded a dunk for the free collections, so what makes one of it is set here by hand, after photos of real
## ones: where the ball goes on the way up, and how his back loads and snaps shut. How high and how hard he goes is up to his ratings
## and the engine.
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
	# Both arms far back over his head, and the ball comes down from there.
	"back": [[0.0, 0.39, 0.0, -0.30, 0.0], [0.28, 0.35, 0.0, 0.02, 0.10], [0.54, 0.20, 0.0, 0.0, 0.84], [0.80, -0.08, 0.0, 0.0, 0.97], [1.0, 0.24, 0.0, 0.0, 0.94]],
	# Down past his hip, round beside him and over the top.
	"windmill": [[0.0, 0.39, 0.05, -0.30, 0.0], [0.18, 0.36, 0.22, -0.52, 0.0], [0.36, 0.14, 0.44, -0.52, 0.0], [0.53, 0.02, 0.62, -0.08, 0.0], [0.68, 0.04, 0.50, 0.0, 0.62], [0.84, 0.08, 0.26, 0.0, 0.94], [1.0, 0.24, 0.18, 0.0, 0.96]],
	# Straight up, while he turns his back on the rim.
	"reverse": [[0.0, 0.39, 0.05, -0.30, 0.0], [0.28, 0.36, 0.10, 0.0, 0.05], [0.60, 0.24, 0.18, 0.0, 0.70], [0.82, 0.10, 0.24, 0.0, 0.93], [1.0, 0.0, 0.30, 0.0, 0.95]],
}

## What the slam adds to the recorded jump: hips bent forward, back bent forward, hips turned, back turned and to the side, in radians,
## for a right-handed man. He opens up like a bow on the way up and snaps shut over the rim.
const ONE_HAND := [[0.0, 0.0, 0.0, 0.0, 0.0, 0.0], [0.35, 0.0, -0.04, -0.10, -0.15, 0.0], [0.76, -0.06, -0.20, -0.18, -0.42, 0.03], [1.0, 0.04, 0.14, 0.20, 0.40, 0.06], [1.25, 0.08, 0.24, 0.28, 0.45, 0.06], [1.6, 0.04, 0.12, 0.15, 0.25, 0.03], [2.0, 0.0, 0.0, 0.0, 0.0, 0.0]]
const SQUARE := [[0.0, 0.0, 0.0], [0.35, 0.0, -0.05], [0.76, -0.08, -0.24], [1.0, 0.06, 0.20], [1.25, 0.10, 0.30], [1.6, 0.04, 0.12], [2.0, 0.0, 0.0]]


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


## His free arm keeps the balance as recorded, once it has left the ball.
static func free_hand(man: LiveMan, on: float) -> Vector3:
	var i := 1 - man.ball_hand
	var out := 1.0 if i == 0 else -1.0
	var off: int = man.plan.get("off", i)
	var rows := LiveMotion.jump(man.leap_kind(), man.leap_take(), maxf(man.leap_on(), 0.0))
	var from := LiveMotion.LAST_HAND if i == off else LiveMotion.FIRST_HAND
	var told := Vector3(rows[from] * out, rows[from + 1], rows[from + 2])
	return man.from_him(0.34, -0.16 * out, man.tall * 0.70).lerp(man.from_chest(told, man.face), smoothstep(0.05, 0.50, on))


## The body in the air, in the order of a shot (see LiveMotion.shot). off is the foot he jumped off, and with both hands or in a
## reverse he doesn't twist.
static func body(rows: PackedFloat32Array, off: int, hand: int, square: bool, on: float) -> PackedFloat32Array:
	var out := rows.slice(0, 6)
	var adds := _at(SQUARE if square else ONE_HAND, on)
	for k in 3:
		# Recorded as if he jumped off his left foot.
		out[3 + k] *= 1.0 if off == 0 else -1.0
	for k in adds.size():
		out[1 + k] += adds[k] * (1.0 if k < 2 or hand == 1 else -1.0)
	# No back bends further than that.
	out[2] = clampf(out[2], -0.50, 0.60)
	out[4] = clampf(out[4], -0.75, 0.75)
	return out
