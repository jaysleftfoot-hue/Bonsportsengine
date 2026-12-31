class_name Styles
extends RefCounted
## What kind of player somebody is, and how he likes to play. Two players with the same overall differ here.

## A style fits when these ratings stand out from the rest of his game. The best fit gets the name.
const STYLES := {
	"Floor General": {"at": ["PG", "SG"], "wants": ["pass_accuracy", "offensive_iq"], "about": "Runs the offense and finds the open man."},
	"Shot Creator": {"at": ["PG", "SG", "SF"], "wants": ["ball_handle", "mid_range"], "about": "Makes his own shot when a play breaks down."},
	"Sharpshooter": {"at": ["PG", "SG", "SF"], "wants": ["three_point", "free_throw"], "about": "Leave him open and it costs three points."},
	"Slasher": {"at": ["PG", "SG", "SF"], "wants": ["driving_layup", "speed_with_ball"], "about": "Gets to the rim and to the foul line."},
	"High Flyer": {"at": ["SG", "SF", "PF"], "wants": ["driving_dunk", "vertical"], "about": "Puts big men on posters and fills the lane on the break."},
	"Lockdown Defender": {"at": ["PG", "SG", "SF"], "wants": ["perimeter_defense", "steal"], "about": "Takes the other team's best guard out of the game."},
	"3-and-D": {"at": ["SG", "SF"], "wants": ["three_point", "perimeter_defense"], "about": "Shoots threes, stops his man, asks for nothing else."},
	"Point Forward": {"at": ["SF", "PF"], "wants": ["pass_accuracy", "ball_handle"], "about": "A forward who brings the ball up and sets others up."},
	"Stretch Big": {"at": ["PF", "C"], "wants": ["three_point", "mid_range"], "about": "Pulls the other big man away from the basket."},
	"Post Scorer": {"at": ["PF", "C"], "wants": ["post_control", "strength"], "about": "Give him the ball down low and get out of the way."},
	"Rim Protector": {"at": ["PF", "C"], "wants": ["block", "interior_defense"], "about": "Changes every shot near the basket."},
	"Glass Cleaner": {"at": ["SF", "PF", "C"], "wants": ["offensive_rebound", "defensive_rebound"], "about": "Every miss is his."},
	"Lob Threat": {"at": ["PF", "C"], "wants": ["vertical", "standing_dunk"], "about": "Throw it near the rim."},
}
const PLAIN := "All-Around"
const PLAIN_ABOUT := "Does a bit of everything, and nothing badly."
## Ratings that are usually far from the overall at a position, so that a center isn't called a Rim Protector for being tall.
const USUAL := {
	"PG": {"interior_defense": -18, "block": -22, "offensive_rebound": -20, "defensive_rebound": -12, "strength": -12, "close_shot": -5, "driving_dunk": -12, "standing_dunk": -32, "post_control": -22, "speed_with_ball": 5, "agility": 5, "speed": 5, "mid_range": -2, "steal": 0},
	"SG": {"interior_defense": -15, "block": -18, "offensive_rebound": -16, "defensive_rebound": -8, "strength": -7, "pass_accuracy": -5, "ball_handle": -3, "close_shot": -4, "driving_dunk": -5, "standing_dunk": -24, "post_control": -16, "speed_with_ball": 2, "agility": 3, "speed": 4, "mid_range": 0, "steal": -1},
	"SF": {"interior_defense": -7, "block": -10, "offensive_rebound": -8, "defensive_rebound": -1, "strength": -1, "pass_accuracy": -7, "ball_handle": -7, "three_point": -3, "close_shot": -2, "driving_layup": -1, "driving_dunk": -1, "standing_dunk": -12, "post_control": -8, "speed_with_ball": -5, "speed": 1, "steal": -3},
	"PF": {"perimeter_defense": -9, "ball_handle": -16, "pass_accuracy": -11, "three_point": -13, "free_throw": -5, "mid_range": -8, "close_shot": 2, "driving_layup": -5, "driving_dunk": -4, "speed_with_ball": -17, "agility": -7, "speed": -7, "steal": -9, "strength": 4, "block": -2},
	"C": {"perimeter_defense": -18, "ball_handle": -25, "pass_accuracy": -15, "three_point": -28, "free_throw": -9, "mid_range": -16, "close_shot": 4, "driving_layup": -9, "driving_dunk": -10, "standing_dunk": 5, "post_control": 2, "speed_with_ball": -28, "agility": -15, "speed": -15, "steal": -13, "strength": 8},
}


static func usual(position: String, key: String) -> int:
	return int((USUAL[position] as Dictionary).get(key, 0))


static func of(player: Player) -> String:
	var best := PLAIN
	var most := 5.0
	for title: String in STYLES:
		if not player.position in STYLES[title]["at"]:
			continue
		var fit := 0.0
		for key: String in STYLES[title]["wants"]:
			fit += (player.rating(key) - player.overall() - usual(player.position, key)) / 2.0
		if fit > most:
			most = fit
			best = title
	return best


static func about(title: String) -> String:
	return STYLES[title]["about"] if STYLES.has(title) else PLAIN_ABOUT


## How often he shoots threes, from mid-range and at the rim. The three add up to 1.
static func shots(player: Player) -> Vector3:
	var three := 0.325 * exp((player.rating("three_point") - 62) * 0.045)
	var middle := 0.25 * exp((player.rating("mid_range") - 60) * 0.028)
	var rim := 0.38 * exp((finishing(player) - 61) * 0.032)
	if player.position == "C":
		three *= 0.75
		rim *= 1.35
	# Smart players pass up the bad shots from the middle.
	middle *= 1.0 - (player.rating("offensive_iq") - 62) * 0.008
	if player.rating("three_point") < 42:
		three *= 0.25
	var all := three + middle + rim
	return Vector3(three, middle, rim) / all


## The five ways to finish near the rim, in the order of FINISH_SHARES.
const FINISHES: Array[String] = ["driving_layup", "driving_dunk", "close_shot", "post_control", "standing_dunk"]
const FINISH_SHARES := {
	"PG": [0.62, 0.05, 0.27, 0.05, 0.01], "SG": [0.56, 0.08, 0.28, 0.07, 0.01], "SF": [0.46, 0.11, 0.27, 0.12, 0.04],
	"PF": [0.29, 0.07, 0.31, 0.23, 0.10], "C": [0.17, 0.05, 0.31, 0.32, 0.15],
}


## How often he finishes in each of the five ways. They add up to 1. He does most what he is good at.
static func finishes(player: Player) -> Array[float]:
	var made: Array[float] = []
	var all := 0.0
	for i in 5:
		var key := FINISHES[i]
		var off := player.rating(key) - 62.0 - usual(player.position, key)
		var share: float = FINISH_SHARES[player.position][i] * exp(clampf(off, -40.0, 40.0) * (0.060 if "dunk" in key else 0.03))
		made.append(share)
		all += share
	for i in 5:
		made[i] /= all
	return made


## How good he is near the rim, all ways together.
static func finishing(player: Player) -> float:
	var shares := finishes(player)
	var made := 0.0
	for i in 5:
		made += shares[i] * player.rating(FINISHES[i])
	return made
