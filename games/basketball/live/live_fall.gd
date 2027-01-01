class_name LiveFall
extends RefCounted
## What a body does that goes down, lies there and gets up: the hips, the back, the feet and the hands at a few moments, with
## everything in between worked out. LiveMan says how far he is (its `fall`: up to 1 down, up to 2 on the floor, up to 3 up again).
## All places are in metres for a man of 1.95 m, seen from the middle of his body on the floor: out to his own side, up, and ahead.
## ROLL is how far he tips over to his left, in radians below 0, and SHIFT how far his feet go to the other side.

enum {AT, UP, AHEAD, PITCH, BACK, NECK, L_AHEAD, L_UP, L_TIP, R_AHEAD, R_UP, R_TIP, WIDE, L_HAND, R_HAND = 16, ROLL = 19, SHIFT, SIZE}

## Onto his seat, over onto his back when it was hard, up to sit, over his feet with one hand behind him, and up.
## how far, hips up, hips ahead, lean, back, neck, left foot (ahead, up, tip), right foot, how wide, left hand (out, up, ahead), right hand
const BACKWARD := [
	[0.00, 0.93, 0.00, 0.02, 0.10, 0.00, 0.06, 0.00, 0.00, -0.06, 0.00, 0.00, 0.15, 0.34, 0.95, 0.20, 0.34, 0.95, 0.20, 0.00, 0.00],
	[0.42, 0.66, -0.02, 0.00, 0.42, -0.10, 0.34, 0.00, -0.15, 0.20, 0.00, 0.00, 0.17, 0.52, 0.80, 0.10, 0.52, 0.72, 0.02, 0.00, 0.00],
	[0.76, 0.28, -0.05, -0.25, 0.55, 0.05, 0.62, 0.02, -0.35, 0.50, 0.00, -0.15, 0.19, 0.50, 0.26, -0.42, 0.50, 0.20, -0.46, 0.00, 0.00],
	[1.00, 0.130, -0.05, -0.80, 0.62, 0.35, 0.74, 0.07, -0.35, 0.62, 0.03, -0.25, 0.20, 0.54, 0.030, -0.50, 0.54, 0.030, -0.54, 0.00, 0.00],
	[1.30, 0.120, -0.05, -1.24, 0.42, 0.60, 0.76, 0.16, -0.25, 0.60, 0.06, -0.10, 0.20, 0.56, 0.030, -0.06, 0.56, 0.030, -0.12, 0.00, 0.00],
	[1.75, 0.120, -0.05, -0.90, 0.62, 0.35, 0.68, 0.00, -0.05, 0.52, 0.00, 0.00, 0.19, 0.56, 0.030, -0.10, 0.56, 0.030, -0.16, 0.00, 0.00],
	[2.05, 0.125, -0.03, -0.25, 0.62, 0.00, 0.58, 0.00, 0.00, 0.40, 0.00, 0.00, 0.18, 0.44, 0.030, -0.50, 0.44, 0.030, -0.50, 0.00, 0.00],
	[2.35, 0.28, 0.00, 0.22, 0.66, -0.25, 0.44, 0.00, 0.00, 0.22, 0.00, 0.10, 0.17, 0.26, 0.52, 0.44, 0.48, 0.030, -0.34, 0.00, 0.00],
	[2.58, 0.52, 0.00, 0.62, 0.55, -0.45, 0.24, 0.00, 0.00, 0.02, 0.00, 0.35, 0.17, 0.24, 0.56, 0.42, 0.34, 0.30, 0.10, 0.00, 0.00],
	[2.80, 0.78, 0.00, 0.40, 0.30, -0.25, 0.13, 0.00, 0.00, -0.09, 0.00, 0.10, 0.16, 0.30, 0.72, 0.32, 0.32, 0.70, 0.20, 0.00, 0.00],
	[3.00, 0.93, 0.00, 0.06, 0.12, 0.00, 0.06, 0.00, 0.00, -0.06, 0.00, 0.00, 0.15, 0.34, 0.95, 0.20, 0.34, 0.95, 0.20, 0.00, 0.00],
]
## Onto his knees and hands, flat out when it was hard, back onto his knees, one foot under him, and up.
const FORWARD := [
	[0.00, 0.93, 0.00, 0.05, 0.10, 0.00, 0.06, 0.00, 0.00, -0.06, 0.00, 0.00, 0.15, 0.34, 0.95, 0.20, 0.34, 0.95, 0.20, 0.00, 0.00],
	[0.40, 0.74, 0.00, 0.38, 0.35, -0.30, -0.12, 0.00, 0.45, -0.26, 0.00, 0.80, 0.14, 0.28, 0.72, 0.56, 0.28, 0.66, 0.60, 0.00, 0.00],
	[0.72, 0.54, -0.02, 0.72, 0.30, -0.50, -0.40, 0.00, 1.15, -0.44, 0.00, 1.25, 0.14, 0.29, 0.16, 0.78, 0.29, 0.12, 0.80, 0.00, 0.00],
	[1.00, 0.34, -0.05, 1.12, 0.05, -0.60, -0.66, 0.00, 1.30, -0.70, 0.00, 1.30, 0.13, 0.34, 0.030, 0.84, 0.34, 0.030, 0.86, 0.00, 0.00],
	[1.30, 0.185, -0.08, 1.42, -0.12, -0.60, -0.90, 0.00, 1.30, -0.92, 0.00, 1.30, 0.13, 0.38, 0.020, 0.50, 0.38, 0.020, 0.56, 0.00, 0.00],
	[1.75, 0.20, -0.08, 1.40, -0.12, -0.50, -0.88, 0.00, 1.30, -0.90, 0.00, 1.30, 0.13, 0.36, 0.020, 0.46, 0.36, 0.020, 0.48, 0.00, 0.00],
	[2.10, 0.52, -0.08, 1.02, 0.20, -0.50, -0.50, 0.00, 1.30, -0.52, 0.00, 1.30, 0.13, 0.29, 0.030, 0.72, 0.29, 0.030, 0.74, 0.00, 0.00],
	[2.38, 0.56, -0.04, 0.72, 0.30, -0.45, 0.08, 0.05, 0.20, -0.46, 0.00, 1.30, 0.13, 0.24, 0.40, 0.46, 0.29, 0.030, 0.66, 0.00, 0.00],
	[2.58, 0.60, 0.00, 0.50, 0.40, -0.40, 0.24, 0.00, 0.00, -0.36, 0.00, 1.00, 0.14, 0.20, 0.60, 0.40, 0.26, 0.55, 0.38, 0.00, 0.00],
	[2.80, 0.82, 0.00, 0.28, 0.25, -0.20, 0.14, 0.00, 0.00, -0.16, 0.00, 0.40, 0.15, 0.30, 0.75, 0.30, 0.32, 0.75, 0.25, 0.00, 0.00],
	[3.00, 0.93, 0.00, 0.06, 0.12, 0.00, 0.06, 0.00, 0.00, -0.06, 0.00, 0.00, 0.15, 0.34, 0.95, 0.20, 0.34, 0.95, 0.20, 0.00, 0.00],
]

## Onto his left hip and hand, along his side when it was hard, up over that hand, and from there like somebody who sat down.
const SIDEWARD := [
	[0.00, 0.93, 0.00, 0.02, 0.10, 0.00, 0.06, 0.00, 0.00, -0.06, 0.00, 0.00, 0.15, 0.34, 0.95, 0.20, 0.34, 0.95, 0.20, 0.00, 0.00],
	[0.42, 0.64, 0.00, 0.14, 0.34, 0.00, 0.12, 0.00, 0.05, 0.02, 0.00, 0.00, 0.17, 0.66, 0.62, 0.14, 0.44, 0.86, 0.30, -0.34, 0.14],
	[0.76, 0.32, 0.00, 0.12, 0.36, 0.00, 0.26, 0.02, 0.10, 0.10, 0.03, 0.00, 0.17, 0.80, 0.16, 0.16, 0.24, 0.52, 0.42, -0.72, 0.36],
	[1.00, 0.165, 0.00, 0.10, 0.36, 0.00, 0.34, 0.03, 0.15, 0.16, 0.09, 0.10, 0.16, 0.92, 0.030, 0.20, 0.06, 0.10, 0.48, -0.98, 0.48],
	[1.30, 0.155, 0.00, 0.08, 0.34, 0.05, 0.36, 0.03, 0.20, 0.18, 0.11, 0.15, 0.16, 0.98, 0.030, 0.24, -0.16, 0.030, 0.46, -1.18, 0.54],
	[1.75, 0.155, 0.00, 0.10, 0.36, 0.05, 0.36, 0.02, 0.15, 0.24, 0.07, 0.10, 0.16, 0.90, 0.030, 0.16, -0.10, 0.030, 0.48, -1.00, 0.48],
	[2.08, 0.160, 0.00, 0.06, 0.48, 0.00, 0.34, 0.00, 0.00, 0.44, 0.00, 0.00, 0.17, 0.66, 0.030, -0.14, 0.14, 0.26, 0.44, -0.46, 0.20],
	[2.35, 0.28, 0.00, 0.22, 0.66, -0.25, 0.22, 0.00, 0.10, 0.44, 0.00, 0.00, 0.17, 0.48, 0.030, -0.34, 0.26, 0.52, 0.44, -0.12, 0.00],
	[2.58, 0.52, 0.00, 0.62, 0.55, -0.45, 0.02, 0.00, 0.35, 0.24, 0.00, 0.00, 0.17, 0.34, 0.30, 0.10, 0.24, 0.56, 0.42, 0.00, 0.00],
	[2.80, 0.78, 0.00, 0.40, 0.30, -0.25, -0.09, 0.00, 0.10, 0.13, 0.00, 0.00, 0.16, 0.32, 0.70, 0.20, 0.30, 0.72, 0.32, 0.00, 0.00],
	[3.00, 0.93, 0.00, 0.06, 0.12, 0.00, -0.06, 0.00, 0.00, 0.06, 0.00, 0.00, 0.15, 0.34, 0.95, 0.20, 0.34, 0.95, 0.20, 0.00, 0.00],
]


## All of it at one moment. A light fall ends on his seat, or on his hands and knees: he doesn't go over onto his back or his belly.
## Some get up over the left foot and some over the right one: `mirrored` is the other side.
static func body(on_back: bool, far: float, hard: float, mirrored := false, to_side := 0) -> PackedFloat32Array:
	var keys: Array = SIDEWARD if to_side else (BACKWARD if on_back else FORWARD)
	if to_side:
		mirrored = to_side < 0
	var k := 0
	while k < keys.size() - 2 and keys[k + 1][0] <= far:
		k += 1
	var out := PackedFloat32Array()
	out.resize(SIZE)
	var before := _key(keys, maxi(k - 1, 0), on_back and not to_side, hard)
	var from := _key(keys, k, on_back and not to_side, hard)
	var to := _key(keys, k + 1, on_back and not to_side, hard)
	var after := _key(keys, mini(k + 2, keys.size() - 1), on_back and not to_side, hard)
	var long: float = to[0] - from[0]
	var share := clampf((far - from[0]) / long, 0.0, 1.0)
	for i in range(1, SIZE):
		# Through the moments without stopping at any of them, and never past one that is a turning point.
		var starts := _slope(before[i], from[i], to[i], before[0], from[0], to[0]) if k > 0 else 0.0
		var ends := _slope(from[i], to[i], after[i], from[0], to[0], after[0]) if k < keys.size() - 2 else 0.0
		var back := share - 1.0
		var side := i
		if mirrored and i >= L_AHEAD and i != WIDE and i < ROLL:
			side = i + (3 if i <= L_TIP or (i >= L_HAND and i < R_HAND) else -3)
		out[side] = (from[i] * (1.0 + 2.0 * share) + starts * long * share) * back * back + (to[i] * (3.0 - 2.0 * share) + ends * long * back) * share * share
	if mirrored:
		out[ROLL] *= -1.0
		out[SHIFT] *= -1.0
	return out


static func _slope(a: float, b: float, c: float, at_a: float, at_b: float, at_c: float) -> float:
	var one := (b - a) / maxf(at_b - at_a, 0.01)
	var two := (c - b) / maxf(at_c - at_b, 0.01)
	return 2.0 * one * two / (one + two) if one * two > 0.0 else 0.0


static func _key(keys: Array, k: int, on_back: bool, hard: float) -> Array:
	var key: Array = keys[k]
	if hard >= 1.0 or key[0] < 0.9 or key[0] > 2.0:
		return key
	# What he does when it was only a light one.
	var light: Array = keys[6].duplicate()
	light[0] = key[0]
	if on_back:
		light[PITCH] = -0.38
	var made: Array = []
	for i in key.size():
		made.append(lerpf(light[i], key[i], smoothstep(0.0, 1.0, hard)))
	return made
