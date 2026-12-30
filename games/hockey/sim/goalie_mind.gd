class_name GoalieMind
extends RefCounted
## What a goalie's post play, decisions and nerve do in a game played live. They are worth the same here as in a game simmed
## without watching, see HockeySense, and nothing for the usual goalie.
##
## LiveGame.FIX switches them: "posts", "judgment" and "nerve". 1 is all of it, 0 or missing is without.

## Beside the net: from this far round, in radians off straight in front, to where there is only the short side left.
const BESIDE := Vector2(0.75, 1.25)
## How much of what gets past him from there, and how much quicker he is over to the post.
const SHORT_SIDE := 0.15
const TO_POST := 0.12
## The right choice helps him a little on every shot, and more with whether he holds on to it.
const CHOICE := 0.012
const HOLDS_ON := 0.10
## How much further off somebody may be, in metres, for him to see that he has to cover it rather than play it.
const COVERS := 0.5
## The next shots after a goal, and those late in a close game.
const NERVE := 0.11


static func _part(goalie: LiveGame.Man, what: String, amount: float) -> float:
	return float(LiveGame.FIX.get(what, 0.0)) * amount * HockeySense.STRENGTH


## How far round the net a shot from there comes, from 0 in front to 1 beside it.
static func beside(from: Vector2, net: Vector2, out: float) -> float:
	var way := from - net
	return smoothstep(BESIDE.x, BESIDE.y, absf(atan2(way.y, way.x * out)))


## How shaken or tense he is, from 0 to 1.
static func tension(game: LiveGame, goalie: LiveGame.Man) -> float:
	if game.law.in_shootout():
		return 1.0
	var goals: Array = game.stats["goals"]
	var tense := HockeySense.pressure(game.period_length - game.played, int(goals[0]) - int(goals[1]), game.period == game.periods, game.period > game.periods)
	return maxf(tense, 1.0 - (game.clock - goalie.beaten_at) / HockeySense.SHAKEN)


## What gets past him of what gets past the usual goalie: below 1 for a good one.
static func lets_in(game: LiveGame, goalie: LiveGame.Man, from: Vector2, net: Vector2) -> float:
	var good := _part(goalie, "posts", SHORT_SIDE) * goalie.at_post * beside(from, net, game.dir(goalie.side))
	good += _part(goalie, "judgment", CHOICE) * goalie.judges
	good += _part(goalie, "nerve", NERVE) * goalie.nerve * tension(game, goalie)
	return exp(-good)


## How much more often he keeps a shot he has stopped.
static func holds_on(goalie: LiveGame.Man) -> float:
	return exp(_part(goalie, "judgment", HOLDS_ON) * goalie.judges)


## From how near somebody makes him cover the puck.
static func covers_at(goalie: LiveGame.Man, usual: float) -> float:
	return usual + _part(goalie, "judgment", COVERS) * goalie.judges


static func to_post(goalie: LiveGame.Man) -> float:
	return exp(_part(goalie, "posts", TO_POST) * goalie.at_post)
