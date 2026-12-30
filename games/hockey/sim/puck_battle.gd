class_name PuckBattle
extends RefCounted
## One against one: a puck carrier meets a defender, and one of them wins. GameSim calls this where it happens: under a
## forecheck in his own end, at the other blue line, in tight in their end, and alone against the goalie. It is his hands
## (puck handling, with his skating and his sense) against that defender's stick (Stick Checking, with his defense, his
## sense and his reach).
##
## The carrier beats his man clean, is held up, or is stripped. A beaten defender sometimes hooks or trips him. Whoever
## beats a man gets room: he carries it in, or walks in and shoots. The shot itself, the save and the rebound are GameSim's
## own, with the same formulas as any other shot.
##
## The odds are the same whether anyone watches. With the rule "dekes" at 0 none of it happens and the game is played as it
## was before Stick Checking existed.

## How a meeting ends. NONE is no meeting, and FOULED one that ended with a penalty.
enum {NONE, BEATEN, HELD, STRIPPED, FOULED}
## Where they meet.
enum {BREAKOUT, ENTRY, ATTACK}
## A shot that comes out of one: past a defender, or alone against the goalie.
enum {NO_DEKE, PAST, ALONE}
## Places in Skater.duel: his hands with the puck, his stick without it, how often he takes a man on, and how close to
## the edge he plays when he is beaten.
enum {HANDS, STICK, DARE, EDGE}

const NAMES: Array[String] = ["", "beaten", "held", "stripped", "fouled"]
const PLACES: Array[String] = ["breakout", "entry", "attack"]
const MOVES: Array[String] = ["", "past", "alone"]

## How often the one with the puck is met, by place, for usual players: a share of the possessions there.
const MEETINGS: Array[float] = [0.0625, 0.08, 0.0475]
## Between usual players: how often the carrier beats his man clean, and how often he is stripped. The rest is held up.
## Over a league both happen more often than this, about 0.60 and 0.13, 0.33 and 0.17, 0.24 and 0.27, because most
## meetings aren't between equals.
const BEATS: Array[float] = [0.50, 0.24, 0.172]
const STRIPS: Array[float] = [0.12, 0.125, 0.198]
## This many points of hands above the stick in front of him multiply his odds of beating it by e, and divide the odds of
## being stripped by as much.
const POINTS := 7.5
const MOST_GAP := 1.2
## How far the hands of those who carry the puck usually are above the sticks they meet, by place, so that the odds above
## are for usual players. Whoever carries it is the best with it, and in his own end it is a defenseman against a forward.
const USUAL_GAP: Array[float] = [0.6, 0.5, 3.2]
## Who steps up to him: how likely a forward and a defenseman are, by place.
const STEPS_UP: Array[Vector2] = [Vector2(1.0, 0.12), Vector2(0.3, 1.0), Vector2(0.5, 1.0)]
## What goes into his hands and his stick, as shares of a rating.
## Reading the play counts in both, so that decision making matters most here too.
const HANDS_FROM := {"puck_handling": 0.46, "offensive_iq": 0.20, "skating": 0.09, "acceleration": 0.13}
const STICK_FROM := {StickSkill.KEY: 0.46, "defensive_iq": 0.30, "defense": 0.08, "skating": 0.03, "acceleration": 0.03}
## Points for sense a whole step (twenty points) above the usual, in each of the two parts that count.
const SENSE := 2.4
## Points for each centimetre of height above the usual: a long stick reaches further. It is 0, switched off, because height
## is part of a player's looks, and looks never change how a game goes (see PlayerRandomizer and player_tests).
const REACH := 0.0
const USUAL_HEIGHT := 185.0
## Points off for legs that are spent.
const TIRED := 9.0
## How much more often he takes a man on for a "creative" lean at its highest, and for each ten points of puck handling.
const DARE_STYLE := 0.7
const DARE_HANDS := 0.20
## A hard forecheck meets more breakouts, and penalty killers stay back.
const CHASED := 0.6
const SHORT := 0.4
## With a man more a team passes around its opponents instead of taking them on.
const UP_A_MAN := 0.5
## How often a defender takes a penalty for it: when he is beaten, and when he isn't.
const FOUL_BEATEN := 0.024
const FOUL_HELD := 0.004
const FOULS: Array[String] = ["hooking", "tripping", "holding"]
## Beaten at the blue line: how often it is a rush, how much better the chance, and how often he is in alone.
const RUSH := 0.62
const ROOM := 0.12
const BREAKAWAY := 0.08
## A puck stripped at the blue line sends the thief in alone this often.
const COUNTER := 0.03
## Stripped deep in his own end, the others have it in front of his net.
const DEEP_CHANCE := 1.30
## Whoever beats the forechecker has an easier way over the next blue line, for this many seconds.
const FREE_ENTRY := 1.14
const FREE_FOR := 9.0
## Held up at the blue line he seldom still carries it in.
const HELD_CONTROL := 0.35
## How good a chance alone against the goalie is, next to a usual one from right in front.
const ALONE_CHANCE := 2.4
## Past a man in their end he shoots from the slot, or goes all the way to the crease.
const TO_CREASE := 0.30
const PAST_ROOM := 1.05
## How often he takes the shot himself. Otherwise he has drawn someone to him and a teammate is open: a better chance by this much.
const OWN_SHOT := 0.35
const SET_UP := 0.28
## How much of the usual chance to block a shot is left, for a usual shot, past a man and alone.
const BLOCKS: Array[float] = [1.0, 0.8, 0.0]
## Going around the goalie instead of shooting: how often alone for a usual player, and how much of that in tight.
const AROUND := 0.28
const AROUND_TIGHT := 0.5
## What finishes a move around the goalie: shares of his hands and his shot, and how far hands are usually below shots.
const FINISH_HANDS := 0.6
const USUAL_FINISH := 1.5
## A goalie who comes out to meet shooters has further to go back.
const CHALLENGED := 0.12
## What the rest of the game is turned down by so that a league keeps its numbers: penalties, takeaways and giveaways that
## come from somewhere else.
const OTHER_FOULS := 0.90
const OTHER_TAKEAWAYS := 0.31
const OTHER_GIVEAWAYS := 1.065
## And how good every other chance is. What a league gains from dekes, it loses in ordinary shots.
const OTHER_CHANCES := 0.925
## And how often an attack that isn't a meeting gets a shot away. A man who is held up in their end doesn't shoot.
const OTHER_ATTEMPTS := 1.015
## And how much every other edge of one line over another counts. One against one decides more now, so that the rest
## decides a little less and good teams are no further ahead of poor ones than before.
const OTHER_EDGES := 0.855
## Defensemen seldom try it in their end, or get away alone.
const FROM_THE_POINT := 0.5
## What Stick Checking takes over from checking in the two things a whole line does without the puck, per point.
const PRESS := 0.18
const GUARD := 0.10
## How much more often ten points of it take the puck off someone who simply lost it.
const STEALS := 0.45
## Poor hands lose pucks nobody took: how much more often for each ten points.
const FUMBLES := 0.25
## A shootout: the usual chance, and how far a deke is usually below a shot for those who choose it.
const SHOOTOUT := 3.3
const SHOOTOUT_DEKE := 4.0


## How much of it there is: the rule "dekes", where 1 is the usual and 0 none at all.
static func scale(rules: Dictionary) -> float:
	return clampf(float(rules.get("dekes", 1.0)), 0.0, 3.0)


# --- Getting ready ---

## Works out what a skater brings to a meeting, and lets his stick count for his line. `night` is how much better or worse
## than usual he is tonight.
static func apply(skater: GameSim.Skater, rules: Dictionary, night: float) -> void:
	if scale(rules) <= 0.0:
		return
	var player := skater.player
	var group := player.group()
	var stick := player.rating(StickSkill.KEY)
	var sense := skater.sense
	var hands := 70.0 * 0.12 + night + SENSE * (sense[HockeySense.DECISIONS] + sense[HockeySense.COMPOSURE])
	for key: String in HANDS_FROM:
		hands += player.rating(key) * float(HANDS_FROM[key])
	var with_stick := 70.0 * 0.10 + night * 0.5 + SENSE * (sense[HockeySense.ANTICIPATION] + sense[HockeySense.PLACES])
	for key: String in STICK_FROM:
		with_stick += player.rating(key) * float(STICK_FROM[key])
	with_stick += (float(player.looks.get("height", USUAL_HEIGHT)) - USUAL_HEIGHT) * REACH
	var dare := clampf(exp(DARE_STYLE * player.tendency("risk") + DARE_HANDS * (player.rating("puck_handling") - 75.0) / 10.0), 0.4, 2.0)
	skater.duel = Vector4(hands, with_stick, dare, clampf(skater.weights[GameSim.FOUL], 0.3, 3.0))
	var over := stick - player.rating("checking")
	skater.press += PRESS * over
	skater.guard += GUARD * over
	var weights := skater.weights
	weights[GameSim.STEAL] *= exp(STEALS * (stick - 70.0 - float(StickSkill.USUAL[group])) / 10.0)
	skater.weights = weights


# --- Meeting ---

## The chance that the one with the puck is met this time.
static func meeting(carrier: GameSim.Skater, us: GameSim.Bench, them: GameSim.Bench, where: int, often: float) -> float:
	var chance := MEETINGS[where] * often
	match where:
		BREAKOUT:
			chance *= exp(CHASED * them.habits[StyleEffects.CHASE]) * sqrt(carrier.duel[DARE])
			if them.mode.ends_with("kill"):
				chance *= SHORT
		ENTRY:
			chance *= carrier.duel[DARE]
			if us.ice.size() < them.ice.size():
				chance *= SHORT
		ATTACK:
			var dare := 0.0
			for skater in us.ice:
				dare += skater.duel[DARE]
			chance *= dare / us.ice.size()
			if us.ice.size() < them.ice.size():
				chance *= SHORT
			elif us.ice.size() > them.ice.size():
				chance *= UP_A_MAN
	return minf(chance, 0.6)


## Who takes a man on in their end: those who like to, among those who have the puck most.
static func pick_carrier(skaters: Array[GameSim.Skater], rng: RandomNumberGenerator) -> GameSim.Skater:
	var total := 0.0
	for skater in skaters:
		total += skater.weights[GameSim.CARRY] * skater.duel[DARE] * (FROM_THE_POINT if skater.is_defender else 1.0)
	var roll := rng.randf() * total
	for skater in skaters:
		roll -= skater.weights[GameSim.CARRY] * skater.duel[DARE] * (FROM_THE_POINT if skater.is_defender else 1.0)
		if roll < 0.0:
			return skater
	return skaters[-1]


## Who steps up to him.
static func pick_defender(skaters: Array[GameSim.Skater], where: int, rng: RandomNumberGenerator) -> GameSim.Skater:
	var odds := STEPS_UP[where]
	var total := 0.0
	for skater in skaters:
		total += odds.y if skater.is_defender else odds.x
	var roll := rng.randf() * total
	for skater in skaters:
		roll -= odds.y if skater.is_defender else odds.x
		if roll < 0.0:
			return skater
	return skaters[-1]


## How far his hands are above that stick, in steps of POINTS. Tired legs lose.
static func gap(carrier: GameSim.Skater, defender: GameSim.Skater, where: int) -> float:
	var hands := carrier.duel[HANDS] - (1.0 - carrier.energy) * TIRED
	var stick := defender.duel[STICK] - (1.0 - defender.energy) * TIRED
	return clampf((hands - stick - USUAL_GAP[where] + SkillEffects.in_battle(carrier, defender, where)) / POINTS, -MOST_GAP, MOST_GAP)


## The odds of a meeting: (beaten clean, stripped). The rest is held up.
static func odds(carrier: GameSim.Skater, defender: GameSim.Skater, where: int) -> Vector2:
	var ahead := gap(carrier, defender, where)
	var found := Vector2(BEATS[where] * exp(ahead), STRIPS[where] * exp(-ahead))
	var both := found.x + found.y
	return found * (0.94 / both) if both > 0.94 else found


## Decides one: BEATEN, HELD or STRIPPED.
static func decide(carrier: GameSim.Skater, defender: GameSim.Skater, where: int, rng: RandomNumberGenerator) -> int:
	var chances := odds(carrier, defender, where)
	var roll := rng.randf()
	if roll < chances.x:
		return BEATEN
	return STRIPPED if roll < chances.x + chances.y else HELD


## The chance that the defender takes a penalty over it.
static func foul(defender: GameSim.Skater, how: int) -> float:
	return (FOUL_BEATEN if how == BEATEN else FOUL_HELD) * defender.duel[EDGE]


# --- What comes of it ---

## How often a puck that was simply lost is his giveaway: poor hands fumble more.
static func fumbles(carrier: GameSim.Skater) -> float:
	return OTHER_GIVEAWAYS * exp(-FUMBLES * (carrier.duel[HANDS] - 76.0) / 10.0) * carrier.fumbling


## Whether he goes around the goalie instead of shooting. Those with better hands than shots do, and those who dare.
static func goes_around(shooter: GameSim.Skater, deke: int, kind: String, rng: RandomNumberGenerator) -> bool:
	if deke == NO_DEKE or kind != "crease":
		return false
	var chance := AROUND * sqrt(shooter.duel[DARE]) * exp((shooter.duel[HANDS] + USUAL_FINISH - shooter.shot) / 14.0)
	return rng.randf() < clampf(chance, 0.08, 0.9) * (1.0 if deke == ALONE else AROUND_TIGHT)


## What he finishes with: his shot, or mostly his hands when he goes around the goalie.
static func finish(shooter: GameSim.Skater, around: bool) -> float:
	return (shooter.duel[HANDS] + USUAL_FINISH) * FINISH_HANDS + shooter.shot * (1.0 - FINISH_HANDS) if around else shooter.shot


## How much better the chance is for it.
static func danger(deke: int, around: bool, them: GameSim.Bench) -> float:
	if deke == NO_DEKE:
		return OTHER_CHANCES
	var better := PAST_ROOM if deke == PAST else 1.0
	if around and not them.goalie_out:
		better *= 1.0 + CHALLENGED * them.challenge
	return better


# --- Shootouts ---

## Whether he dekes in a shootout, which is whatever he does best.
static func dekes_in_shootout(shooter: Player) -> bool:
	return _shootout_hands(shooter) > shooter.rating("shooting")


static func _shootout_hands(shooter: Player) -> float:
	return shooter.rating("puck_handling") * 0.75 + shooter.legs() * 0.25 + 3.0 * shooter.tendency("risk") - SHOOTOUT_DEKE


## How good he is in a shootout, for choosing who goes.
static func shootout_skill(shooter: Player) -> float:
	return maxf(_shootout_hands(shooter), shooter.rating("shooting"))


## The chance that he scores on his attempt.
static func shootout_chance(shooter: Player, goalie: Player) -> float:
	if not dekes_in_shootout(shooter):
		return SimMath.goal_chance(shooter, goalie, SHOOTOUT)
	var stops := Goaltending.skill(goalie, Goaltending.AROUND)
	var chance := SimMath.AVERAGE_GOAL_CHANCE * SHOOTOUT * SimMath.edge(_shootout_hands(shooter), stops, 0.012) * (1.0 + CHALLENGED * goalie.tendency("challenge"))
	return clampf(chance, 0.005, 0.6)
