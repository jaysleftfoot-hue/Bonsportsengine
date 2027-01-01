class_name BseRecruitHost
extends RefCounted
## What BseRecruiting has to know about a sport. Each college game answers these for its own schools and players.
## Schools are known by their id, and somebody being recruited by his BseRace.


func schools() -> Array:
	return []


## The user's school, or "" when the staff does it all.
func user() -> String:
	return ""


func school_name(_school: String) -> String:
	return ""


func region_of(_school: String) -> String:
	return ""


## The name of a region for the screens.
func region_name(region: String) -> String:
	return region


## 1 for the same region, 0 for the other end of the country.
func near(a: String, b: String) -> float:
	return 1.0 if a == b else 0.0


## From 0 for the smallest school to 1 for the biggest, and the same as a grade up to 99.
func reach(_school: String) -> float:
	return 0.5


func prestige(_school: String) -> float:
	return 50.0


## What a recruit can care about: { key: words }. "playing_time", "home" and "money" have to be in it.
func topics() -> Dictionary:
	return {}


## Topics every recruit sees the same way at a school. They are worked out once a week.
func common() -> Array:
	return []


## 0 to 100. Money and promises are added by BseRecruiting.
func grade(_race: BseRace, _school: String, _topic: String) -> float:
	return 50.0


## Free places for next year, not counting who has said yes.
func openings(_school: String) -> int:
	return 0


## Above 0 when a school is short of men at a position.
func need(_school: String, _position: String) -> float:
	return 0.0


## How well a coach recruits, 25 to 99.
func recruiter(_school: String) -> float:
	return 60.0


## How hard others go after somebody who has said yes. More where teams are small, as few of them have room for anybody.
func restless() -> float:
	return 1.0


## How quickly recruits warm to the user, from the difficulty.
func warmth() -> float:
	return 1.0


## Points a week, campus visits a year, and thousands of sponsor money a year.
func points() -> int:
	return 500


## Points for looks before the season, and whether it hasn't begun.
func looks() -> int:
	return roundi(points() * 0.06) * 10


func before_season() -> bool:
	return false


## The same for any school.
func points_of(_school: String) -> int:
	return points()


## How much more than usual a week of scouting finds out, and a week of work on a pipeline brings. 1 is usual.
func eye() -> float:
	return 1.0


func roads(_school: String) -> float:
	return 1.0


func visits() -> int:
	return 8


## The day of the user's next home game, or -1.
func next_visit() -> int:
	return -1


func fund(_school: String) -> float:
	return 1000.0


## What everybody thinks of him, and what he is really worth, on the same scale of about 0 to 100.
func opinion(_race: BseRace) -> float:
	return 50.0


func truth(_race: BseRace) -> float:
	return 50.0


## How much the user knows about him, 0 to 1, and finding out more.
func known(_race: BseRace) -> float:
	return 0.0


func learn(_race: BseRace, _share: float) -> void:
	pass


func name_of(_race: BseRace) -> String:
	return ""


## "four-star guard"
func what_of(_race: BseRace) -> String:
	return ""


## News. mine: it's about the user's school or somebody on his board.
func tell(_text: String, _race: BseRace, _school: String, _mine: bool) -> void:
	pass


## He has said yes (school) or changed his mind (to a new one, or "").
func committed(_race: BseRace, _school: String, _before: String) -> void:
	pass


## Places and stars of the races have changed in the middle of the year.
func reranked() -> void:
	pass
