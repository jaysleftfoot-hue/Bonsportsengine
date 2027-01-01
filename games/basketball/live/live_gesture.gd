class_name LiveGesture
extends RefCounted
## What people on and beside the floor do with their hands when they don't play: the signals of the officials, a coach's ways, and
## how players stand, sit and cheer. Only for show. Places are shares of a man's height: out to the side of the hand, up, and ahead.

enum {NONE, FOUL, STOP, TRAVEL, CHARGE, TIMEOUT, CLOCK, POINT, THREE, GOOD_THREE, CLAP, WHAT, ROUND, CHIN, FOLDED, HEAD, TOSS, CHEER, LAP, LEAN, BACK, COUNT, RUB}
## How the fingers are, see HandFingers.
enum {EASY, HOOKED, FIST, OPEN, THREE_UP}

const ACROSS := Vector3(-1.0, 0.1, 0.1)


## One hand: [place, the way the palm looks, the way the fingers point (or zero), how the fingers are], or nothing when it is free.
## main is the hand that leads, and time how long he has done it.
static func hand(kind: int, i: int, main: int, time: float) -> Array:
	var leads := i == main
	match kind:
		FOUL:
			return [Vector3(0.10, 1.20, 0.03), Vector3(0, 0, 1), Vector3.UP, FIST] if leads else []
		STOP:
			return [Vector3(0.10, 1.20, 0.03), Vector3(0, 0, 1), Vector3.UP, OPEN] if leads else []
		TRAVEL:
			var turn := time * 11.0 + (0.0 if leads else PI)
			return [Vector3(0.015, 0.70 + 0.055 * sin(turn), 0.20 + 0.045 * cos(turn)), Vector3(0, -0.3, -1), ACROSS, FIST]
		CHARGE:
			return [Vector3(0.050, 0.960, -0.045), Vector3(-0.5, 0, 1), Vector3(-0.6, 0.7, 0), OPEN] if leads else []
		TIMEOUT:
			return [Vector3(-0.005, 0.800, 0.190), Vector3.DOWN, ACROSS, OPEN] if leads else [Vector3(0.0, 0.715, 0.195), Vector3(-1, 0, 0.15), Vector3.UP, OPEN]
		CLOCK:
			return [Vector3(0.030, 0.985 + 0.022 * absf(sin(time * 9.0)), 0.020), Vector3(-0.2, -1, 0), Vector3(-1, -0.1, 0), OPEN] if leads else []
		POINT:
			return [Vector3(0.47, 0.84, 0.05), Vector3(0, -0.3, 1), Vector3(1, 0, 0.05), OPEN] if leads else []
		THREE:
			return [Vector3(0.11, 1.17, 0.05), Vector3(0, 0, 1), Vector3.UP, THREE_UP] if leads else []
		GOOD_THREE:
			return [Vector3(0.12, 1.19, 0.03), Vector3(-1, 0, 0.2), Vector3.UP, OPEN]
		CLAP:
			var apart := 0.030 + 0.055 * absf(sin(time * 8.5))
			return [Vector3(apart, 0.69 + (0.012 if leads else 0.0), 0.20), Vector3(-1, 0.15, 0), Vector3(0, 0.8, 0.6), OPEN]
		WHAT:
			return [Vector3(0.28, 0.66, 0.14), Vector3(0.1, 1, 0.1), Vector3(0.7, 0.1, 0.7), OPEN]
		ROUND:
			# Keep it moving: one hand goes round in front of him.
			return [Vector3(0.12 + 0.05 * cos(time * 6.0), 0.78 + 0.05 * sin(time * 6.0), 0.24), Vector3(-0.6, -0.5, 0), Vector3(0, 0.3, 1), EASY] if leads else []
		CHIN:
			return [Vector3(0.000, 0.845, 0.085), Vector3(0, 0.3, -1), Vector3(-0.5, 0.8, 0), FIST] if leads else [Vector3(-0.060, 0.650, 0.115), Vector3(0, 0.3, -1), ACROSS, EASY]
		FOLDED:
			return [Vector3(-0.060, 0.700 if leads else 0.660, 0.120 if leads else 0.105), Vector3(0, 0, -1), ACROSS, EASY]
		HEAD:
			return [Vector3(0.030, 1.020, 0.000), Vector3(-0.3, -1, 0), Vector3(-1, 0.1, -0.1), EASY]
		TOSS:
			return [Vector3(0.050, 0.64 + 0.50 * smoothstep(0.0, 0.25, time), 0.24), Vector3(-0.4, 1, 0), Vector3(0, 0.5, 1), OPEN]
		CHEER:
			return [Vector3(0.16, 1.10 + 0.04 * sin(time * 9.0 + i), 0.06), Vector3(0, 0.2, 1), Vector3.UP, FIST if leads else OPEN]
		COUNT:
			# The five seconds to throw it in.
			return [Vector3(0.13 + 0.10 * (0.5 + 0.5 * sin(time * TAU)), 0.70, 0.18), Vector3(0, -1, 0), Vector3(0.4, 0, 1), OPEN] if leads else []
		RUB:
			# He rubs his hands dry against each other.
			var rubs := sin(time * 7.5) * (1.0 if leads else -1.0) * smoothstep(2.4, 1.6, time)
			return [Vector3(0.014, 0.620 + 0.010 * rubs, 0.140 + 0.018 * rubs), Vector3(-1, 0.1, 0), Vector3(0, 0.45, 0.9), OPEN]
		LAP:
			# Hands together in his lap.
			return [Vector3.ZERO, Vector3(0, -0.8, -0.3), ACROSS, EASY, Vector3(0.40, 0.090 if leads else 0.065, -0.20 if leads else -0.17)]
		LEAN:
			# Elbows on his knees, hands between them.
			return [Vector3.ZERO, Vector3(-1, -0.2, 0), Vector3(-0.3, -0.2, 1), EASY, Vector3(0.40 if leads else 0.34, 0.055 if leads else 0.020, 0.10)]
		BACK:
			# One hand on his knee, the other on his thigh.
			return [] if leads else [Vector3.ZERO, Vector3(0, -1, 0), ACROSS, EASY, Vector3(0.12, 0.100, -0.22)]
	return []


## How far somebody leans over who sits like that, in radians.
static func leans(kind: int) -> float:
	return {LEAN: 0.62, CHIN: 0.42, FOLDED: -0.02, BACK: -0.06, LAP: 0.06, CHEER: 0.10, CLAP: 0.22}.get(kind, 0.16)
