class_name ShotChoice
extends RefCounted
## How a man shoots once he means to, in a game played live: what kind of shot, how long it takes him, where he puts it, and
## how good he is at that kind. Also how readily he shoots from each place, and the men in front of the net who get a stick on
## a shot. It only ever chooses: the blade, the puck and the goalie do the rest as they always do.
##
## Meant to come out like the NHL of 2024-25 (50 games of its play by play): about half of the shots on goal are wrist shots, a
## quarter snap shots, a ninth slap shots, a thirteenth backhands and a twelfth tipped. Half are taken from more than ten metres.

## Leaves all of this out. Only for finding out what it does.
static var without := false

## How long from deciding on it to the puck leaving, in seconds, with a middling release. The motion strikes at 0.35.
const TAKES := {"wrist": 0.35, "snap": 0.27, "slap": 0.45}
const STRIKES_AT := 0.35
## Seconds less for each point of quick release over 70.
const RELEASE := 0.0022
## A pass this fresh he can shoot straight away, in seconds since he got it.
const FRESH := 0.45
## How hard a snap shot goes against a wrist shot, and how much further it strays.
const SNAPS := 0.97
const SNAP_WILD := 1.12
## How near its place the puck has to lie for a slap shot, in metres, and how long he tries to get it there, in seconds.
const LIES_WITHIN := 0.27
const SETS_IN := 0.5
## How often he shoots a pass from outside without settling it first.
const ONCE := 0.35
## With less room than this he hasn't got the time for a slap shot, in metres.
const NEEDS_ROOM := 2.6

## From how far out the outside begins, and how much more he likes a shot from there than its chance alone says.
const OUTSIDE := 8.5
const FROM_OUTSIDE := 0.125
const FROM_POINT := 0.24
## In close he looks for something better than the first half chance, unless it is right in front.
const NEAR := 0.32

## How near the net a man has to be to tip one, how far the shot must have come, and how high it may be, in metres.
const TIPS_WITHIN := 6.0
const TIPS_FROM := 6.5
const TIPS_UNDER := 0.4
## How far in front of the net he stands, and from how far away he goes there.
const IN_FRONT := 2.9
const FRONT_FROM := 15.0
## How near his blade has to be to the puck's way, and how long he needs to see it, in seconds.
const TIP_TOUCH := 0.2
const TIP_SEES := 0.12


## The kind of shot. Sets man.kind and gives how long it takes him.
static func choose(game: LiveGame, man: LiveGame.Man, lead: float) -> float:
	man.once = game.clock - man.got_at < FRESH and man.fed
	if man.back_move:
		man.kind = "backhand"
		return lead
	var distance := game.puck_at().distance_to(game.net_of(1 - man.side))
	if without:
		man.kind = "slap" if distance > SkaterFigure.SLAP_RANGE else "wrist"
		return lead
	var room := game._room(man)
	var likes := (man.slap - man.wrist) * 0.01
	var slaps := 0.0
	if distance > 9.0 and not LiveRush.is_shot(man):
		# Nobody winds up for a slap shot when he is in alone.
		slaps = 0.75 * smoothstep(9.0, 17.0, distance) + likes + (0.3 if man.once else 0.0)
		if room < NEEDS_ROOM:
			# No time for a wind-up. The clever ones know it.
			slaps *= clampf(0.35 - 0.25 * man.decides, 0.05, 0.9)
	var release := man.player.rating("quick_release")
	var snaps := 0.15 + (release - 70.0) * 0.006 + (0.12 if room < 2.0 else 0.0) + (0.3 if man.once else 0.0)
	if game._rng.randf() < clampf(slaps, 0.0, 0.9):
		man.kind = "slap"
	elif game._rng.randf() < clampf(snaps, 0.08, 0.85):
		man.kind = "snap"
	else:
		man.kind = "wrist"
	return clampf(float(TAKES[man.kind]) - (release - 70.0) * RELEASE, 0.18, 0.5) + maxf(lead - STRIKES_AT, 0.0)


## Whether the puck lies right for his shot. For a slap shot it has to be where his blade will come down when it does, and not
## be running away from there. If he can't get it to lie still in time he takes a wrist shot instead.
static func is_set(game: LiveGame, man: LiveGame.Man) -> bool:
	if without or man.doing != "shoot" or man.kind != "slap" or man.back_move:
		return true
	var way := (game.net_of(1 - man.side) - man.pos).normalized()
	var there := way * 0.95 + way.orthogonal() * MatchDirector.BLADE.x
	var lies := game.puck_at() - man.pos + (game.puck_speed() - man.vel) * man.lead * 0.9
	if lies.distance_to(there) < LIES_WITHIN and man.facing.dot(way) > 0.8:
		return true
	if game.clock - man.swing_at > SETS_IN:
		man.kind = "wrist"
		man.lead = TAKES["wrist"]
		return true
	return false


## How good he is at this kind of shot tonight, as a rating.
static func accuracy(man: LiveGame.Man) -> float:
	if without:
		return man.shooting
	return man.player.rating("slap_accuracy" if man.kind == "slap" else "wrist_accuracy") + man.shooting - man.usual[4]


## How much further it strays than a wrist shot.
static func strays(man: LiveGame.Man) -> float:
	if without:
		return 1.0
	return (SNAP_WILD if man.kind == "snap" else 1.0) * 1.1


static func pace(man: LiveGame.Man) -> float:
	return SNAPS if man.kind == "snap" and not without else 1.0


## How likely he is to shoot from here each time he thinks, before his style and the bodies in the way are counted.
static func appetite(game: LiveGame, man: LiveGame.Man, usual: float, odds: float, lane: float) -> float:
	if without:
		return usual
	var distance := game.puck_at().distance_to(game.net_of(1 - man.side))
	if man.wants_once:
		man.wants_once = false
		return 1.0
	if odds < 0.02 or lane < 0.35:
		return usual
	if man.role in ["LD", "RD"] and distance > 13.0:
		return maxf(usual, FROM_POINT * lane)
	if distance > OUTSIDE:
		# In stride with the net in sight, before they close him down.
		return maxf(usual, FROM_OUTSIDE * lane * (1.0 + (man.wrist - 70.0) * 0.02))
	return usual * (1.0 if odds > 0.17 or distance < 3.0 else NEAR)


## Where he means to put it: which side, how near the post and how high.
static func aims(game: LiveGame, man: LiveGame.Man, aim: Vector3, distance: float, usual: float) -> Vector3:
	if without or man.role == "G":
		return aim
	man.keeps_low = false
	var head := clampf(0.6 + 0.3 * man.decides, 0.1, 0.96)
	var net := game.net_of(1 - man.side)
	var from := game.puck_at()
	var goalie := game.sides[1 - man.side].goalie
	var side := usual
	if game._rng.randf() < head * (1.0 if distance < 6.0 else 0.6) and absf(net.x - from.x) > 0.5:
		# The side that is open seen from the puck, not from the middle of the net.
		var along := clampf((goalie.pos.x - from.x) / (net.x - from.x), 0.0, 1.0)
		var off := lerpf(from.y, net.y, along) - goalie.pos.y
		if absf(off) > 0.03:
			side = signf(off)
	var picks := game._rng.randf() < head
	aim.z = side * (game._rng.randf_range(0.5, 0.78) if picks else game._rng.randf_range(0.1, 0.65))
	if distance > OUTSIDE:
		# From out there he makes sure of hitting the net.
		aim.z = side * (game._rng.randf_range(-0.4, 0.45) if man.kind == "slap" else game._rng.randf_range(-0.15, 0.5))
	var mate := _in_front(game, man)
	if distance > TIPS_FROM and mate and picks and not man.back_move:
		# Through people: low and hard, for a rebound or for the stick in front if the net is behind it.
		man.keeps_low = true
		aim.y = game._rng.randf_range(0.06, 0.22)
		var stick := game._blade(mate)
		if absf(stick.x - from.x) > 1.0:
			var through := from.y + (stick.y - from.y) * (net.x - from.x) / (stick.x - from.x) - net.y
			if absf(through) < 0.95:
				aim.z = through
	elif picks and distance < 7.0 and game._rng.randf() < 0.25:
		# Over his pads.
		aim.y = game._rng.randf_range(0.7, 1.02)
	return aim


## How much of the usual up and down there is in it: a shot along the ice is easy to keep there.
static func strays_up(man: LiveGame.Man) -> float:
	return 0.4 if man.keeps_low else 1.0


## The way a shot leaves his blade. A low one he keeps on the ice or just over it, instead of up and down again.
static func leaves(man: LiveGame.Man, goes: Vector3) -> Vector3:
	return Vector3(goes.x, goes.y * 0.35, goes.z) if man.keeps_low else goes


## Whoever of his own is nearest the front of the net, if anyone is there.
static func _in_front(game: LiveGame, man: LiveGame.Man) -> LiveGame.Man:
	var net := game.net_of(1 - man.side)
	var found: LiveGame.Man
	var nearest := TIPS_WITHIN
	for mate in game.sides[man.side].on:
		if mate != man and mate.role != "G" and not mate.bare and mate.down <= 0.0 and absf(mate.pos.x) < LiveGame.GOAL_LINE - 1.0 and mate.pos.distance_to(net) < nearest:
			nearest = mate.pos.distance_to(net)
			found = mate
	return found


## He gets a pass out there with the net in sight: he may let it go at once instead of settling it first. In close that is
## LiveRush's to say.
static func at_once(game: LiveGame, man: LiveGame.Man) -> void:
	if without or not man.fed or man.role == "G" or man.pos.x * game.dir(man.side) < LiveGame.BLUE + 1.0:
		return
	if game.chance_from(man.pos, man.side) >= 0.1 or game._shot_lane(man.pos, man.side) < 0.5 or game._room(man) < 1.5:
		return
	if game._rng.randf() < clampf(ONCE * float(man.shot["volume"]) + 0.1 * man.decides, 0.05, 0.7):
		man.think_at = game.clock
		man.wants_once = true


# --- In front of the net ---

## One of his own has it out there: the forward nearest the net gets in front of the goalie, in the way of his eyes and with
## his stick where the shot will come. True when that is what he does.
static func goes_in_front(game: LiveGame, man: LiveGame.Man) -> bool:
	var by := game.owner
	if without or by == null or by == man or by.side != man.side or by.role == "G" or man.role in ["G", "LD", "RD"] or man.bare:
		return false
	if LiveRush.has_plan(by):
		# On a two on one he has the far post to go to.
		return false
	var net := game.net_of(1 - man.side)
	var from := game.puck_at()
	var forward := game.dir(man.side)
	if from.x * forward < LiveGame.BLUE or from.distance_to(net) < (TIPS_FROM if by.doing == "shoot" else 10.0):
		return false
	var mine := man.pos.distance_to(net)
	if mine > FRONT_FROM:
		return false
	for mate in game.sides[man.side].on:
		if mate != man and mate != by and mate.role not in ["G", "LD", "RD"] and mate.pos.distance_to(net) < mine:
			return false
	# Beside the puck's way, so that his blade is on it and his body isn't.
	var way := (net - from).normalized()
	var out := (from - net).normalized()
	var facing := -way
	var there := net + out * IN_FRONT - facing.orthogonal() * MatchDirector.BLADE.x * 0.9 - facing * 0.4
	game._go(man, there, man.top())
	man.look = from - man.pos
	return true


## Whether he can get a stick on the shot that is on its way.
static func _may_tip(game: LiveGame, man: LiveGame.Man) -> bool:
	var shot := game._shot
	if without or shot.is_empty() or shot["settled"] or shot.has("tipped") or man.role == "G" or man.bare or man.down > 0.0 or man.leaving:
		return false
	var by: LiveGame.Man = shot["by"]
	return game.clock - float(shot["time"]) >= TIP_SEES and _is_there(game, man) \
			and man.facing.dot(game.puck_speed()) < 0.75 * game.puck_speed().length()


## Whether he is in front of the net for the shot one of his own has just taken from out there, and it hasn't gone by.
static func _is_there(game: LiveGame, man: LiveGame.Man) -> bool:
	var shot := game._shot
	if without or shot["settled"] or man.role == "G" or man.bare or man.down > 0.0 or man.leaving:
		return false
	var by: LiveGame.Man = shot["by"]
	if by == man or by.side != man.side:
		return false
	var net := game.net_of(1 - man.side)
	return man.pos.distance_to(net) < TIPS_WITHIN and (shot["from"] as Vector2).distance_to(net) > TIPS_FROM \
			and (man.pos.x - game.puck_at().x) * game.dir(man.side) > -1.0


## The shot is on its way past him: he stays where he is, facing it.
static func waits_for_it(game: LiveGame, man: LiveGame.Man) -> bool:
	if game._shot.is_empty() or not _is_there(game, man):
		return false
	man.want = man.vel * 0.5
	man.look = game.puck_at() - man.pos
	return true


## Where he holds his blade for it, or INF. His stick has to get there by itself.
static func tip_at(game: LiveGame, man: LiveGame.Man, rest: Vector2) -> Vector2:
	if not _may_tip(game, man):
		return Vector2.INF
	var at := game.puck_at()
	var meets := Geometry2D.get_closest_point_to_segment(rest, at, at + game.puck_speed() * 0.5)
	return meets if meets.distance_to(rest) < LiveGame.STICK_REACH and meets.distance_to(at) > 0.3 else Vector2.INF


## The puck passes his blade: he gets a piece of it or he doesn't. True when he turned it.
static func tips(game: LiveGame, man: LiveGame.Man, before: Vector2) -> bool:
	if not _may_tip(game, man) or game.puck.pos.y > TIPS_UNDER:
		return false
	var at := game.puck_at()
	var met := Geometry2D.get_closest_point_to_segment(man.stick, before, at)
	if met.distance_to(man.stick) > TIP_TOUCH:
		return false
	game._shot["tipped"] = true
	game.stats["tip_tries"] = int(game.stats.get("tip_tries", 0)) + 1
	var speed := game.puck_speed()
	var hands := man.hands
	if game._rng.randf() > clampf(0.7 + (hands - 70.0) * 0.008, 0.3, 0.95):
		return false
	var net := game.net_of(1 - man.side)
	# He turns it toward the net as well as he can.
	var better := clampf(speed.angle_to(Vector2(net.x, net.y + game._rng.randf_range(-0.75, 0.75)) - met), -0.3, 0.3)
	var goes := speed.rotated(better + game._rng.randfn(0.0, 0.13 * exp((70.0 - hands) * 0.015))) * game._rng.randf_range(0.6, 0.85)
	game.puck.pos = Vector3(met.x, game.puck.pos.y, met.y)
	game.puck.vel = Vector3(goes.x, clampf(game.puck.vel.y + game._rng.randfn(0.5, 1.4), -1.5, 4.0), goes.y)
	game._trail_via(before, met, before.distance_to(met) / maxf(before.distance_to(at), 0.001))
	game._why = "tip"
	var first: LiveGame.Man = game._shot["by"]
	game._shot = {"by": man, "settled": false, "from": met, "time": game.clock, "tipped": true, "kind": "tip"}
	game._last = man
	game.stats["tips"] = int(game.stats.get("tips", 0)) + 1
	game._note("tip", man.side, man, {"by": first.player.id, "distance": met.distance_to(net)})
	return true
