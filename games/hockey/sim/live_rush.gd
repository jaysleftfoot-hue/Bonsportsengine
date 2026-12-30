class_name LiveRush
extends RefCounted
## In alone on the goalie, or two against one, in a game played live: whether he skates in, dekes, shoots or gives it across,
## and which side of the net he goes for. Offensive IQ, hands and shot decide. Like LiveSense it only ever chooses: the shot,
## the pass and the save are the same as anywhere else.
##
## A goalie who is set stops nearly everything. What beats him is having to move: a carry across his crease, or a pass to
## the other side. The clever ones know that and get near enough to do it.

## How often he doesn't see that he is in alone, or that it is two against one, and plays on as he always does.
const BLIND := 0.18
## From how far out he shoots, in metres along the ice, alone and two against one. Poor heads shoot from further out.
const SHOOTS_FROM := 5.2
const TWO_FROM := 7.5
## On a deke: where he starts to go across, how near he gets, and how far to one side he comes in.
const CUTS_AT := 11.5
const FINISHES := 3.0
const COMES_IN := 3.6
## How long it takes him to get a shot away, in seconds: he is that much nearer when it goes. Those who don't think of it
## end up on top of the goalie.
const GETS_AWAY := 0.5
## How long he winds up for it, in seconds. GETS_AWAY has to follow when this or the release of a shot changes.
const LEAD := 0.35
## How much more a shot by a man on the other side is worth than one from the same place, because the goalie has to come across.
const ACROSS := 2.0
## With somebody this near him he can't wait any longer.
const CAUGHT := 1.5

## Leaves all of this out. Only for finding out what it does.
static var without := false


## What he has seen and means to do, remembered for as long as he has the puck: { got, what, ... }. `what` is "" for
## nothing special, "blind", "shoot", "deke", "two" or "once" for a pass he shoots straight away.
static func plan(game: LiveGame, man: LiveGame.Man) -> Dictionary:
	if without or game.law.in_shootout() or game.law.net_empty(1 - man.side):
		return {}
	if man.rush.get("got", -1.0) != man.got_at:
		man.rush = {"got": man.got_at, "what": ""}
	var rush := man.rush
	var ahead := man.pos.x * game.dir(man.side)
	if ahead < LiveGame.BLUE - 6.0 or ahead > LiveGame.GOAL_LINE - 1.0 or rush["what"] == "blind":
		return {}
	var goes: String = rush["what"]
	if goes == "once":
		return rush
	var between := _between(game, man, -0.8 if goes in ["shoot", "deke"] else 0.4)
	if between.is_empty():
		if not goes in ["shoot", "deke"]:
			_choose(game, man)
	elif between.size() == 1 and man.role != "G":
		var mate := _other_man(game, man, between[0])
		if mate == null:
			rush["what"] = ""
		elif goes != "two":
			rush["what"] = "blind" if _misses(game, man) else "two"
			rush["from"] = clampf(TWO_FROM - 1.5 * man.decides + game._rng.randfn(0.0, 0.8), 4.5, 12.0)
		rush["mate"] = mate
		rush["guard"] = between[0]
	else:
		rush["what"] = ""
	return rush if not rush["what"] in ["", "blind"] else {}


static func _misses(game: LiveGame, man: LiveGame.Man) -> bool:
	return game._rng.randf() < clampf(BLIND - 0.18 * man.decides, 0.0, 0.5)


## In alone: a shot or a deke. He does what he is better at, and the clever ones know what that is.
static func _choose(game: LiveGame, man: LiveGame.Man) -> void:
	var rush := man.rush
	if _misses(game, man):
		rush["what"] = "blind"
		return
	var knows := clampf(1.0 + 0.6 * man.decides, 0.2, 2.0)
	# A goalie who has to move is easier to beat than one who can stand and wait, and the clever ones know that too.
	var dekes := 0.5 + 0.15 * man.decides + (man.hands - man.shooting) * 0.015 * knows
	if game._room(man) < 2.5:
		# Somebody is right behind him: no time for much.
		dekes -= 0.2
	rush["what"] = "deke" if game._rng.randf() < clampf(dekes, 0.05, 0.9) else "shoot"
	rush["side"] = signf(man.pos.y) if absf(man.pos.y) > 1.0 else (1.0 if game._rng.randf() < 0.5 else -1.0)
	rush["from"] = clampf(SHOOTS_FROM - 1.3 * man.decides + game._rng.randfn(0.0, 0.8), 3.5, 11.0)
	rush["early"] = clampf(1.0 + game._rng.randfn(0.0, 0.2 * exp(-0.8 * man.decides)), 0.4, 1.5)
	rush["cut"] = CUTS_AT + game._rng.randfn(0.0, 0.4 * exp(-0.6 * man.decides))


## Who of the other side is nearer the net than he is, by more than `than` metres. (Less than 0 for further away.)
static func _between(game: LiveGame, man: LiveGame.Man, than: float) -> Array[LiveGame.Man]:
	var net := game.net_of(1 - man.side)
	var mine := man.pos.distance_to(net)
	var found: Array[LiveGame.Man] = []
	for other in game.sides[1 - man.side].on:
		if other.role != "G" and other.down <= 0.0 and other.pos.distance_to(net) < mine + than:
			found.append(other)
	return found


## The mate who is up there with him, on the other side of the one defender and free.
static func _other_man(game: LiveGame, man: LiveGame.Man, guard: LiveGame.Man) -> LiveGame.Man:
	var forward := game.dir(man.side)
	for mate in game.sides[man.side].on:
		if mate == man or mate.role == "G" or mate.down > 0.0 or mate.bare:
			continue
		if (mate.pos.x - man.pos.x) * forward > -6.0 and absf(mate.pos.y - man.pos.y) > 2.5 and LiveSense.cover_of(game, mate, mate.pos) > (1.2 if guard.pos.distance_to(mate.pos) < 3.0 else 2.0):
			return mate
	return null


## Where he skates with it, or INF when there is nothing special to do. The pace is a share of his top speed.
static func way(game: LiveGame, man: LiveGame.Man, rush: Dictionary) -> Vector3:
	var forward := game.dir(man.side)
	var net := game.net_of(1 - man.side)
	var gap := (net.x - man.pos.x) * forward
	match rush.get("what", ""):
		"shoot":
			# A little to one side, so the goalie has to follow him.
			var side: float = rush["side"]
			return Vector3(net.x - forward * 2.5, side * 3.0 if gap > float(rush["from"]) + 6.5 else -side * 2.6, 0.9 if gap > 18.0 else 0.7)
		"deke":
			# Toward one post, and then across to the other.
			var side: float = rush["side"]
			if gap > float(rush["cut"]):
				return Vector3(net.x - forward * 3.2, side * COMES_IN, 0.88 if gap > 18.0 else 0.68)
			return Vector3(net.x - forward * 2.8, -side * 3.2, 0.75)
		"two":
			# Wide, so that the defender can't take both, and not so fast that his mate is left behind.
			var mate: LiveGame.Man = rush["mate"]
			var behind := (man.pos.x - mate.pos.x) * forward
			return Vector3(net.x - forward * 3.5, signf(man.pos.y) * minf(absf(man.pos.y), 3.5), clampf(0.92 - 0.12 * maxf(behind - 0.5, 0.0) * clampf(1.0 + 0.5 * man.decides, 0.2, 1.6), 0.6, 0.92))
	return Vector3.INF


## Near the goalie he has it on his blade and not a stride ahead of him, so that he can shoot when he wants to.
static func keeps_it_close(game: LiveGame, man: LiveGame.Man) -> bool:
	return man.rush.get("what", "") in ["shoot", "deke", "two"] and man.rush.get("got", -1.0) == man.got_at \
			and man.pos.x * game.dir(man.side) > LiveGame.GOAL_LINE - 20.0


## What he does now. True when it is decided here, also when that is to go on skating.
static func decides(game: LiveGame, man: LiveGame.Man, rush: Dictionary) -> bool:
	if rush.is_empty():
		return false
	man.think_at = game.clock + 0.05
	var forward := game.dir(man.side)
	var net := game.net_of(1 - man.side)
	var gap := (net.x - game.puck_at().x) * forward
	var caught := game._room(man) < CAUGHT
	# A quick release gets it away sooner, so he waits that much longer.
	var needs := GETS_AWAY - (man.player.rating("quick_release") - 70.0) * ShotChoice.RELEASE
	var gets_away: float = float(rush.get("early", 1.0)) * needs * absf(man.vel.x)
	match rush["what"]:
		"once":
			rush["what"] = ""
			_shoots(game, man, "once")
		"shoot":
			# It takes him a moment to get it away, and he is moving all the while.
			if gap - gets_away < float(rush["from"]) or caught and gap < 9.0:
				_shoots(game, man, "shoot")
		"deke":
			var goes_across := man.vel.y * -float(rush["side"])
			var closer := gap - gets_away
			if closer < FINISHES and goes_across > 1.0 or closer < FINISHES - 1.2 or caught and gap < 7.0:
				_shoots(game, man, "deke")
		"two":
			if gap > float(rush["from"]) + 2.5 and not caught:
				return true
			var mate: LiveGame.Man = rush["mate"]
			var to := mate.pos + mate.vel * 0.4
			var open := LiveSense.lane(game, man, to)
			var off := 0.03 * exp(-0.8 * man.decides)
			var across := open * game.chance_from(to, man.side) * ACROSS + game._rng.randfn(0.0, off)
			var mine := game.chance_from(game.puck_at(), man.side) * game._shot_lane(game.puck_at(), man.side) + game._rng.randfn(0.0, off)
			if open > 0.4 and across > mine and to.x * forward < LiveGame.GOAL_LINE - 1.0:
				game._set_to(man, "pass", mate, 0.21)
				_count(game, "rush_across")
				man.rush["gave"] = true
			elif gap - gets_away < float(rush["from"]) - 1.5 and mine > 0.05 or gap - gets_away < 3.0:
				_shoots(game, man, "two")
	return true


## Whether he has the puck and a plan for it: in alone, or two against one.
static func has_plan(man: LiveGame.Man) -> bool:
	return not without and man.rush.get("got", -1.0) == man.got_at and not man.rush.get("what", "") in ["", "blind"]


## Whether the shot he takes is the end of such a rush.
static func is_shot(man: LiveGame.Man) -> bool:
	return not without and man.rush.get("got", -1.0) == man.got_at and man.rush.get("shoots", "") != ""


static func _shoots(game: LiveGame, man: LiveGame.Man, why: String) -> void:
	man.rush["shoots"] = why
	game._set_to(man, "shoot", null, LEAD)
	_count(game, "rush_" + why)


static func _count(game: LiveGame, what: String) -> void:
	game.stats[what] = int(game.stats.get(what, 0)) + 1


## The second man of a two on one goes to the far post, level with the puck and with his stick free for it.
static func goes_with(game: LiveGame, man: LiveGame.Man, there: Vector2) -> Vector2:
	var by := game.owner
	if without or by == null or by == man or by.rush.get("what", "") != "two" or by.rush.get("got", -1.0) != by.got_at or by.rush.get("mate") != man:
		return there
	if game._rng.randf() < clampf(0.15 - 0.15 * man.places, 0.0, 0.5):
		return there
	var forward := game.dir(man.side)
	return Vector2(minf(by.pos.x * forward + 2.0, LiveGame.GOAL_LINE - 3.0) * forward, -signf(by.pos.y) * 2.8)


## Two against one, he gets the pass across with the goalie still on his way: he knew before it came that he would shoot. How many know is IQ.
static func at_once(game: LiveGame, man: LiveGame.Man, from: LiveGame.Man) -> void:
	if without or from == null or from == man or from.side != man.side or not from.rush.get("gave", false) or from.rush.get("got", -1.0) != from.got_at or game.chance_from(man.pos, man.side) < 0.1 or absf(from.pos.y - man.pos.y) < 2.5:
		return
	if _room_in_front(game, man) and game._rng.randf() < clampf(0.6 + 0.35 * man.decides, 0.1, 0.97):
		man.rush = {"got": man.got_at, "what": "once"}
		man.think_at = game.clock + 0.05


static func _room_in_front(game: LiveGame, man: LiveGame.Man) -> bool:
	return game._shot_lane(man.pos, man.side) > 0.6


## Where he puts it. Alone with the goalie he has time to pick a corner, high as often as low. Who doesn't think of it shoots at
## the net as anywhere else.
static func aims(game: LiveGame, man: LiveGame.Man, aim: Vector3, usual: float) -> Vector3:
	if without or man.rush.get("got", -1.0) != man.got_at or man.rush.get("shoots", "") == "":
		return aim
	man.keeps_low = false
	if game._rng.randf() < clampf(0.6 + 0.35 * man.decides, 0.1, 0.97):
		aim.z = game._rng.randf_range(0.64, 0.78)
		aim.y = game._rng.randf_range(0.85, 1.05) if game._rng.randf() < 0.65 else game._rng.randf_range(0.1, 0.3)
	aim.z = absf(aim.z) * open_side(game, man, usual)
	return aim


## Which side of the net he goes for: the one the goalie has left open, seen from the puck. Alone with him he has time to look.
## In a crowd, or without the head for it, he goes by where the goalie stands in his net.
static func open_side(game: LiveGame, man: LiveGame.Man, usual: float) -> float:
	if without or man.rush.get("got", -1.0) != man.got_at or man.rush.get("shoots", "") == "" \
			or game._rng.randf() > clampf(0.7 + 0.25 * man.decides, 0.2, 0.98):
		return usual
	var net := game.net_of(1 - man.side)
	var from := game.puck_at()
	var goalie := game.sides[1 - man.side].goalie
	var along := clampf((goalie.pos.x - from.x) / (net.x - from.x), 0.0, 1.0) if absf(net.x - from.x) > 0.1 else 1.0
	var off := lerpf(from.y, net.y, along) - goalie.pos.y
	return signf(off) if absf(off) > 0.03 else usual
