class_name BodyPlay
extends RefCounted
## What a skater's height and weight do for him on the ice, and what they cost him. Pure maths, worked out once a game.
##
## His ratings say how strong, quick and steady he is, and they decide the most. This is only what the same ratings feel like in
## a bigger or a smaller body. Every step up in size gives something and takes something, so that no size is simply the
## best one, and somebody of the league's usual size plays exactly as his ratings say.
##
## How hard a body is to move, and how hard it hits, comes from its weight alone and is in Contact already. What
## his age does to his legs and his strength is only read here, see AgeCurve: no rating is ever changed by it.

## The usual skater, in centimetres and kilograms.
const USUAL_HEIGHT := 186.0
const USUAL_WEIGHT := 90.0
## Muscles grow with the square of a body's size and its weight with the cube, so a heavy man has less push for every kilogram. How
## much weight takes from speeding up, stopping and turning, and height from turning, as powers.
const PUSH := -0.30
const STOP := -0.15
const TURN := Vector2(-0.45, -0.18)
## Turning the body itself: a long, heavy one takes longer to come round.
const SPIN := Vector2(-0.9, -0.25)
## What edge work adds to his turns at 29 points above how he skates otherwise, or takes away.
const EDGES := 0.08
## How much quicker each point of agility brings him round, how far that goes either way, and how much of it is his edge work on its own.
## Somebody of the league's usual agility turns as fast as everybody did before.
const AGILE := 0.016
const AGILE_ENDS := Vector2(0.6, 1.4)
const AGILE_EDGES := 0.3
const USUAL_AGILITY := 74.0

## How much further each centimetre of height reaches, as a share of a usual reach: a longer arm on a longer stick.
const REACH := 0.0105
## A long stick is slower to move and to swing.
const LONG_STICK := -0.7
const SWING := 0.6
## What a centimetre of leverage and a kilogram behind it add to a shot, in m/s.
const LEVER := 0.035
const BEHIND_IT := 0.015
## How much easier a tall body tips over, for its height, and how much harder a stocky one, for its build.
const TIPS := 0.9
const STOCKY := -0.45
## How much of a check lands: there is less of a small man to catch square. And how much of a shooting lane a body fills.
const CATCHES := Vector2(0.6, 0.3)
const FILLS := Vector2(0.5, 0.25)
## How much sooner a tough one is himself again after a check that did not put him down, for twenty points more than the rest of him.
const SHRUGS := -0.25
## A heavy body burns more in a shift.
const BURNS := -0.3

## Speeding up, stopping and turning, against somebody of the usual size.
var skates := Vector3.ONE
var spin := 1.0
var reach := 1.0
var stick_speed := 1.0
var swing := 1.0
## Added to how hard he shoots, in m/s.
var shot := 0.0
var tips := 1.0
var target := 1.0
var width := 1.0
## How long a check rattles him. LiveGame.FIX "tough" switches it.
var shrugs := 1.0
## How long he goes in a shift before it shows.
var wind := 1.0
## What his age gives his first step and his speed, or takes from them, in points of the ratings.
var first_step := 0.0
var legs := 0.0
var _balance := 70.0
var strength := 70.0
## How much better than his checking as a whole he lines somebody up, and how much harder he hits.
var accuracy := 0.0
var power := 0.0


static func of(player: Player) -> BodyPlay:
	var body := BodyPlay.new()
	if player.is_goalie():
		return body
	var cm := clampf(float(player.looks.get("height", USUAL_HEIGHT)), 160.0, 212.0)
	var kg := clampf(AgeCurve.weight(player), 60.0, 130.0)
	var tall := cm / USUAL_HEIGHT
	var heavy := kg / USUAL_WEIGHT
	var edges := 1.0 + clampf((player.rating("edge_work") - (player.rating("skating") + player.rating("acceleration")) * 0.5) / 29.0, -1.0, 1.0) * EDGES
	body.skates = Vector3(pow(heavy, PUSH), pow(heavy, STOP), _both(tall, heavy, TURN) * edges)
	body.spin = _both(tall, heavy, SPIN)
	body.reach = 1.0 + (cm - USUAL_HEIGHT) * REACH
	body.stick_speed = pow(tall, LONG_STICK)
	body.swing = pow(tall, SWING)
	body.shot = (cm - USUAL_HEIGHT) * LEVER + (kg - USUAL_WEIGHT) * BEHIND_IT
	body.tips = pow(tall, TIPS) * pow(heavy / (tall * tall), STOCKY)
	body.target = _both(tall, heavy, CATCHES)
	body.width = _both(tall, heavy, FILLS)
	body.wind = Stamina.lasts(Stamina.of(player)) * pow(heavy, BURNS)
	body._balance = player.rating("balance") + AgeCurve.tilt("balance", player.age)
	body.strength = player.rating("strength") + AgeCurve.tilt("strength", player.age)
	body.first_step = AgeCurve.tilt("acceleration", player.age)
	body.legs = AgeCurve.tilt("skating", player.age)
	body.accuracy = player.rating("checking_accuracy") - player.rating("checking")
	body.power = player.rating("checking_power") - player.rating("checking") + AgeCurve.tilt("checking_power", player.age)
	if Skills.is_split(player):
		body.shrugs = exp(SHRUGS * float(LiveGame.FIX.get("tough", 0.0)) * SkillEffects.edge(player, "toughness"))
	return body


## How good he is at turning, on the scale of the ratings: his agility, and among men with the same agility his edge work.
static func agility(player: Player) -> float:
	return lerpf(player.rating("agility"), player.rating("edge_work"), AGILE_EDGES)


## How much quicker than usual that brings him round.
static func turns(agile: float) -> float:
	return clampf(exp((agile - USUAL_AGILITY) * AGILE), AGILE_ENDS.x, AGILE_ENDS.y)


static func _both(tall: float, heavy: float, powers: Vector2) -> float:
	return pow(tall, powers.x) * pow(heavy, powers.y)


## How steady he is on his feet when somebody runs into him, from 0 to 99: his balance most of all, his strength, and how he skates and
## checks tonight.
func feet(skate: float, checking: float) -> float:
	return _balance * 0.45 + strength * 0.3 + (skate + checking) * 0.125


## The same for keeping the puck through a check, where being strong helps as well.
func holds(skate: float, checking: float) -> float:
	return _balance * 0.35 + strength * 0.4 + (skate + checking) * 0.125
