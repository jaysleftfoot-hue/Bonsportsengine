class_name Storylines
extends RefCounted
## Finds what a game was about. detect() reads a GameFacts sheet and returns its stories, biggest first, each as
## { tag, score, side, ... }. `side` is the team the story belongs to (0 home, 1 away, -1 both).
## Nothing here is random and nothing reads the league: the sheet is the only source.

## Every story a game can have, for tests and for the hand-over.
const TAGS: Array[String] = [
	"champion", "series_won", "series_state", "clinch", "eliminated", "comeback", "hat_trick", "big_night", "shutout", "blowout",
	"overtime", "shootout", "late_winner", "goalie_duel", "stolen", "special_teams", "upset", "win_streak", "streak_snapped",
	"streak_ended", "losing_streak", "point_streak", "goal_streak", "goalie_streak", "milestone", "rookie_night", "race",
	"rivalry", "injury", "return", "opener", "finale", "tie", "result",
]


## The plain numbers of the game that many stories need: { winner, loser, margin, total, decider (a goal or {}),
## deficit, deficit_period, deficit_score, trailed_late, lead_lost }.
static func summary(facts: Dictionary) -> Dictionary:
	var goals: Array = facts["goals"]
	var winner := -1 if int(goals[0]) == int(goals[1]) else (0 if int(goals[0]) > int(goals[1]) else 1)
	var sum := {
		"winner": winner, "loser": 1 - winner if winner >= 0 else -1, "margin": absi(int(goals[0]) - int(goals[1])),
		"total": int(goals[0]) + int(goals[1]), "decider": GameFacts._winning_goal(facts), "deficit": 0, "deficit_period": 0,
		"deficit_score": [0, 0], "trailed_late": false, "empty": 0,
	}
	var last := int(facts["periods"])
	for goal: Dictionary in facts["scoring"]:
		sum["empty"] = int(sum["empty"]) + int(bool(goal["empty"]))
		if winner < 0:
			continue
		var behind := int(goal["away" if winner == 0 else "home"]) - int(goal["home" if winner == 0 else "away"])
		if behind > int(sum["deficit"]):
			sum["deficit"] = behind
			sum["deficit_period"] = int(goal["period"])
			sum["deficit_score"] = [int(goal["home"]), int(goal["away"])]
		if behind > 0 and int(goal["period"]) >= last:
			sum["trailed_late"] = true
	if winner >= 0:
		# Behind when the last period of regulation began.
		var before: Array[int] = [0, 0]
		for goal: Dictionary in facts["scoring"]:
			if int(goal["period"]) < last:
				before[int(goal["side"])] += 1
		if before[winner] < before[1 - winner]:
			sum["trailed_late"] = true
		sum["after_two"] = before
	return sum


static func detect(facts: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var sum := summary(facts)
	var winner := int(sum["winner"])
	var loser := int(sum["loser"])
	var players: Dictionary = facts["players"]
	var teams: Array = facts["teams"]
	var playoff := bool(facts.get("playoff", false))
	var last := int(facts["periods"])
	var decided := str(facts["decided"])
	if winner < 0:
		_add(found, "tie", 40, -1, {})
	_playoff_stories(found, facts, winner)
	if facts.has("race"):
		for side in 2:
			var race: Dictionary = facts["race"][side]
			if bool(race.get("new_in", false)):
				_add(found, "clinch", 72, side, {})
			if bool(race.get("new_out", false)):
				_add(found, "eliminated", 66, side, {})
		var gaps: Array = [int(facts["race"][0]["gap"]), int(facts["race"][1]["gap"])]
		if absi(gaps[0]) <= 5 and absi(gaps[1]) <= 5 and winner >= 0 and not found.any(func(story: Dictionary) -> bool: return story["tag"] in ["clinch", "eliminated"]):
			_add(found, "race", 34, winner, {"gap": int(facts["race"][winner]["gap"]), "place": int(facts["race"][winner]["place"]), "spots": int(facts["race"][winner]["spots"])})
	if winner >= 0:
		if int(sum["deficit"]) >= 2:
			_add(found, "comeback", 60 + 8 * (int(sum["deficit"]) - 2) + (10 if int(sum["deficit_period"]) >= last else 0), winner, {
				"deficit": int(sum["deficit"]), "period": int(sum["deficit_period"]), "at_score": sum["deficit_score"]})
		elif bool(sum["trailed_late"]):
			_add(found, "comeback", 47, winner, {"deficit": 1, "period": last, "at_score": sum["deficit_score"], "late": true})
		if int(sum["margin"]) >= 4:
			_add(found, "blowout", 50 + 4 * (int(sum["margin"]) - 4), winner, {"margin": int(sum["margin"])})
		if decided == "OT":
			_add(found, "overtime", 48, winner, {"scorer": str((sum["decider"] as Dictionary).get("scorer", "")), "time": int((sum["decider"] as Dictionary).get("time", 0)),
				"period": int((sum["decider"] as Dictionary).get("period", last + 1))})
		elif decided == "SO":
			# A scoreless game settled in a shootout is the story, ahead of the shutout it also is.
			_add(found, "shootout", 72 if int(sum["total"]) <= 1 else 44, winner, {})
		else:
			var decider: Dictionary = sum["decider"]
			var length := int(facts.get("period_seconds", 1200))
			if not decider.is_empty() and int(decider["period"]) == last and int(decider["time"]) >= length - 300 and int(sum["margin"]) <= 2:
				_add(found, "late_winner", 50 + (8 if int(decider["time"]) >= length - 60 else 0), winner, {"scorer": str(decider["scorer"]), "time": int(decider["time"]), "left": length - int(decider["time"])})
		_goalie_stories(found, facts, sum)
		_special_teams(found, facts, sum)
		_upset(found, facts, winner)
		_team_streaks(found, facts, winner, loser)
	for key: String in players:
		var player: Dictionary = players[key]
		var side := int(player["side"])
		var goals := int(player["g"])
		var points := goals + int(player["a"])
		if goals >= 3:
			_add(found, "hat_trick", 62 + 8 * (goals - 3) + (4 if side == winner else 0), side, {"player": key, "goals": goals})
		elif points >= 3:
			_add(found, "big_night", 40 + 8 * (points - 3) + (4 if side == winner else 0), side, {"player": key, "points": points})
		_milestones(found, facts, key, player)
		if bool(player["rookie"]) and not player.has("sv") and points >= 2 and goals < 3:
			_add(found, "rookie_night", 32 + 5 * points, side, {"player": key, "points": points})
		if bool(player["rookie"]) and player.has("sv") and int(player["w"]) > 0 and int(player["sv"]) >= 30:
			_add(found, "rookie_night", 40, side, {"player": key, "saves": int(player["sv"])})
	var streaks: Dictionary = facts.get("streaks", {})
	for key: String in streaks:
		if not players.has(key):
			continue
		var run: Dictionary = streaks[key]
		var side := int(players[key]["side"])
		if int(run["goals"]) >= 3:
			_add(found, "goal_streak", 30 + 4 * int(run["goals"]), side, {"player": key, "games": int(run["goals"])})
		elif int(run["points"]) >= 5:
			_add(found, "point_streak", 26 + 2 * int(run["points"]), side, {"player": key, "games": int(run["points"])})
		if int(run["wins"]) >= 4:
			_add(found, "goalie_streak", 28 + 3 * int(run["wins"]), side, {"player": key, "games": int(run["wins"])})
	for hurt: Dictionary in facts.get("hurt", []):
		if players.has(str(hurt["player"])) and int(hurt["days"]) >= 5:
			_add(found, "injury", 26 + mini(int(hurt["days"]), 60) / 3, int(players[hurt["player"]]["side"]), {"player": str(hurt["player"]), "what": str(hurt["what"]), "days": int(hurt["days"])})
	for back: Dictionary in facts.get("back", []):
		if players.has(str(back["player"])) and int(back["days"]) >= 7:
			var player: Dictionary = players[back["player"]]
			_add(found, "return", 24 + mini(int(back["days"]), 40) / 4 + 6 * (int(player["g"]) + int(player["a"])), int(player["side"]), {"player": str(back["player"]), "days": int(back["days"])})
	if not playoff:
		var own: Dictionary = teams[int(facts.get("side", 0))]
		if int(own["gp"]) == 1:
			_add(found, "opener", 36, int(facts.get("side", 0)), {})
		if bool(facts.get("last_game", false)):
			_add(found, "finale", 30, int(facts.get("side", 0)), {})
		if str(teams[0]["division"]) != "" and teams[0]["division"] == teams[1]["division"] and teams[0]["conference"] == teams[1]["conference"]:
			_add(found, "rivalry", 14, -1, {"division": str(teams[0]["division"]), "h2h": facts.get("h2h", [0, 0])})
	_add(found, "result", 10, winner, {})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["score"]) != int(b["score"]):
			return int(a["score"]) > int(b["score"])
		return TAGS.find(a["tag"]) < TAGS.find(b["tag"]))
	return found


static func _add(found: Array[Dictionary], tag: String, score: int, side: int, more: Dictionary) -> void:
	var story := {"tag": tag, "score": score, "side": side}
	story.merge(more)
	found.append(story)


static func _playoff_stories(found: Array[Dictionary], facts: Dictionary, winner: int) -> void:
	var series: Dictionary = facts.get("series", {})
	if series.is_empty() or winner < 0:
		return
	var wins: Array = series["wins"]
	var need := int(series["best_of"]) / 2 + 1
	var more := {"wins": [int(wins[0]), int(wins[1])], "round": str(series["round"]), "game": int(series["game"]), "best_of": int(series["best_of"])}
	if bool(series["over"]):
		more["sweep"] = int(wins[1 - winner]) == 0 and need > 1
		more["distance"] = int(series["game"]) == int(series["best_of"]) and need > 1
		_add(found, "champion" if bool(series["final"]) else "series_won", 100 if bool(series["final"]) else 90, winner, more)
		return
	var state := "lead"
	if int(wins[0]) == int(wins[1]):
		state = "tied"
	elif int(wins[winner]) == need - 1 and int(wins[winner]) > int(wins[1 - winner]):
		state = "brink"
	elif int(wins[winner]) < int(wins[1 - winner]):
		state = "alive" if int(wins[1 - winner]) == need - 1 else "closer"
	if int(series["game"]) == 1:
		state = "opener"
	more["state"] = state
	_add(found, "series_state", {"brink": 46, "alive": 52, "tied": 40, "opener": 38}.get(state, 34), winner, more)


static func _goalie_stories(found: Array[Dictionary], facts: Dictionary, sum: Dictionary) -> void:
	var winner := int(sum["winner"])
	var loser := int(sum["loser"])
	var players: Dictionary = facts["players"]
	var goalies: Array = facts.get("goalies", [[], []])
	var shots: Array = facts["shots"]
	var first: Array[Dictionary] = [{}, {}]
	for side in 2:
		if not (goalies[side] as Array).is_empty() and players.has(str(goalies[side][0])):
			first[side] = players[goalies[side][0]]
	var keeper := first[winner]
	if int(facts["goals"][loser]) == 0 and not keeper.is_empty():
		var alone := (goalies[winner] as Array).size() == 1
		_add(found, "shutout", 55 + mini(int(keeper.get("sv", 0)), 45) / 5, winner, {
			"player": str(goalies[winner][0]) if alone else "", "saves": int(shots[loser]), "season": int(keeper.get("season_so", 0)) if alone else 0,
			"first": alone and int(keeper.get("career_so", 0)) == 1 and int(keeper.get("age", 30)) <= 25 and not bool(facts.get("playoff", false))})
	if keeper.is_empty() or first[loser].is_empty():
		return
	var saves := int(keeper.get("sv", 0))
	if int(shots[loser]) - int(shots[winner]) >= 12 and saves >= 35 and int(sum["margin"]) <= 2:
		_add(found, "stolen", 52 + (saves - 35) / 2, winner, {"player": str(goalies[winner][0]), "saves": saves, "shots": [int(shots[0]), int(shots[1])]})
	var other := int(first[loser].get("sv", 0))
	if int(sum["total"]) - int(sum["empty"]) <= 3 and int(sum["margin"]) <= 1 + int(sum["empty"]) and saves >= 25 and other >= 25:
		_add(found, "goalie_duel", 46 + (saves + other - 50) / 4, -1, {"players": [str(goalies[0][0]), str(goalies[1][0])], "saves": [int(first[0].get("sv", 0)), int(first[1].get("sv", 0))]})


static func _special_teams(found: Array[Dictionary], facts: Dictionary, sum: Dictionary) -> void:
	var stats: Array = facts.get("stats", [])
	if stats.size() != 2:
		return
	var winner := int(sum["winner"])
	var loser := int(sum["loser"])
	var goals := int(stats[winner]["ppg"])
	var against := int(stats[loser]["ppg"])
	var short := 0
	for goal: Dictionary in facts["scoring"]:
		short += int(int(goal["side"]) == winner and goal["strength"] == "SH")
	var decider: Dictionary = sum["decider"]
	var more := {"goals": goals, "chances": int(stats[winner]["pp"]), "against": against, "killed": int(stats[loser]["pp"]) - against, "faced": int(stats[loser]["pp"]), "short": short}
	if goals >= 2 and goals - against >= int(sum["margin"]):
		_add(found, "special_teams", 42 + 4 * goals, winner, more.merged({"how": "power_play"}))
	elif short > 0 and str(decider.get("strength", "")) == "SH":
		_add(found, "special_teams", 50, winner, more.merged({"how": "short_handed"}))
	elif against == 0 and int(stats[loser]["pp"]) >= 5 and int(sum["margin"]) <= 2:
		_add(found, "special_teams", 40 + int(stats[loser]["pp"]), winner, more.merged({"how": "penalty_kill"}))
	elif str(decider.get("strength", "")) == "PP" and int(sum["margin"]) == 1:
		_add(found, "special_teams", 38, winner, more.merged({"how": "power_play_winner"}))


static func _upset(found: Array[Dictionary], facts: Dictionary, winner: int) -> void:
	var teams: Array = facts["teams"]
	var better: Dictionary = teams[1 - winner]
	var worse: Dictionary = teams[winner]
	var gap := 0.0
	if not bool(facts.get("playoff", false)) and int(better["gp"]) >= 15 and int(worse["gp"]) >= 15:
		# Points per game before tonight is close enough to how good each has been.
		gap = (float(better["points"]) / float(better["gp"]) - float(worse["points"]) / float(worse["gp"])) * 20.0
		if int(worse["place"]) - int(better["place"]) < int(better["teams"]) / 3:
			gap = 0.0
	elif int(better["gp"]) < 15:
		gap = float(int(better["overall"]) - int(worse["overall"])) * 1.2
	if gap >= 5.0:
		var early := int(better["gp"]) < 15
		_add(found, "upset", 34 + mini(int(gap), 12) if early else 40 + mini(int(gap), 20), winner, {"places": [int(teams[0]["place"]), int(teams[1]["place"])], "early": early})


static func _team_streaks(found: Array[Dictionary], facts: Dictionary, winner: int, loser: int) -> void:
	var teams: Array = facts["teams"]
	var won := _streak(str(teams[winner]["after"]), "W")
	var was_losing := _losing(str(teams[winner]["before"]))
	var was_winning := _streak(str(teams[loser]["before"]), "W")
	var lost := _losing(str(teams[loser]["after"]))
	if won >= 4:
		_add(found, "win_streak", 26 + 5 * won, winner, {"games": won})
	if was_losing >= 4:
		_add(found, "streak_snapped", 38 + 3 * was_losing, winner, {"games": was_losing})
	if was_winning >= 5:
		_add(found, "streak_ended", 38 + 3 * was_winning, loser, {"games": was_winning})
	if lost >= 5 and str(teams[loser]["after"]).begins_with("L"):
		_add(found, "losing_streak", 26 + 5 * lost, loser, {"games": lost})


## The length of a streak text such as "W3" if it is of the given kind.
static func _streak(text: String, kind: String) -> int:
	return int(text.substr(1)) if text.begins_with(kind) else 0


## Regulation losses in a row. Overtime losses are their own letter, so they end the run, which is how the standings count.
static func _losing(text: String) -> int:
	return _streak(text, "L")


static func _milestones(found: Array[Dictionary], facts: Dictionary, key: String, player: Dictionary) -> void:
	if bool(facts.get("playoff", false)):
		return
	var side := int(player["side"])
	var goals := int(player["g"])
	var points := goals + int(player["a"])
	var career_goals := int(player["career_g"])
	var career_points := int(player["career_p"])
	var games := int(player["career_gp"])
	# A new league has no history, so a veteran's first goal in it is not the first of his career.
	var young := int(player.get("age", 30)) <= 24
	if goals > 0 and career_goals == goals and young:
		_add(found, "milestone", 46 + (6 if bool(player["rookie"]) else 0), side, {"player": key, "what": "first_goal", "games": games})
	elif points > 0 and career_points == points and young:
		_add(found, "milestone", 36, side, {"player": key, "what": "first_point", "games": games})
	for step: int in [50, 100]:
		# Goals count in fifties from 50, points in hundreds.
		var total := career_goals if step == 50 else career_points
		var gained := goals if step == 50 else points
		if gained > 0 and total >= step and total / step > (total - gained) / step:
			_add(found, "milestone", 48 + mini(total / step, 10) * 2, side, {"player": key, "what": "goals" if step == 50 else "points", "number": total / step * step})
	if games >= 100 and games % 100 == 0:
		_add(found, "milestone", 30 + mini(games / 100, 12), side, {"player": key, "what": "games", "number": games})
	var season := int(player["season_g"])
	for mark: int in [20, 30, 40, 50, 60]:
		if goals > 0 and season >= mark and season - goals < mark:
			_add(found, "milestone", 30 + mark / 2, side, {"player": key, "what": "season_goals", "number": mark})
	if player.has("sv") and int(player["w"]) > 0:
		var wins := int(player["career_w"])
		if wins == 1 and int(player.get("age", 30)) <= 25:
			_add(found, "milestone", 46, side, {"player": key, "what": "first_win", "saves": int(player["sv"])})
		elif wins % 50 == 0:
			_add(found, "milestone", 44 + mini(wins / 50, 8) * 2, side, {"player": key, "what": "wins", "number": wins})
