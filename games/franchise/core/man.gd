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
## Where else he can play. In baseball that can be more than one: "2B, 3B".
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
## How he pitches, in the writing of PitchStyle. Only baseball pitchers have one.
var delivery := ""
## His glove, in the writing of GloveStyle. Only baseball players have one.
var glove := ""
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
## Pro baseball. Which farm team he plays for, see Farm.LEVELS. 0 is the big club.
var farm := 0
## On the 40-man list, and whether the user has put him at his level himself.
var forty := false
var kept := false
## Days in the big leagues, option years used up, days and trips down this season, and the day of the last one.
var service := 0
var options := 0
var down := 0
var moves := 0
var since := -99
## 10 or 60 on the injured list, the club he was taken from in the Rule 5 draft, and whether he has been through waivers.
var listed := 0
var loan := ""
var passed := false
var signed_at := 22
var seasons := 0
## His contract after this one, what he asks for in arbitration, and his big league time when the season began.
var next_years := 0
var next_pay := 0.0
var asks := 0.0
var began := 0
## The year he came during a season, the club whose qualifying offer he has, and whether he ever had one.
var came := 0
var tag := ""
var had_offer := false
## This season's numbers by level, his seasons before as [year, level, line], and how well the season taught him.
var low := {}
var low_past: Array = []
var lesson := 0.0
var lessons := 0


func add(what: String, many: int) -> void:
	raw[what] = int(raw.get(what, 0)) + many


## The letter shown before anybody has seen him play.
func boy() -> int:
	return 14 if signed_at > 0 and signed_at <= 17 and age <= 17 else 0


func today() -> String:
	return grade(overall + 6 + boy() + doubt * 0.5 * (1.0 - scouted / 100.0))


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


## His scouting report: [[what, how good he is at it, or -1 while nobody has found out], ...].
func report() -> Array:
	var things: Array = Sport.report(sport_of(), place)
	# Somebody on a team has been seen by everybody.
	var known := things if club else BseRecruiting.uncovered(id, scouted / 100.0, things)
	return things.map(func(what: String) -> Array: return [what, float(ratings.get(what, 60)) if what in known else -1.0])


## The letter for something from his report, or "?".
static func seen_grade(value: float) -> String:
	return "?" if value < 0.0 else grade(value)


func sport_of() -> String:
	return Sport.BASEBALL if ratings.has("Plate vision") or ratings.has("BB/9") else Sport.FOOTBALL


func full() -> String:
	return "%s %s" % [first, last]


func short() -> String:
	return "%s. %s" % [first.left(1), last]


## Whether he knows a position, his own or another.
func plays(where: String) -> bool:
	return place == where or also != "" and where in also.split(", ")


## "Shortstop, also 2B and 3B".
func job_text(sport: String) -> String:
	return Sport.long_name(sport, place) + (", also " + also.replace(", ", " and ") if also != "" else "")


## "SS, 2B, 3B".
func places_text() -> String:
	return place + (", " + also if also != "" else "")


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
