class_name GridBody
extends BseAthlete
## Made by tools/football_live.mjs from prototypes/ball_sports/body/man.gd. Change that one, not this.
## An athlete of the shared engine (BseAthlete) with the stances of this prototype and what its ratings mean for a body.


## Which hand he puts on the ground in a three-point stance: 0 the left, 1 the right. The foot on that side is the one further back.
var hand := 1
## How he stands before the snap when he is up: the foot in front (0 the left), how far that one is ahead and the other one behind, how much
## wider than usual, and what his arms do: 0 they hang, 1 hands up at his belt, 2 one ahead and one back like a sprinter.
var front := 0
var splits := Vector2.ZERO
var wider := 0.0
var arms_wait := 0


## What his ratings mean for his body. Top speed and time to reach it come from 40-yard times: see tests/check_facts.gd.
func learn() -> void:
	var fast := rating("Speed", clampf(152.0 - pounds() * 0.29, 40.0, 90.0))
	var quick := rating("Acceleration", rating("First step", rating("Footwork", fast)))
	top = 6.0 + fast * 0.0475
	# From real splits: 10 yards in 1.55 s and 40 in 4.5 take 0.72 s here, a slow lineman's 1.85 and 5.3 about 0.95.
	tau = 1.44 - quick * 0.0085
	sharp = rating("Change of direction", rating("Agility", quick))
	cuts = 2.4 + sharp * 0.045
	turns_fast = 0.45 + sharp * 0.007
	brakes = 2.0 + (sharp * 0.7 + quick * 0.3) * 0.039
	push = 5.0 + rating("Strength", clampf(pounds() * 0.25, 45.0, 85.0)) * 0.045
	base = 0.17 + 0.0010 * rating("Footwork", rating("Break tackle", rating("Strength", 65.0)))
	strong = 0.55 + 0.0065 * rating("Strength", clampf(pounds() * 0.25, 45.0, 85.0))
	shaken = 1.45 - rating("Break tackle", rating("Strength", 70.0)) * 0.009


## How well he changes direction, as a rating.
var sharp := 79.0
var _tucks := false
## Under which arm he carries it, 0 left and 1 right.
var tucks := 1
static var CARRIES := Vector3(-0.08, -0.28, 0.32)
## He still has it between both hands.
var in_both := false


func make_pose(step: float) -> void:
	var tucked := pose == "carry" and not in_both
	clamps = tucks if tucked else -1
	if tucked:
		var nest := BseOval.tucked(self, tucks)
		hand_to[tucks] = nest[3]
		elbow_ways[tucks] = nest[4]
		_tucks = true
	elif _tucks:
		_tucks = false
		hand_to[tucks] = Vector3.INF
		elbow_ways[tucks] = Vector3.INF
	hand_down = pose in ["three", "four"]
	super(step)


func arm_swings(i: int) -> bool:
	return pose == "run" or pose == "ready" or pose == "carry" and i != tucks


func braces() -> bool:
	return pose == "block"


func foot_set(i: int) -> Vector3:
	if pose in ["split", "gun", "wait"]:
		return Vector3((1.0 - 2.0 * i) * wider, 0, splits.x if i == front else -splits.y) * size
	return Vector3(0, 0, -0.24) if pose == "three" and i == hand else Vector3.ZERO


func idles() -> float:
	return 1.0 if pose in ["loose", "hips"] else 0.35 if pose in ["wait", "ready"] else 0.0


func hand_rests(i: int, side: float, from: Vector3, tips: Basis, pace: float) -> Vector3:
	match pose:
		"three":
			return Vector3(side * 0.10, 0.10, 0.54) if i == hand else Vector3(side * 0.24, 0.40, 0.50)
		"four":
			return Vector3(side * 0.17, 0.10, 0.55)
		"wait":
			# Hands on the thighs above the knees, like a defender waits for the snap.
			var thigh := _goal[11 + i] - _goal[9 + i]
			var over := Vector3(side * 0.25, 1.0, 0.35).slide(thigh.normalized()).normalized()
			return _goal[9 + i] + thigh * 0.74 + over * (0.160 * wide)
		"split":
			# The arms hang from the shoulders, whatever his trunk does.
			match arms_wait:
				1: return from + Vector3(-side * 0.05, -0.34, 0.26)
				2: return from + (Vector3(side * 0.02, -0.34, -0.20) if i == front else Vector3(-side * 0.05, -0.30, 0.27))
			return from + Vector3(side * 0.03, -0.51, 0.09)
		"gun":
			# Waiting for the snap: hands open in front of his belly.
			return from + tips * Vector3(-side * 0.07, -0.33, 0.30)
		"block":
			return from + tips * Vector3(-side * 0.02, -0.26, 0.36)
		"carry":
			return from + tips * (CARRIES + Vector3(0, 0.02 * sin(phase * TAU * 2.0), -0.04 * sin(phase * TAU)) if i == tucks else Vector3(side * 0.10, -0.30, 0.02 + 0.22 * sin(phase * TAU)))
		"hips":
			# Hands on his hips, the elbows out.
			return _goal[9 + i] + tips * Vector3(side * (0.10 + 0.05 * wide), 0.10, 0.03)
		"loose":
			return from + tips * Vector3(side * 0.04, -0.52, 0.06)
		"set":
			return from + tips * Vector3(-side * 0.13, -0.20, 0.30)
	return super(i, side, from, tips, pace)
