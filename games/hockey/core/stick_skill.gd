class_name StickSkill
extends RefCounted
## Stick Checking: what a skater does to a puck carrier with his stick. Poke checks, lifting a stick, stripping the puck
## and closing a passing lane. It is a rating like the others, from 20 to 99, and PuckBattle says what it does in a game.
##
## Players from before it existed get a value worked out from what is known about them, the same one every time.

const KEY := "stick_checking"
const LOWEST := 20
const HIGHEST := 99
## Where it usually is next to a skater's other ratings, like checking: lower for forwards, higher for defensemen.
const USUAL := {"F": -4.8, "D": 2.7}
## Points for each point a rating stands out from the player's others. Whoever defends well usually has a good stick, good
## hands help, and a shooter's stick is for shooting.
const FROM_RATINGS := {"defense": 0.36, "puck_handling": 0.14, "skating": 0.08, "shooting": -0.22, "checking": -0.06}
## Points for a tendency at 100 instead of 50. Whoever "uses his stick" instead of hitting has learned to.
const FROM_STYLE := {"physical": -5.0, "discipline": 1.5, "forecheck": 1.5, "block": 1.0, "fight": -1.5}
## Points for each point of anticipation above the usual.
const FROM_ANTICIPATION := 0.12
## How much players who are alike in everything else still differ, in points.
const SPREAD := 4.6


static func has(player: Player) -> bool:
	return player.ratings.has(KEY)


## What a skater like him usually has, before what sets him apart.
static func expected(player: Player) -> float:
	var known := Tendencies.stand_out(player)
	var count := 0
	var level := 0.0
	var usual: Dictionary = Tendencies.USUAL[player.group()]
	for key: String in usual:
		level += player.rating(key) - float(usual[key])
		count += 1
	var value: float = level / count + float(USUAL[player.group()])
	for skill: String in FROM_RATINGS:
		value += float(FROM_RATINGS[skill]) * float(known[skill])
	for habit: String in FROM_STYLE:
		value += float(FROM_STYLE[habit]) * player.tendency(habit)
	if player.sense.has("anticipation"):
		value += FROM_ANTICIPATION * (float(player.sense["anticipation"]) - Sense.USUAL)
	return value


## Gives a skater the rating if he has none. `key` is who he is, such as his name and id: the same one always gives the
## same value, and none of the game's own luck is used.
static func fill(player: Player, key: String) -> void:
	if player.is_goalie() or has(player):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = PlayerRandomizer.seed_from("%s/%s" % [key, KEY])
	player.set_rating(KEY, clampi(roundi(expected(player) + rng.randfn(0.0, SPREAD)), LOWEST, HIGHEST))


## The key for someone who is only known by name, as in an old save.
static func name_key(player: Player) -> String:
	return "%s/%s/%d" % [player.full_name(), player.position, player.id]

