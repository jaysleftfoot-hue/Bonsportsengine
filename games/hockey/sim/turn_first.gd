class_name TurnFirst
extends RefCounted
## Nobody plays the puck or throws a check behind his own back. What he wants to do has to be in front of him: his hips and
## his shoulders go round first, and only then does he do it. If he can't get round in time, he keeps the puck and thinks again.
## See PuckTry for the same with a puck that isn't his yet.

## A shot, a pass or a dump on his good side starts once it goes no further round from where he faces than this, in radians. He goes on
## turning through the swing.
const GOOD_SIDE := 0.95
## Off the back of the blade it goes out to the side his stick is on: between these two, in radians.
const BACK_SIDE := Vector2(0.35, 1.7)
## For how long he goes on trying to get round to it, in seconds.
const TRIES := 0.9
## And by the time it leaves his stick it goes no further round than this, or he keeps it.
const LEAVES := 1.4
## A man he checks is no further round than this.
const CHECKS := 1.2


## How far round it is from where he faces to where he wants to send the puck, in radians. Less than 0 is the side his stick is on.
static func round_to(game: LiveGame, man: LiveGame.Man, what: String) -> float:
	return man.facing.angle_to(game._sends(man, what))


## Whether he can start his swing as he stands now.
static func is_round(game: LiveGame, man: LiveGame.Man, what: String) -> bool:
	var off := round_to(game, man, what)
	if man.back_move:
		return -off > BACK_SIDE.x and -off < BACK_SIDE.y
	return absf(off) < GOOD_SIDE


## Whether somebody he runs into is in front of him, so that it can be a check.
static func can_check(man: LiveGame.Man, way: Vector2) -> bool:
	return absf(man.facing.angle_to(way)) < CHECKS
