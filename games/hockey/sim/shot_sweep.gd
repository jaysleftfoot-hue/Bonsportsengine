class_name ShotSweep
extends RefCounted
## Where a man brings the puck before a wrist, snap or backhand shot. He draws it back beside him first and then sweeps it
## through, so it leaves in front of him with his blade behind it all the way. Without this it waits out in front of him and
## leaves from there. It only says where his blade should take it: the blade and the puck do the rest, as they always do.
##
## LiveGame.FIX "sweep" switches it: 1 is all of it, 0 or missing is the way it was.

## Where the puck is at the back of the draw, ahead of the middle of him and out to his stick side, in metres. A wrist shot
## comes from beside his back skate, a snap shot from hardly further back than he carries it. Out wide as well as back: the
## stick takes up a metre of ice, so nearer to him there is no room for both his hands on it.
const BACK := {"wrist": Vector2(0.60, 0.98), "snap": Vector2(0.85, 0.80)}
## From here on he sweeps it at the net, in seconds before it leaves.
const SWEEPS := 0.13
## How quickly his blade takes it back there, in metres a second for each metre off, and at most.
const DRAWS := 12.0
const DRAWS_MOST := 6.0
## How much sooner a goalie is on his way for a shot he has seen drawn back, in seconds.
const TELLS := {"wrist": 0.052, "snap": 0.034}


static func is_on() -> bool:
	return float(LiveGame.FIX.get("sweep", 0.0)) > 0.0


## Whether this is a shot he draws back for.
static func draws(man: LiveGame.Man) -> bool:
	return is_on() and man.doing == "shoot" and not man.back_move and BACK.has(man.kind)


## Where he wants the puck just now, in the world, when he is about to shoot the way `hold` points.
static func spot(man: LiveGame.Man, hold: Vector2) -> Vector2:
	var there: Vector2 = BACK[man.kind]
	return man.pos + hold * there.x + hold.orthogonal() * there.y


## Where a puck he has drawn back will be when it leaves his stick.
static func leaves_from(man: LiveGame.Man) -> Vector2:
	return man.pos + man.facing * 1.05 + man.facing.orthogonal() * MatchDirector.BLADE.x


## Drawing it back gives the shot away a little: how much of his reaction it saves the goalie, in seconds.
static func tells(by: LiveGame.Man, kind: String, alone := false) -> float:
	return float(TELLS.get(kind, 0.0)) if is_on() and not by.back_move and not alone else 0.0


## How much of the holes a shot too quick for him leaves are still there. He saw this one drawn back, so he is set with his
## stick down and his arms in: a goalie who reads the game well more than one who does not.
static func opens(by: LiveGame.Man, kind: String, goalie: LiveGame.Man, alone := false) -> float:
	return 1.0 if tells(by, kind, alone) <= 0.0 else clampf(0.45 - 0.2 * goalie.reads, 0.2, 0.9)


## Both hands stay on the stick until he has followed through, whatever happens to the puck.
static func finishes(man: LiveGame.Man, clock: float) -> bool:
	return is_on() and clock < man.follow_until
