class_name Director
extends RefCounted
## The athletic director: sets a goal for the season, judges it, and can let the user go.

## Goals from the easiest up. "stage" is how far in the national tournament, "place" the place in the conference.
const GOALS: Array[Dictionary] = [
	{"id": "not_last", "text": "Don't finish in the bottom three of the conference"},
	{"id": "half", "text": "Finish in the top half of the conference"},
	{"id": "top3", "text": "Finish in the top three of the conference"},
	{"id": "in", "text": "Play in %s"},
	{"id": "win1", "text": "Win a game in %s"},
	{"id": "r16", "text": "Reach the last 16 of %s"},
]


static func set_goal(league: League) -> void:
	var team := league.user_team
	var place := team.preseason_rank
	var goal := 5 if place <= 7 else (4 if place <= 22 else (3 if place <= 42 else 0))
	if goal == 0:
		var at := league.preseason_place(team)
		goal = 2 if at <= 3 else (1 if at <= 6 else 0)
	league.director = {"goal": goal, "trust": float(league.director.get("trust", 60.0)), "seasons": int(league.director.get("seasons", 0)), "last": str(league.director.get("last", ""))}


static func goal_text(league: League) -> String:
	var text: String = GOALS[int(league.director.get("goal", 1))]["text"]
	return text % league.playoffs_nickname() if "%s" in text else text


static func reached(league: League, goal: int) -> bool:
	var team := league.user_team
	var stage := league.national.reached(team.id) if league.national else -1
	var place := league.table(team.conference).find(team) + 1
	match GOALS[goal]["id"]:
		"not_last":
			return place <= 7
		"half":
			return place <= 5
		"top3":
			return place <= 3
		"in":
			return stage >= 0
		"win1":
			return stage >= 2
	return stage >= 3


## Judges the season. Returns true when the user is let go.
static func judge(league: League) -> bool:
	var goal := int(league.director.get("goal", 1))
	var trust := float(league.director.get("trust", 60.0))
	league.director["seasons"] = int(league.director.get("seasons", 0)) + 1
	if reached(league, goal):
		trust += 14.0 + (10.0 if goal < GOALS.size() - 1 and reached(league, goal + 1) else 0.0)
		league.director["last"] = "met"
	else:
		var near := goal > 0 and reached(league, goal - 1)
		trust -= (11.0 if near else 24.0) * Difficulty.patience(league)
		league.director["last"] = "missed"
	if league.national and league.national.champion == league.user_team.id:
		trust = 100.0
	league.director["trust"] = clampf(trust, 0.0, 100.0)
	return trust <= 8.0 and bool(league.rules.get("director_can_fire", true)) and int(league.director["seasons"]) >= 3


static func mood(league: League) -> String:
	var trust := float(league.director.get("trust", 60.0))
	if trust >= 85.0:
		return "Wants to put up a statue of you"
	if trust >= 65.0:
		return "Happy with you"
	if trust >= 45.0:
		return "Watching how it goes"
	if trust >= 25.0:
		return "Losing patience"
	return "Already asking around for somebody else"


## Schools that would hire the user after he is let go: smaller ones.
static func offers(league: League) -> Array[Team]:
	var smaller: Array[Team] = league.teams.filter(func(team: Team) -> bool: return team != league.user_team and team.prestige < league.user_team.prestige - 4.0)
	if smaller.size() < 3:
		smaller = league.teams.filter(func(team: Team) -> bool: return team != league.user_team and team.prestige < 45.0)
	smaller.sort_custom(func(a: Team, b: Team) -> bool: return a.prestige > b.prestige)
	var found: Array[Team] = []
	for i in mini(3, smaller.size()):
		found.append(smaller[mini(i * maxi(smaller.size() / 8, 1), smaller.size() - 1)])
	return found
