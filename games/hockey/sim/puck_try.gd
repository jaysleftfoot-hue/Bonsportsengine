class_name PuckTry
extends RefCounted
## Every try at a puck that isn't his begins in his head, goes on in his skates, hips and shoulders, and ends in his stick.
## First he sees that there is one to be had and makes up his mind, which takes a man who reads the game well less time. Then
## he turns to it. His stick comes last, and only for a puck that is in front of him by then. If he can't get round in time,
## he doesn't get it.

## A puck this far round from where he faces, in radians, he gets to from his hips up. Further round than that he turns while
## he reaches, and past the second one he only turns. Once his stick is out it may trail a little further round.
const FRONT := 0.6
const SIDE := 1.0
const TRAILS := 0.25
## He must have started to turn by this much, in radians a second, before his stick goes to one that is out to his side.
const STARTED := 0.4
## How long he takes to see it and make up his mind, in seconds: usually, less for each step of his IQ, and within these.
const SEES := 0.13
const READS := 0.06
const SOONEST := 0.05
const LATEST := 0.26
## How long after the last time there was something to go for he has forgotten about it, in seconds.
const FORGETS := 0.3
## How long he goes on turning to it after he has made up his mind, in seconds.
const TURNS := 0.12


## How long he is given to turn before he looks again whether it is worth it, in seconds. The same for everybody so far: this
## is the one place where a turn takes a time here, so his agility goes in here.
static func turning_time(man: LiveGame.Man) -> float:
	return TURNS / BodyPlay.turns(man.agile)


## Whether his stick goes to the puck now, which will be at `spot`. Asked every step in which there is one to be had. `sense` is
## how well he reads this, from about -1.5 to 1.5, and `ready` is somebody who was on his way to it, or waiting for it, already.
static func goes(game: LiveGame, man: LiveGame.Man, spot: Vector2, sense: float, ready: bool) -> bool:
	if game.clock > man.tries_until:
		# A new one.
		man.sees_at = game.clock + (0.0 if ready else clampf(SEES - READS * sense, SOONEST, LATEST))
		man.goes_for = false
	man.tries_until = game.clock + FORGETS
	if ready:
		man.sees_at = minf(man.sees_at, game.clock)
	if game.clock < man.sees_at:
		return false
	var off := man.facing.angle_to(spot - man.pos)
	if absf(off) > FRONT:
		man.turns_until = game.clock + turning_time(man)
	if absf(off) > (SIDE + TRAILS if man.goes_for else SIDE):
		man.goes_for = false
		return false
	if absf(off) > FRONT and not man.goes_for and man.spin * signf(off) < STARTED:
		return false
	man.goes_for = true
	return true
