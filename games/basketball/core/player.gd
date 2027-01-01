class_name Player
extends RefCounted
## A college player, or a recruit who isn't at a college yet. Ratings go from 25 to 99.

const POSITIONS: Array[String] = ["PG", "SG", "SF", "PF", "C"]
const POSITION_NAMES := {"PG": "Point guard", "SG": "Shooting guard", "SF": "Small forward", "PF": "Power forward", "C": "Center"}
const RATINGS: Array[String] = ["offensive_iq", "defensive_iq", "close_shot", "driving_layup", "driving_dunk", "standing_dunk", "post_control", "mid_range", "three_point", "free_throw", "pass_accuracy", "ball_handle", "speed_with_ball", "interior_defense", "perimeter_defense", "steal", "block", "offensive_rebound", "defensive_rebound", "speed", "agility", "strength", "vertical", "stamina", "durability", "discipline"]
const TITLES := {"offensive_iq": "Offensive IQ", "defensive_iq": "Defensive IQ", "discipline": "Discipline", "close_shot": "Close Shot", "driving_layup": "Driving Layup", "driving_dunk": "Driving Dunk", "standing_dunk": "Standing Dunk", "post_control": "Post Control", "mid_range": "Mid-Range Shot", "three_point": "Three-Point Shot", "free_throw": "Free Throw", "pass_accuracy": "Pass Accuracy", "ball_handle": "Ball Handle", "speed_with_ball": "Speed With Ball", "interior_defense": "Interior Defense", "perimeter_defense": "Perimeter Defense", "steal": "Steal", "block": "Block", "offensive_rebound": "Offensive Rebound", "defensive_rebound": "Defensive Rebound", "speed": "Speed", "agility": "Agility", "strength": "Strength", "vertical": "Vertical", "stamina": "Stamina", "durability": "Durability"}
## The groups the ratings are shown in.
const GROUPS := {
	"Mental": ["offensive_iq", "defensive_iq", "discipline"],
	"Finishing": ["close_shot", "driving_layup", "driving_dunk", "standing_dunk", "post_control"],
	"Shooting": ["mid_range", "three_point", "free_throw"],
	"Playmaking": ["pass_accuracy", "ball_handle", "speed_with_ball"],
	"Defense": ["interior_defense", "perimeter_defense", "steal", "block"],
	"Rebounding": ["offensive_rebound", "defensive_rebound"],
	"Physicals": ["speed", "agility", "strength", "vertical", "stamina", "durability"],
}
## Shown with its group, but not in the average of it or in the overall: how seldom he makes mistakes, which are fouls and lost balls.
const DISCIPLINE := "discipline"
## How much each rating counts in the overall at a position. The two mental ones count most everywhere.
const WEIGHTS := {
	"PG": {"offensive_iq": 18, "defensive_iq": 12, "ball_handle": 11, "pass_accuracy": 13, "speed_with_ball": 5, "three_point": 10, "perimeter_defense": 9, "speed": 4, "agility": 3, "mid_range": 4, "driving_layup": 4, "steal": 3, "free_throw": 2, "stamina": 2},
	"SG": {"offensive_iq": 17, "defensive_iq": 13, "three_point": 15, "perimeter_defense": 11, "ball_handle": 6, "speed_with_ball": 3, "mid_range": 8, "driving_layup": 4, "close_shot": 1, "driving_dunk": 1, "pass_accuracy": 5, "speed": 3, "agility": 3, "steal": 3, "vertical": 2, "free_throw": 2, "stamina": 2, "defensive_rebound": 1},
	"SF": {"offensive_iq": 16, "defensive_iq": 15, "three_point": 11, "perimeter_defense": 11, "driving_layup": 4, "close_shot": 3, "driving_dunk": 2, "mid_range": 7, "defensive_rebound": 6, "speed": 3, "agility": 2, "vertical": 3, "ball_handle": 3, "speed_with_ball": 1, "pass_accuracy": 4, "strength": 3, "steal": 2, "interior_defense": 2, "post_control": 1, "stamina": 1},
	"PF": {"offensive_iq": 15, "defensive_iq": 16, "close_shot": 5, "post_control": 5, "driving_layup": 2, "standing_dunk": 2, "interior_defense": 10, "defensive_rebound": 10, "offensive_rebound": 7, "strength": 6, "block": 5, "vertical": 4, "three_point": 5, "mid_range": 4, "pass_accuracy": 2, "perimeter_defense": 2},
	"C": {"offensive_iq": 14, "defensive_iq": 17, "close_shot": 6, "post_control": 6, "standing_dunk": 3, "interior_defense": 13, "defensive_rebound": 11, "block": 9, "offensive_rebound": 8, "strength": 7, "vertical": 4, "pass_accuracy": 2},
}
const YEARS: Array[String] = ["HS", "FR", "SO", "JR", "SR"]
const YEAR_NAMES: Array[String] = ["High school", "Freshman", "Sophomore", "Junior", "Senior"]
const LAST_YEAR := 4
## How fast somebody gets better, and by how much more or less than usual.
const TIERS: Array[String] = ["Normal", "Impact", "Star", "Elite"]
const GROWS: Array[float] = [0.85, 1.05, 1.25, 1.5]
## The few things a recruiter shows about somebody at a position.
const KEYS := {
	"PG": ["offensive_iq", "ball_handle", "three_point", "perimeter_defense"], "SG": ["offensive_iq", "three_point", "driving_layup", "perimeter_defense"],
	"SF": ["defensive_iq", "three_point", "driving_layup", "defensive_rebound"], "PF": ["defensive_iq", "close_shot", "interior_defense", "defensive_rebound"],
	"C": ["defensive_iq", "post_control", "block", "defensive_rebound"],
}
const STATS: Array[String] = ["gp", "gs", "sec", "pts", "fgm", "fga", "tpm", "tpa", "ftm", "fta", "orb", "drb", "ast", "stl", "blk", "tov", "pf"]

var id := 0
var first_name := ""
var last_name := ""
var position := "PG"
var number := 0
## In inches and pounds. A 3D game needs the body too, so it is real data and not only for show.
var height := 75
var wingspan := 78
var weight := 195
var hand := "R"
## 0 in high school, then 1 to 4. It doesn't move on in a season he sits out as a redshirt.
var year := 0
var age := 18
## Has already sat out a year.
var redshirted := false
## Sits out this season.
var redshirting := false
var transferred := false
var ratings := {}
var potential := 70
var personality := {}
var looks := {}
## What he wears: PlayerRandomizer.GEAR.
var gear := {}
## What is out of the ordinary about his body, for the rare few: Freaks.KINDS.
var freak := ""
var hometown := ""
var state := ""
## 1 to 5, from what people say about him, which can be wrong.
var stars := 0
## How far off the usual opinion about him is, in points. It never reaches a screen.
var scout_error := 0.0
## How well the user's staff knows him, from 0 to 1.
var scouted := 0.0
## "gem" or "bust" once it is known.
var verdict := ""
## Which of TIERS he is, -1 when nobody has decided yet.
var tier := -1
## Thousands of sponsor money a year.
var pay := 0
## This season's totals, and those of the national tournament and conference tournament on their own.
var stats := {}
var career: Array = []
var awards: Array = []
var injury := ""
var injury_days := 0
var _overall := -1
var _style := ""


func full_name() -> String:
	return "%s %s" % [first_name, last_name]


func short_name() -> String:
	return "%s. %s" % [first_name.left(1), last_name]


func rating(key: String) -> int:
	if key == DISCIPLINE and not ratings.has(key):
		# From before there was this rating. It is the same one every time.
		ratings[key] = calm(float(absi(hash("%d%s%s" % [id, first_name, last_name])) % 1000) / 1000.0)
	return int(ratings.get(key, 50))


## Mostly his character, `luck` from 0 to 1, and a little his head.
func calm(luck: float) -> int:
	return clampi(roundi(70.0 + ((float(ratings.get("offensive_iq", 60)) + float(ratings.get("defensive_iq", 60))) * 0.5 - 62.0) * 0.3 + (luck - 0.5) * 51.0), 30, 99)


func overall() -> int:
	if _overall < 0:
		_overall = clampi(roundi(exact_overall()), 25, 99)
	return _overall


func exact_overall(at := "") -> float:
	var total := 0.0
	var weights: Dictionary = WEIGHTS[at if at != "" else position]
	for key: String in weights:
		total += float(ratings.get(key, 50)) * weights[key]
	return total / 100.0


## Call it after changing a rating or the position.
func forget() -> void:
	_overall = -1
	_style = ""


func is_recruit() -> bool:
	return year == 0


func is_healthy() -> bool:
	return injury_days <= 0


func can_play() -> bool:
	return injury_days <= 0 and not redshirting


## Such as "SO" or "RS SO".
func year_text() -> String:
	return ("RS " if redshirted or redshirting else "") + YEARS[clampi(year, 0, LAST_YEAR)]


func year_name() -> String:
	return ("Redshirt " + YEAR_NAMES[year].to_lower()) if (redshirted or redshirting) and year > 0 else YEAR_NAMES[year]


## Seasons he can still play after this one.
func years_left() -> int:
	return LAST_YEAR - year + (1 if redshirting else 0)


func height_text() -> String:
	return BodySize.text(height)


func from_text() -> String:
	return "%s, %s" % [hometown, state]


## What the scouts say he can become. The better he is known, the closer it is.
func seen_potential() -> int:
	return clampi(roundi(potential + scout_error * (1.0 - 0.8 * scouted)), 25, 99)


func potential_text() -> String:
	return PotentialGrade.of(seen_potential()) + ("?" if Recruiting.is_unsure(self) else "")


func potential_level() -> int:
	return PotentialGrade.level(seen_potential())


func tier_text() -> String:
	return TIERS[maxi(tier, 0)]


## What a recruiter knows about how he will develop. A gem is Impact or better, a bust Impact at most.
func tier_hint() -> String:
	return {"gem": "Impact or better", "bust": "Impact at most"}.get(verdict, "As expected" if scouted >= Recruiting.KNOWN else "Not known yet")


func per_game(key: String) -> float:
	return average(stats, key)


static func average(totals: Dictionary, key: String) -> float:
	var games := maxf(float(totals.get("gp", 0)), 1.0)
	if key == "reb":
		return (float(totals.get("orb", 0)) + float(totals.get("drb", 0))) / games
	if key == "min":
		return float(totals.get("sec", 0)) / 60.0 / games
	return float(totals.get(key, 0)) / games


## Made over tried, or -1 without a try.
static func share(totals: Dictionary, made: String, tried: String) -> float:
	return float(totals.get(made, 0)) / float(totals[tried]) if float(totals.get(tried, 0)) > 0 else -1.0


## A playing style in a few words, from what he does best for his position.
func style() -> String:
	if _style == "":
		_style = Styles.of(self)
	return _style


func to_dict() -> Dictionary:
	var data := {}
	for key: String in ["id", "first_name", "last_name", "position", "number", "height", "wingspan", "weight", "hand", "year", "age", "redshirted", "redshirting", "transferred", "ratings", "potential", "personality", "looks", "gear", "freak", "hometown", "state", "stars", "scout_error", "scouted", "verdict", "tier", "pay", "stats", "career", "awards", "injury", "injury_days"]:
		data[key] = get(key)
	return data


static func from_dict(data: Dictionary) -> Player:
	var player := Player.new()
	for key: String in data:
		var now: Variant = player.get(key)
		if now is int:
			player.set(key, int(data[key]))
		elif now is Dictionary:
			player.set(key, _whole(data[key]))
		else:
			player.set(key, data[key])
	if not player.looks.has("complexion"):
		player.looks = {}
	return player


## JSON makes every number a float. Totals and ratings are whole.
static func _whole(data: Dictionary) -> Dictionary:
	for key: String in data:
		if data[key] is float:
			data[key] = int(data[key])
	return data
