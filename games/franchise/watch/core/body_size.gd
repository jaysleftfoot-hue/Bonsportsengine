class_name BodySize
extends RefCounted
## How tall and heavy players are, from 5'8" to 7'6". Usual and highest weights follow the listed rosters of 882 Division I
## players of 2026-27, and at the very top the heaviest giant ever listed (7'7", 360 pounds).

const MIN := 68
const MAX := 90
## Usual height at a position, in inches, and the spread.
const HEIGHTS := {"PG": [74.2, 2.1], "SG": [76.4, 1.5], "SF": [78.9, 1.4], "PF": [81.2, 1.4], "C": [83.4, 1.7]}
## By height in inches: the lowest, usual and highest weight in pounds.
const WEIGHTS := [[68, 140, 163, 185], [70, 148, 170, 200], [72, 155, 179, 216], [74, 162, 186, 225], [76, 168, 196, 235], [78, 175, 209, 260], [80, 182, 221, 275], [81, 186, 226, 289], [82, 190, 232, 293], [84, 200, 246, 300], [86, 212, 262, 311], [88, 225, 278, 330], [90, 235, 292, 360]]
## What an inch more than is usual at a position does to ratings, and an inch more reach than usual for the height.
const PER_INCH := {"block": 2.2, "standing_dunk": 2.4, "interior_defense": 1.0, "offensive_rebound": 0.9, "defensive_rebound": 0.9, "close_shot": 0.5, "strength": 0.6, "speed": -1.1, "agility": -1.2, "ball_handle": -0.7, "speed_with_ball": -1.1}
const PER_REACH := {"block": 1.1, "steal": 0.7, "standing_dunk": 0.6, "perimeter_defense": 0.5, "interior_defense": 0.4, "offensive_rebound": 0.4, "defensive_rebound": 0.3}
const USUAL_REACH := 4.0


static func _weight(height: int, column: int) -> float:
	for i in range(1, WEIGHTS.size()):
		if height <= int(WEIGHTS[i][0]):
			var low: Array = WEIGHTS[i - 1]
			var high: Array = WEIGHTS[i]
			return lerpf(low[column], high[column], clampf(inverse_lerp(low[0], high[0], height), 0.0, 1.0))
	return WEIGHTS[-1][column]


static func least_weight(height: int) -> int:
	return roundi(_weight(height, 1))


static func usual_weight(height: int) -> float:
	return _weight(height, 2)


static func most_weight(height: int) -> int:
	return roundi(_weight(height, 3))


## The spread of weights at a height: big men differ more.
static func spread(height: int) -> float:
	return lerpf(9.5, 18.5, clampf(inverse_lerp(72.0, 84.0, height), 0.0, 1.0))


static func in_limits(height: float) -> int:
	return clampi(roundi(height), MIN, MAX)


## A weight that somebody this tall can have.
static func weight_in_limits(weight: float, height: int) -> int:
	return clampi(roundi(weight), least_weight(height), most_weight(height))


## Gives a player a height, reach and weight for his position.
static func fill(player: Player, rng: RandomNumberGenerator) -> void:
	player.height = in_limits(rng.randfn(HEIGHTS[player.position][0], HEIGHTS[player.position][1]))
	player.wingspan = player.height + roundi(clampf(rng.randfn(USUAL_REACH, 1.7), -1.0, 9.0))
	# Recruits still have to fill out.
	var young := 0.965 if player.year == 0 else 0.98 + 0.01 * player.year
	player.weight = weight_in_limits(rng.randfn(usual_weight(player.height) * young, spread(player.height)), player.height)


## How much his body changes a rating, compared with the usual one at his position.
static func effect(position: String, height: int, wingspan: int, key: String) -> float:
	var inches := height - float(HEIGHTS[position][0])
	var reach := wingspan - height - USUAL_REACH
	return clampf(inches, -7.0, 8.0) * float(PER_INCH.get(key, 0.0)) + reach * float(PER_REACH.get(key, 0.0))


static func text(inches: int) -> String:
	return "%d'%d\"" % [inches / 12, inches % 12]
