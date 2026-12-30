class_name Stamina
extends RefCounted
## How long a skater's legs last, from 1 to 99. It's shown with his ratings but doesn't count towards his overall.
##
## Nothing has to be saved for it: it comes from his name, his age and his skating, so the same player always has the same,
## in old saves too. A league or roster file can give a player another one, which then ages with him from there.

const MEANING := "Stamina: how slowly he tires, how fast he recovers on the bench and how long his shifts can be. It doesn't count towards his overall."
## What a usual player in the league has.
const USUAL := 72.0
## How far players are from that by nature, and how much good skaters have of it.
const SPREAD := 8.0
const SKATING := 0.15
const LIMITS := [25, 99]


static func of(player: Player) -> float:
	if player.is_goalie():
		return USUAL
	var value := 0.0
	if player.stamina_given > 0:
		value = player.stamina_given + at_age(player.age) - at_age(player.stamina_age)
	else:
		value = USUAL + 1.3 + nature(player) * SPREAD + (player.rating("skating") - 70.0) * SKATING + at_age(player.age)
	return float(clampi(roundi(value), LIMITS[0], LIMITS[1]))


## What he was born with, about -2 to 2. Four rolls together make most players ordinary and a few special.
static func nature(player: Player) -> float:
	var key := ("stamina/%s/%s" % [player.full_name(), player.position]).md5_text()
	var total := 0.0
	for i in 4:
		total += key.substr(i * 4, 4).hex_to_int() / 65535.0
	return (total - 2.0) * 1.732


## Bodies fill out until about 24, last until 29 and then slowly go.
static func at_age(age: int) -> float:
	if age < 24:
		return (age - 24) * 1.2
	return -maxf(age - 29, 0.0) - maxf(age - 34, 0.0) * 0.6


## How fast he tires and how fast he gets it back, 1 being the usual.
static func tires(stamina: float) -> float:
	return exp((USUAL - stamina) * 0.0035)


static func recovers(stamina: float) -> float:
	return exp((stamina - USUAL) * 0.0025)


## How long he can go before it shows, 1 being the usual.
static func lasts(stamina: float) -> float:
	return exp((stamina - USUAL) * 0.0055)
