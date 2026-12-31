class_name Man
extends RefCounted
## A player: ratings from 0 to 99, this season's numbers and his contract or class.

const CLASSES: Array[String] = ["FR", "SO", "JR", "SR"]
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
var overall := 70
## Only ever a letter, and scouts can be wrong about it.
var potential: String:
	get:
		return grade(ceiling + doubt * (1.0 - scouted / 100.0))
## How good he can get. Never shown.
var ceiling := 70.0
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
## Points a week spent on him by the user.
var effort := 0
## Millions a year in the pros, thousands of sponsor money in college.
var pay := 1.0
var years := 1
var face := 0
var club: Club
var hurt := ""
var weeks_out := 0
var mood := 70
## For recruits, prospects and free agents.
var stars := 0
var rank := 0
var note := ""
var interest: Array[Dictionary] = []
var scouted := 0
var wanted := false
var badge := ""


func add(what: String, many: int) -> void:
	raw[what] = int(raw.get(what, 0)) + many


## The letter shown before anybody has seen him play.
func today() -> String:
	return grade(overall + 6 + doubt * 0.5 * (1.0 - scouted / 100.0))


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
