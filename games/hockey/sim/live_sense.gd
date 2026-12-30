class_name LiveSense
extends RefCounted
## What IQ is in a game played live: which pass or shot a skater picks, where he goes without the puck, and which man he takes.
## It only ever chooses. Nobody skates faster, shoots better or hits harder for being clever, and whoever plays badly here
## does so because he saw it wrong, looked at the puck or went to the wrong man.
##
## Three numbers of LiveGame.Man, each 0 for the usual regular and about 1 for the best (see Sense):
##   decides   offensive IQ with the puck
##   places    offensive IQ of forwards and defensive IQ of defensemen, where they go
##   defends   defensive IQ, reading the other side
## The numbers below are all there is to tune.

## How far off he is about whether a pass gets through, and how much of where the checkers are going he takes into account.
const MISSEEN := 0.13
const SEES_AHEAD := 0.55
## How often he notices somebody in a better place before he shoots, and how much better that has to be.
const NOTICES := 0.55
const BETTER_BY := 0.012
## How much of his wish to shoot is left with a body in the way, and with nobody there.
const INTO_PADS := 0.7
const CLEAR_SHOT := 1.2
## How much more he picks his spots when he is clever.
const PICKS_SPOT := 0.45
## With nobody open and room to skate, how often he throws the puck away anyway, each time he thinks about it.
const GIVES_AWAY := 0.55
## About how fast a pass goes, in m/s.
const PASS_SPEED := 18.0
## Without the puck he looks this far to either side of his place for a clear line to it, and with the puck carrier in trouble
## the nearest one comes this close.
const STEPS_OUT := 2.6
const FINDS_ICE := 0.45
const COMES_TO := 8.0
const IN_TROUBLE := 2.6
## In his own end he takes the man the team needs him on, except for this share of the time, and for
## this many seconds at once. Nobody lets go of his man for somebody who is only a little nearer (in seconds).
const WRONG_MAN := 0.24
const WRONG_FOR := 1.6
const STAYS_WITH := 1.2
const STAYS_ON := 0.7
## Watching the puck: how often it happens in a second, and for how long.
const PUCK_WATCH := 0.06
const WATCHES_FOR := 1.4
## The gap a defenseman keeps on a rush when they aren't outnumbered, in metres, and what more speed adds to it.
const GAP := 6.0
const GAP_SPEED := 0.75
## How far up the ice from the puck a forward may be when his team is coming back (less than 0: on the right side of it), and how
## much further back the ones who read it are.
const TRAILS := -1.0
const READS_BACK := 5.0

## Parts that are left out: "puck", "support", "jobs", "gap" or "back". Only for finding out what each of them does.
static var without: Array[String] = []


static func _has(part: String) -> bool:
	return not part in without


# --- With the puck ---

## How open the line to a mate looks to him, from 0 to 1. A good passer sees where the checkers will be when it gets there, so he
## leaves the lanes that are closing and finds the ones that are opening. A poor one goes by where they are now, and is often
## wrong even about that.
static func lane(game: LiveGame, man: LiveGame.Man, to: Vector2) -> float:
	var at := game.puck_at()
	var open := game._lane(at, to, man.side)
	if not _has("puck"):
		return open
	var sees := clampf(SEES_AHEAD + 0.45 * man.decides, 0.0, 1.0)
	return clampf(lerpf(open, _lane_soon(game, man, at, to), sees) + game._rng.randfn(0.0, MISSEEN * exp(-0.9 * man.decides)), 0.0, 1.0)


## LiveGame._lane() with every checker where he will be when the puck comes past him.
static func _lane_soon(game: LiveGame, man: LiveGame.Man, at: Vector2, to: Vector2) -> float:
	var distance := maxf(at.distance_to(to), 0.01)
	var way := (to - at) / distance
	var open := 1.0
	for other in game.sides[1 - man.side].on:
		var there := other.pos + other.vel * (0.21 + clampf((other.pos - at).dot(way), 0.0, distance) / PASS_SPEED)
		var along := (there - at).dot(way)
		if along < 0.6 or along > distance + 0.5:
			continue
		var covers := (0.5 if other.role == "G" or other.bare else 1.0) + along * 0.11
		open = minf(open, smoothstep(covers * 0.45, covers * 1.6, Geometry2D.get_closest_point_to_segment(there, at, to).distance_to(there)))
	return open * clampf(1.25 - distance / 38.0, 0.25, 1.0)


## How much of his wish to shoot is left: less with somebody in the way, more with nobody there. And from a poor angle or far
## out a clever player waits for something better, while in front of the net he doesn't wait at all. The others shoot from
## anywhere.
static func holds_shot(game: LiveGame, man: LiveGame.Man, open: float, odds: float) -> float:
	if not _has("puck") or _told_to_shoot(game, man):
		return 1.0
	var from := maxf(1.0 + PICKS_SPOT * man.decides * (smoothstep(0.03, 0.1, odds) * 2.0 - 1.0), 0.2)
	if open >= 0.6:
		return CLEAR_SHOT * from
	return clampf(INTO_PADS - 0.4 * man.decides, 0.08, 1.3) * from


## Nobody is open: whether he throws it down the ice. With room around him a clever player keeps it and skates, and waits for
## somebody to get free. The others are glad to be rid of it.
static func gives_it_away(game: LiveGame, man: LiveGame.Man, room: float) -> bool:
	if not _has("puck") or room < 1.8:
		return true
	return game._rng.randf() < clampf(GIVES_AWAY - 0.45 * man.decides, 0.1, 1.0)


## A defenseman whose team plays for shots from the blue line, with bodies in front.
static func _told_to_shoot(game: LiveGame, man: LiveGame.Man) -> bool:
	return man.role in ["LD", "RD"] and game.coach.is_even(man.side) and game.coach.now(man.side)["attack"] == "points"


## Whom he would rather give it to than shoot himself: free, with a clear line, and closer to a goal. Null when there is
## nobody, or he doesn't see him.
static func better_than_shot(game: LiveGame, man: LiveGame.Man) -> LiveGame.Man:
	if not _has("puck") or _told_to_shoot(game, man) or game._rng.randf() > clampf(NOTICES + 0.4 * man.decides, 0.05, 0.97):
		return null
	var at := game.puck_at()
	var most := game.chance_from(at, man.side) * game._shot_lane(at, man.side) + BETTER_BY
	if most > 0.13:
		return null
	var best: LiveGame.Man
	for mate in game.sides[man.side].on:
		if mate == man or mate.role == "G" or mate.down > 0.0 or mate.bare or mate.pos.x * game.dir(man.side) < LiveGame.BLUE + 0.3:
			continue
		var to := mate.pos + mate.vel * 0.3
		var worth := game.chance_from(to, man.side) * game._shot_lane(to, man.side)
		if worth <= most or cover_of(game, mate, to) < 1.6:
			continue
		worth *= lane(game, man, to)
		if worth > most:
			most = worth
			best = mate
	return best


## How near the closest opponent is to a place, in metres.
static func cover_of(game: LiveGame, man: LiveGame.Man, spot: Vector2) -> float:
	var near := INF
	for other in game.sides[1 - man.side].on:
		if other.role != "G" and other.down <= 0.0:
			near = minf(near, other.pos.distance_squared_to(spot))
	return sqrt(near)


# --- On the team with the puck, without it ---

## Where he waits for a pass: near the place he has in the play, but to the side of whoever is in the line to him. And when the
## puck carrier has somebody on him, the nearest one comes to help instead of skating away.
static func supports(game: LiveGame, man: LiveGame.Man, there: Vector2) -> Vector2:
	if not _has("support") or game.owner == null or game.owner.role == "G" or game._rng.randf() < clampf(0.25 - 0.28 * man.places, 0.0, 0.65):
		return there
	var at := game.puck_at()
	if there.distance_to(at) > COMES_TO and game._room(game.owner) < IN_TROUBLE and _is_nearest_mate(game, man):
		there = at + (there - at).limit_length(COMES_TO)
	var line := there - at
	if line.length() < 3.0:
		return there
	var across := line.normalized().orthogonal()
	var best := there
	var most := -INF
	# In their end a good head finds the open ice in front, not only a line to the puck.
	var finds := clampf(FINDS_ICE + 0.5 * man.places, 0.0, 1.2) if there.x * game.dir(man.side) > LiveGame.BLUE and not man.role in ["LD", "RD"] else 0.0
	for step: float in [0.0, -STEPS_OUT, STEPS_OUT]:
		var spot := MatchDirector.inside_rink(there + across * step, 1.0)
		# He would rather go on with what he is doing.
		var lane_there := game._lane(at, spot, man.side)
		var room := minf(cover_of(game, man, spot), 4.0) / 4.0
		var open := lane_there + 0.12 * room + finds * (3.0 * game.chance_from(spot, man.side) * lane_there + 0.35 * room) \
				+ (0.08 if step == 0.0 else 0.0) + (0.1 if signf(step) == man.steps else 0.0)
		if open > most:
			most = open
			best = spot
			man.steps = signf(step)
	return best


static func _is_nearest_mate(game: LiveGame, man: LiveGame.Man) -> bool:
	var mine := man.pos.distance_squared_to(game.owner.pos)
	for mate in game.sides[man.side].on:
		if mate != man and mate != game.owner and mate.role != "G" and mate.down <= 0.0 and mate.pos.distance_squared_to(game.owner.pos) < mine:
			return false
	return true


# --- Without the puck ---

## Who takes whom in their own end: { man: the opponent he takes, or null for the front of the net }. One of them always stays
## in front. The others go to the most dangerous men first, whoever is there soonest, and forwards before defensemen to the
## ones up high.
static func jobs(game: LiveGame, side: int, presser: LiveGame.Man, helper: LiveGame.Man, chaser: LiveGame.Man) -> Dictionary:
	var found := {}
	var was: Dictionary = game.minds[side].get("jobs", {})
	# Whoever has the puck, or is about to get it, is somebody else's.
	var taken := game.owner if game.owner else game._target
	if not _has("jobs") or (taken and taken.side == side):
		return found
	var net := game.net_of(side)
	var out := (game.puck_at().x - net.x) * game.dir(side)
	if out > 20.0:
		return found
	var free: Array[LiveGame.Man] = []
	for man in game.sides[side].on:
		if man.role != "G" and man != presser and man != helper and man != chaser and man.down <= 0.0:
			free.append(man)
	var front := net + net.direction_to(game.puck_at()) * 3.0
	var guard: LiveGame.Man
	var soonest := INF
	for man in free:
		var time := game._time_to(man, front) + (0.0 if man.role in ["LD", "RD"] else (0.7 if man.role == "C" else 1.4))
		if was.has(man) and (was[man] == null or (was[man] as LiveGame.Man).pos.distance_to(front) < 5.0):
			time -= STAYS_WITH
		if time < soonest:
			soonest = time
			guard = man
	if guard:
		free.erase(guard)
		found[guard] = null
	var danger: Array = []
	for other in game.sides[1 - side].on:
		if other.role != "G" and other != taken:
			danger.append([game.chance_from(other.pos + other.vel * 0.3, 1 - side), other])
	danger.sort_custom(func(one: Array, two: Array) -> bool: return one[0] > two[0])
	for entry: Array in danger:
		var other: LiveGame.Man = entry[1]
		if guard and found[guard] == null and other.pos.distance_to(front) < (5.0 if was.get(guard) == other else 3.5):
			found[guard] = other
			continue
		var high := other.pos.distance_to(net) > 13.0
		var best: LiveGame.Man
		soonest = INF
		for man in free:
			var time := game._time_to(man, other.pos + other.pos.direction_to(net) * 2.0) - (STAYS_WITH if was.get(man) == other else 0.0) \
					+ (0.8 if high == (man.role in ["LD", "RD"]) else 0.0)
			if time < soonest:
				soonest = time
				best = man
		if best:
			free.erase(best)
			found[best] = other
	game.minds[side]["jobs"] = found
	return found


## How close he stays to a man who could score from where he is, from 0 (as far off as usual) to 1. The ones who read it well
## are on him before the pass comes.
static func tight(man: LiveGame.Man, whom: LiveGame.Man, net: Vector2) -> float:
	return smoothstep(13.0, 9.0, whom.pos.distance_to(net)) * clampf(0.6 + 0.55 * man.defends, 0.0, 1.0)


## With the puck down low nobody runs out to a man at the blue line. He stays in the line of the shot, close enough to the slot to
## help and to get out there when the pass comes. A poor reader goes all the way out.
static func sags(game: LiveGame, man: LiveGame.Man, whom: LiveGame.Man, net: Vector2, off: float) -> float:
	var stays_on_him: bool = game.coach.is_even(man.side) and game.coach.now(man.side)["defense"] == "pressure"
	if stays_on_him or whom.pos.distance_to(net) < 12.0 or game.puck_at().distance_to(net) > 13.0:
		return off
	return maxf(off, 6.0 + 2.0 * man.defends)


## The one who went at the puck carrier goes on doing that until a mate is clearly closer, instead of the two of them changing
## places every other moment. What to count his distance as.
static func stays_on(game: LiveGame, man: LiveGame.Man, distance: float) -> float:
	return distance * STAYS_ON if _has("jobs") and game.minds[man.side].get("presser") == man else distance


## Whether he goes by that this time. Otherwise he takes whoever he happens to see.
static func knows_job(game: LiveGame, man: LiveGame.Man) -> bool:
	return float(hash([man.player.id, int(game.clock / WRONG_FOR)]) % 1000) / 1000.0 > clampf(WRONG_MAN - 0.45 * man.defends, 0.02, 0.8)


## Now and then somebody only has eyes for the puck, and goes to it although it is another's job. Then his own man is alone.
## The best hardly ever do. Returns whether he is doing it now.
static func watches_puck(game: LiveGame, man: LiveGame.Man, looks_for: float) -> bool:
	if not _has("jobs") or game.owner == null or game.owner.side == man.side:
		return false
	if game.clock < man.watches_until:
		return true
	var at := game.puck_at()
	if man.pos.distance_to(at) > 11.0 or (at.x - game.net_of(man.side).x) * game.dir(man.side) > 20.0:
		return false
	if game._rng.randf() < maxf(PUCK_WATCH * (exp(-1.6 * man.defends) - 0.15), 0.0) * looks_for:
		man.watches_until = game.clock + WATCHES_FOR
		game.stats["puck_watching"] = int(game.stats.get("puck_watching", 0)) + 1
		return true
	return false


## How far out from his own goal line a defenseman may be on a rush, in metres. `out` is how far the puck is, `comes` how fast it
## is coming. With as many back as they have coming he stays close and meets them at his blue line. Outnumbered he
## gives them room. Who reads it badly backs in too far.
static func gap(game: LiveGame, man: LiveGame.Man, out: float, comes: float, usual: float) -> float:
	if not _has("gap") or game.owner == null or game.owner.side == man.side or _outnumbered(game, man.side):
		return usual
	var most := out - GAP - comes * GAP_SPEED + minf(man.defends, 0.0) * 6.0
	return maxf(most, 13.0 + 3.0 * clampf(0.5 + 0.6 * man.defends, 0.0, 1.0))


## Whether more of them are coming than there are skaters between the puck and the net.
static func _outnumbered(game: LiveGame, side: int) -> bool:
	var way := game.dir(side)
	var at := game.puck_at().x * way
	var back := 0
	var coming := 0
	for man in game.sides[side].on:
		if man.role != "G" and man.down <= 0.0 and man.pos.x * way < at + 0.5:
			back += 1
	for other in game.sides[1 - side].on:
		if other.role != "G" and other.pos.x * way < at + 5.0:
			coming += 1
	return coming > back


## How far out a forward may still be on the way back.
static func comes_back(man: LiveGame.Man, out: float, usual: float) -> float:
	if not _has("back"):
		return usual
	return out + TRAILS - READS_BACK * man.defends


## They have just lost it: how long until a forward turns round, in seconds.
static func turns_back(man: LiveGame.Man) -> float:
	return clampf(0.28 - 0.18 * man.defends, 0.05, 0.7)
