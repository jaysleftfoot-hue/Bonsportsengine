class_name Man
extends RefCounted
## A player: ratings from 0 to 99, this season's numbers and his contract or class.

const CLASSES: Array[String] = ["FR", "SO", "JR", "SR"]
## How fast a college player gets better.
const TIERS: Array[String] = ["Normal", "Impact", "Star", "Elite"]
const GROWS: Array[float] = [0.85, 1.05, 1.25, 1.5]
const LONG_CLASSES: Array[String] = ["Freshman", "Sophomore", "Junior", "Senior"]

var first := ""
var last := ""
var place := ""
## Where else he can play.
var also := ""
var number := 0
var age := 25
## 0 to 3 in college.
var year := 0
var redshirt := false
var hand := "R"
var bats := "R"
var height := 74
var weight := 210
var town := ""
var state := ""
## Where a pro went to college.
var school := ""
var overall := 70
## Only ever a letter, and scouts can be wrong about it.
var potential: String:
	get:
		return grade(ceiling + doubt * (1.0 - scouted / 100.0))
## How good he can get. Never shown.
var ceiling := 70.0
## Which of TIERS he is, -1 when nobody has decided yet.
var tier := -1
## How wrong the scouts are before they have watched him.
var doubt := 0.0
var ratings := {}
## What he has done this season, counted game by game.
var raw := {}
var stats: Dictionary:
	get:
		return Stats.of(self)
## His seasons before: { year, club, overall, line }.
var past: Array = []
var id := 0
var last_day := -9
## The school or club he has said yes to, before he joins it.
var promised: Club
## Millions a year in the pros, thousands of sponsor money in college.
var pay := 1.0
var years := 1
var face := 0
## How he stands at the plate, in the writing of BatStance. Only baseball players have one.
var stance := ""
var club: Club
var hurt := ""
var weeks_out := 0
var mood := 70
## For recruits, prospects and free agents.
var stars := 0
var rank := 0
var note := ""
var scouted := 0
var wanted := false
var badge := ""


func add(what: String, many: int) -> void:
	raw[what] = int(raw.get(what, 0)) + many


## The letter shown before anybody has seen him play.
func today() -> String:
	return grade(overall + 6 + doubt * 0.5 * (1.0 - scouted / 100.0))


## What full scouting turns up: "gem", "bust" or nothing.
func truth() -> String:
	if doubt <= -9.0 and ceiling >= 74:
		return "gem"
	return "bust" if doubt >= 12.0 and ceiling < 80 else ""


func tier_text() -> String:
	return TIERS[maxi(tier, 0)]


## What a recruiter knows about his development. A gem is Impact or better, a bust Impact at most.
func tier_hint() -> String:
	return {"gem": "Impact or better", "bust": "Impact at most"}.get(badge, "As expected" if scouted >= 85 else "Not known yet")


## How good a recruit looks at one thing. Wrong by a letter or two until he is scouted.
func looks(what: String) -> float:
	var off := (absi(hash(what + str(id))) % 1000 / 999.0 - 0.5) * 14.0 + doubt * 0.5
	return float(ratings.get(what, 60)) + off * (1.0 - scouted / 100.0)


## The few things a recruiter shows: [[what, how good it looks], ...].
func key_stats() -> Array:
	return Sport.KEYS[Sport.kind(sport_of(), place)].map(func(what: String) -> Array: return [what, looks(what)])


func sport_of() -> String:
	return Sport.BASEBALL if ratings.has("Plate vision") or ratings.has("BB/9") else Sport.FOOTBALL


func full() -> String:
	return "%s %s" % [first, last]


func short() -> String:
	return "%s. %s" % [first.left(1), last]


func tall() -> String:
	return "%d'%d\"" % [height / 12, height % 12]


func from() -> String:
	return "%s, %s" % [town, state]


func class_text() -> String:
	return CLASSES[year] + (" (RS)" if redshirt else "")


## Letters for people who aren't known well yet.
static func grade(value: float) -> String:
	for step: Array in [[90, "A+"], [85, "A"], [80, "A-"], [76, "B+"], [72, "B"], [68, "B-"], [64, "C+"], [60, "C"], [56, "C-"], [50, "D"]]:
		if value >= step[0]:
			return step[1]
	return "F"
