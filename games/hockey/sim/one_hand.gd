class_name OneHand
extends RefCounted
## When a skater has only one hand on his stick, and what that costs him. He takes the other one off for a puck that is far
## out from him, in at his skates or round on his weak side. With one hand he has less hold of the puck and less behind
## anything he does with it. Good hands and a strong arm lose less, but everybody loses.

## Where his blade can be, in metres from the middle of him, with both hands on: not nearer and not further.
const NEAR := 0.62
const FAR := 1.62
## For a shot or a pass he gets both hands on one that is nearer than that, too.
const NEAR_TO_SHOOT := 0.5
## How much further out that has to be round on his weak side, for each radian, and how far round he can get at all.
const ROUND := 0.3
const WEAK_SIDE := 1.15
## He goes back to two hands once it is this much better than that, and not sooner than this, in seconds.
const BETTER := 0.04
const STAYS_OFF := 0.15


static func update(man: LiveGame.Man, clock: float) -> void:
	var swings := man.swings and man.doing != ""
	if man.role == "G" or (swings or ShotSweep.finishes(man, clock)) and not man.one_hand:
		# Somebody who starts a shot or a pass with both hands on finishes it that way.
		return
	if man.down > 0.0:
		# On the ice he has other things to do with his hands.
		man.one_hand = false
		return
	var arm := man.stick - man.pos
	var around := man.facing.angle_to(arm)
	var spare := BETTER if man.one_hand else 0.0
	var off := arm.length() < (NEAR_TO_SHOOT if swings else NEAR) + ROUND * clampf(around, -0.8, 0.8) + spare or arm.length() > FAR - spare or around > WEAK_SIDE - spare
	if off:
		man.one_hand = true
		man.one_hand_until = clock + STAYS_OFF
	elif clock >= man.one_hand_until or swings:
		# For a shot or a pass both hands go back on as soon as he can.
		man.one_hand = false


## What is left of his hold on the puck.
static func control(man: LiveGame.Man) -> float:
	return clampf(0.5 + (man.hands - 50.0) * 0.006, 0.45, 0.8) if man.one_hand else 1.0


## What is left of the power in a shot or a pass, or in a stick that goes for somebody else's puck.
static func power(man: LiveGame.Man) -> float:
	return clampf(0.5 + (man.player.rating("strength") - 50.0) * 0.004, 0.45, 0.7) if man.one_hand else 1.0


## How much further off a shot, a pass or a touch goes.
static func wild(man: LiveGame.Man) -> float:
	return clampf(2.0 - (man.hands - 50.0) * 0.014, 1.3, 2.1) if man.one_hand else 1.0
