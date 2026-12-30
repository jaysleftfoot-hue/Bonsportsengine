class_name TeamForm
extends RefCounted
## What the results so far say about teams.


static func letter(fixture: Fixture, team: Team) -> String:
	return "W" if fixture.winner() == team else "L"


## Such as "W3", or "" before the first game.
static func streak(results: Array) -> String:
	if results.is_empty():
		return ""
	var length := 0
	for i in range(results.size() - 1, -1, -1):
		if results[i] != results[-1]:
			break
		length += 1
	return "%s%d" % [results[-1], length]


## The team's place in its conference, starting at 1.
static func place(league: League, team: Team) -> int:
	return league.table(team.conference).find(team) + 1


## Such as "3rd".
static func ordinal(number: int) -> String:
	if number % 100 in [11, 12, 13]:
		return "%dth" % number
	return "%d%s" % [number, {1: "st", 2: "nd", 3: "rd"}.get(number % 10, "th")]


## Such as "78-71 (OT)", with the points of `team` first.
static func score(fixture: Fixture, team: Team) -> String:
	var us := 0 if fixture.home == team else 1
	var over := fixture.result.overtime_text()
	return "%d-%d%s" % [fixture.result.score[us], fixture.result.score[1 - us], " (%s)" % over if over != "" else ""]
