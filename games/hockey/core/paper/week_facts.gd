class_name WeekFacts
extends RefCounted
## The fact sheet of one week across the league, for the weekly edition. Plain data, like GameFacts.
## Build it when the week's last day is over. Its stories are ranked here too, biggest first.

const TAGS: Array[String] = ["champion", "series", "clinch", "team_streak", "player_week", "team_week", "new_leader", "slump", "roundup"]
const MOVE_WORDS: Array[String] = ["Trade:", " signed ", " re-signed ", " released ", " called up ", " sent down ", " loan", " claimed ", " retired "]


## Days `from` up to but not including `to`. Returns {} when no games were played.
static func build(league: League, desk: Newsroom, from: int, to: int) -> Dictionary:
	var games: Array[Fixture] = []
	var ahead: Array[Fixture] = []
	for fixture in league.fixtures:
		if fixture.result and fixture.day >= from and fixture.day < to:
			games.append(fixture)
		elif fixture.result == null and fixture.day >= to and fixture.day < to + Newsroom.DAYS_IN_WEEK:
			ahead.append(fixture)
	if games.is_empty():
		return {}
	var playoff := games[-1].is_playoff()
	var iso := league.date_text(to)
	var facts := {
		"kind": "week", "year": league.year, "day": from, "week": from / Newsroom.DAYS_IN_WEEK + 1, "iso": iso, "date": PaperText.long_date(iso),
		"from_date": PaperText.short_date(league.date_text(from)), "to_date": PaperText.short_date(league.date_text(to - 1)),
		"league": league.name, "season": league.season_text(), "playoff": playoff, "games": games.size(),
		"title": CupDesk.cup_name(league),
	}
	var by_id := {}
	var team_of := {}
	for team in league.teams:
		for player in team.everyone():
			by_id[player.id] = player
			team_of[player.id] = team
	var own := league.user_team
	if own:
		facts["own"] = _own(league, own, games, ahead)
	_add_teams(league, facts, desk, games)
	_add_players(facts, desk, games, by_id, team_of)
	_add_notes(facts, games, by_id)
	_add_streaks(league, facts, desk, by_id, team_of, playoff)
	var hurt := desk.week_hurt.duplicate()
	hurt.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["overall"]) > int(b["overall"]) if int(a["overall"]) != int(b["overall"]) else str(a["name"]) < str(b["name"]))
	facts["hurt"] = hurt.slice(0, 6)
	facts["clinched"] = desk.week_in.duplicate()
	facts["out"] = desk.week_out.duplicate()
	var moves: Array = []
	for entry in league.news:
		if int(entry["year"]) == league.year and entry["phase"] == league.phase and int(entry["day"]) >= from and int(entry["day"]) <= to:
			var text := str(entry["text"])
			if MOVE_WORDS.any(func(word: String) -> bool: return text.contains(word)) and not text.contains("offered you"):
				moves.append(text)
	facts["moves"] = moves.slice(maxi(moves.size() - 7, 0))
	facts["ahead"] = _ahead(league, ahead, own)
	if playoff and league.playoffs:
		facts["series"] = _series(league)
	facts["stories"] = _stories(facts)
	PaperColumn.add(league, facts, desk)
	return facts


static func _line(team: Team) -> Dictionary:
	return {"id": team.id, "city": team.city, "name": team.name}


## The user's team: what it did this week and what comes next.
static func _own(league: League, team: Team, games: Array[Fixture], ahead: Array[Fixture]) -> Dictionary:
	var results: Array = []
	var letters: Array = []
	for fixture in games:
		if fixture.involves(team):
			var side := 0 if fixture.home == team else 1
			var other := fixture.away if side == 0 else fixture.home
			var letter := TeamForm.letter(fixture, team)
			letters.append(letter)
			results.append({"city": other.city, "name": other.name, "home": side == 0, "for": fixture.result.goals[side], "against": fixture.result.goals[1 - side],
				"letter": letter, "decided": fixture.result.decided_in})
	var next: Array = []
	for fixture in ahead:
		if fixture.involves(team) and next.size() < 3:
			var other := fixture.away if fixture.home == team else fixture.home
			next.append({"city": other.city, "name": other.name, "home": fixture.home == team, "date": PaperText.short_date(league.date_text(fixture.day)), "day": PaperText.weekday(league.date_text(fixture.day))})
	return {"id": team.id, "city": team.city, "name": team.name, "color": team.primary.to_html(false), "color2": team.secondary.to_html(false),
		"results": results, "week": TeamForm.record_text(letters), "record": team.record_text(),
		"place": league.standings().find(team) + 1, "points": team.points(league.rules), "next": next}


## The table, who moved in it, and the best and worst weeks.
static func _add_teams(league: League, facts: Dictionary, desk: Newsroom, games: Array[Fixture]) -> void:
	var table := league.standings()
	var rows: Array = []
	var moves: Array = []
	for index in table.size():
		var team := table[index]
		var was := int(desk.places.get(team.id, 0))
		if index < 10:
			rows.append({"place": index + 1, "name": team.name if team.name != "" else team.city, "gp": team.games_played(), "record": team.record_text(), "points": team.points(league.rules),
				"own": team == league.user_team, "move": was - (index + 1) if was > 0 else 0})
		if was > 0 and was != index + 1:
			moves.append({"city": team.city, "name": team.name, "from": was, "to": index + 1})
	facts["table"] = rows
	facts["leader"] = _line(table[0])
	facts["leader_points"] = table[0].points(league.rules)
	facts["leader_was"] = int(desk.places.get(table[0].id, 0))
	moves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var first := int(a["from"]) - int(a["to"])
		var second := int(b["from"]) - int(b["to"])
		return first > second if first != second else str(a["name"]) < str(b["name"]))
	facts["up"] = moves.filter(func(move: Dictionary) -> bool: return int(move["from"]) - int(move["to"]) >= 2).slice(0, 3)
	moves.reverse()
	facts["down"] = moves.filter(func(move: Dictionary) -> bool: return int(move["to"]) - int(move["from"]) >= 2).slice(0, 3)
	var weeks := {}
	for fixture in games:
		var sides: Array[Team] = [fixture.home, fixture.away]
		for side in 2:
			var week: Dictionary = weeks.get_or_add(sides[side].id, {"city": sides[side].city, "name": sides[side].name, "w": 0, "l": 0, "o": 0, "gf": 0, "ga": 0})
			var letter := TeamForm.letter(fixture, sides[side])
			week["w"] = int(week["w"]) + int(letter == "W")
			week["l"] = int(week["l"]) + int(letter == "L")
			week["o"] = int(week["o"]) + int(letter in ["O", "T"])
			week["gf"] = int(week["gf"]) + fixture.result.goals[side]
			week["ga"] = int(week["ga"]) + fixture.result.goals[1 - side]
	var all: Array = weeks.values().filter(func(week: Dictionary) -> bool: return int(week["w"]) + int(week["l"]) + int(week["o"]) >= 2)
	var worth := func(week: Dictionary) -> float:
		return int(week["w"]) * 2.0 + int(week["o"]) - int(week["l"]) * 2.0 + (int(week["gf"]) - int(week["ga"])) * 0.05
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return worth.call(a) > worth.call(b) if worth.call(a) != worth.call(b) else str(a["name"]) < str(b["name"]))
	facts["best"] = all.slice(0, 3).filter(func(week: Dictionary) -> bool: return int(week["l"]) == 0 and int(week["w"]) >= 2)
	facts["worst"] = all.slice(maxi(all.size() - 2, 0)).filter(func(week: Dictionary) -> bool: return int(week["w"]) == 0 and int(week["l"]) >= 2)


## The week's scorers from the goals, its goalies from the desk's count, and the season's leaders.
static func _add_players(facts: Dictionary, desk: Newsroom, games: Array[Fixture], by_id: Dictionary, team_of: Dictionary) -> void:
	var week := {}
	for fixture in games:
		var seen := {}
		for goal in fixture.result.scoring:
			var ids: Array = [int(goal["scorer"])]
			ids.append_array(goal["assists"])
			for index in ids.size():
				var line: Dictionary = week.get_or_add(int(ids[index]), {"g": 0, "a": 0, "gp": 0})
				line["g" if index == 0 else "a"] = int(line["g" if index == 0 else "a"]) + 1
				if not seen.has(int(ids[index])):
					seen[int(ids[index])] = true
					line["gp"] = int(line["gp"]) + 1
	# Ranked as plain lists first (best score, then lowest id), so that only the few who are printed get a full entry.
	var ranked: Array = []
	for id: int in week:
		if by_id.has(id):
			ranked.append([-(int(week[id]["g"]) * 1.3 + int(week[id]["a"])), id, false])
	for id: int in desk.week_goalies:
		if by_id.has(id):
			var line: Dictionary = desk.week_goalies[id]
			var faced := int(line["sv"]) + int(line["ga"])
			if int(line["w"]) >= 2 and faced > 0:
				ranked.append([-(int(line["w"]) * 1.6 + (int(line["sv"]) - 0.905 * faced) * 0.55 + int(line["so"]) * 1.5), id, true])
	ranked.sort()
	var stars: Array = []
	for entry: Array in ranked.slice(0, 3):
		var id := int(entry[1])
		var player: Player = by_id[id]
		var star := {"score": -float(entry[0]), "id": id, "goalie": bool(entry[2]), "first": player.first_name, "last": player.last_name,
			"position": "G" if bool(entry[2]) else player.position, "team": _name(team_of[id] as Team), "city": (team_of[id] as Team).city,
			"rookie": player.career.is_empty() and player.age <= 23}
		if bool(entry[2]):
			var line: Dictionary = desk.week_goalies[id]
			star.merge({"w": int(line["w"]), "gp": int(line["gp"]), "sv": int(line["sv"]), "shots": int(line["sv"]) + int(line["ga"]), "so": int(line["so"])})
		else:
			star.merge({"g": int(week[id]["g"]), "a": int(week[id]["a"])})
		stars.append(star)
	facts["stars"] = stars
	var key := "playoff_stats" if bool(facts["playoff"]) else "stats"
	ranked = []
	for id: int in by_id:
		var player: Player = by_id[id]
		var totals: Dictionary = player.get(key)
		var points := int(totals.get("g", 0)) + int(totals.get("a", 0))
		if points > 0 and not player.is_goalie():
			ranked.append([-points, -int(totals.get("g", 0)), id])
	ranked.sort()
	var leaders: Array = []
	for entry: Array in ranked.slice(0, 5):
		var player: Player = by_id[int(entry[2])]
		leaders.append({"id": int(entry[2]), "first": player.first_name, "last": player.last_name, "team": _name(team_of[int(entry[2])] as Team), "g": -int(entry[1]), "a": -int(entry[0]) + int(entry[1]), "points": -int(entry[0])})
	facts["leaders"] = leaders


## Single games worth a line: the biggest win, the wildest score, hat tricks, shutouts and how many went long.
static func _add_notes(facts: Dictionary, games: Array[Fixture], by_id: Dictionary) -> void:
	var notes: Array = []
	var biggest: Fixture = null
	var wildest: Fixture = null
	var long := 0
	var shutouts := 0
	for fixture in games:
		var result := fixture.result
		var margin := absi(result.goals[0] - result.goals[1])
		if margin >= 4 and (biggest == null or margin > absi(biggest.result.goals[0] - biggest.result.goals[1])):
			biggest = fixture
		if result.goals[0] + result.goals[1] >= 10 and (wildest == null or result.goals[0] + result.goals[1] > wildest.result.goals[0] + wildest.result.goals[1]):
			wildest = fixture
		long += int(result.decided_in != "REG")
		shutouts += int(result.winner() >= 0 and mini(result.goals[0], result.goals[1]) == 0)
		var goals := {}
		for goal in result.scoring:
			goals[int(goal["scorer"])] = int(goals.get(int(goal["scorer"]), 0)) + 1
		for id: int in goals:
			if int(goals[id]) >= 3 and by_id.has(id):
				var player: Player = by_id[id]
				var side := 0 if fixture.home.has_player(player) else 1
				notes.append({"what": "hat_trick", "first": player.first_name, "last": player.last_name, "goals": int(goals[id]),
					"team": _name(fixture.home if side == 0 else fixture.away), "other": _name(fixture.away if side == 0 else fixture.home)})
	for entry: Array in [["blowout", biggest], ["wild", wildest]]:
		var fixture: Fixture = entry[1]
		# In a league without overtime the wildest game can be a tie, which nobody won.
		if fixture and fixture.result.winner() >= 0 and not (entry[0] == "wild" and fixture == biggest):
			var winner := fixture.result.winner()
			notes.append({"what": entry[0], "winner": _name(fixture.home if winner == 0 else fixture.away), "loser": _name(fixture.away if winner == 0 else fixture.home),
				"for": fixture.result.goals[winner], "against": fixture.result.goals[1 - winner], "decided": fixture.result.decided_in})
	facts["notes"] = notes.slice(0, 5)
	facts["long"] = long
	facts["shutouts"] = shutouts


## Who is hot and who is not: teams from the results, players from the desk's running counts.
static func _add_streaks(league: League, facts: Dictionary, desk: Newsroom, by_id: Dictionary, team_of: Dictionary, playoff: bool) -> void:
	var hot: Array = []
	var cold: Array = []
	if not playoff:
		# The desk keeps each team's run as the games come in; the schedule is only read when its count is off
		# (a save loaded in mid-season, say).
		var form := {}
		for team in league.teams:
			var run: Array = desk.form.get(team.id, [])
			var streak := ""
			if run.size() == 3 and int(run[2]) == team.games_played():
				streak = "%s%d" % [run[0], int(run[1])]
			else:
				if form.is_empty():
					form = TeamForm.everyone(league)
				streak = TeamForm.streak(form[team.id])
			var games := int(streak.substr(1)) if streak != "" else 0
			if streak.begins_with("W") and games >= 4:
				hot.append({"what": "team", "city": team.city, "name": team.name, "games": games, "size": games * 3})
			elif streak.begins_with("L") and games >= 4:
				cold.append({"what": "team", "city": team.city, "name": team.name, "games": games, "size": games * 3})
		for id: int in desk.runs:
			if not by_id.has(id):
				continue
			var run: Array = desk.runs[id]
			var player: Player = by_id[id]
			var who := {"first": player.first_name, "last": player.last_name, "team": _name(team_of[id] as Team)}
			if int(run[1]) >= 4:
				hot.append(who.merged({"what": "goals", "games": int(run[1]), "size": int(run[1]) * 3}))
			elif int(run[0]) >= 6:
				hot.append(who.merged({"what": "points", "games": int(run[0]), "size": int(run[0]) * 2}))
			# Only a drought of someone who usually scores is news.
			elif int(run[2]) >= 6 and not player.is_goalie() and player.stat("gp") >= 15 and player.points() >= player.stat("gp") * 0.7:
				cold.append(who.merged({"what": "drought", "games": int(run[2]), "points": player.points(), "size": int(run[2]) * 2}))
		for id: int in desk.goalie_wins:
			if by_id.has(id) and int(desk.goalie_wins[id]) >= 4:
				var player: Player = by_id[id]
				hot.append({"what": "goalie", "first": player.first_name, "last": player.last_name, "team": _name(team_of[id] as Team), "games": int(desk.goalie_wins[id]), "size": int(desk.goalie_wins[id]) * 2})
	for group: Array in [hot, cold]:
		group.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a["size"]) > int(b["size"]) if int(a["size"]) != int(b["size"]) else str(a.get("last", a.get("name", ""))) < str(b.get("last", b.get("name", ""))))
	facts["hot"] = hot.slice(0, 5)
	facts["cold"] = cold.slice(0, 4)


## The games of the coming week that matter most: good teams, close in the table, and the user's own.
static func _ahead(league: League, ahead: Array[Fixture], own: Team) -> Array:
	var table := league.standings()
	var rated: Array = []
	for index in ahead.size():
		var fixture := ahead[index]
		var places: Array[int] = [table.find(fixture.home) + 1, table.find(fixture.away) + 1]
		var worth := 2.0 * table.size() - places[0] - places[1] - absi(places[0] - places[1]) * 0.5
		var why := "top" if maxi(places[0], places[1]) <= maxi(table.size() / 4, 2) else ""
		if fixture.home.division != "" and fixture.home.division == fixture.away.division and fixture.home.conference == fixture.away.conference:
			worth += table.size() * 0.15
			why = "division" if why == "" else why
		if fixture.is_playoff():
			why = "playoff"
		rated.append([worth, -index, {"home": _name(fixture.home), "away": _name(fixture.away), "home_city": fixture.home.city, "away_city": fixture.away.city,
			"day": PaperText.weekday(league.date_text(fixture.day)), "date": PaperText.short_date(league.date_text(fixture.day)),
			"records": [fixture.home.record_text(), fixture.away.record_text()], "places": places, "why": why, "own": own != null and fixture.involves(own)}])
	rated.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] > b[1])
	return rated.slice(0, 4).map(func(entry: Array) -> Dictionary: return entry[2])


## Every series of the round being played, and of the one before if it just ended.
static func _series(league: League) -> Array:
	var playoffs := league.playoffs
	var list: Array = []
	for index in range(maxi(playoffs.rounds.size() - 2, 0), playoffs.rounds.size()):
		for series: Playoffs.Series in playoffs.rounds[index]:
			if series.low == null:
				continue
			var winner := series.winner()
			list.append({"round": playoffs.round_name(index), "high": _name(series.high), "low": _name(series.low), "high_city": series.high.city, "low_city": series.low.city,
				"wins": [series.wins[0], series.wins[1]], "best_of": series.best_of, "over": winner != null, "winner": _name(winner) if winner else "",
				"final": playoffs.round_count() == index + 1, "current": index == playoffs.rounds.size() - 1})
	return list


## What the week was about, biggest first: { tag, score, ... }.
static func _stories(facts: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for series: Dictionary in facts.get("series", []):
		if bool(series["over"]) and bool(series["final"]):
			found.append({"tag": "champion", "score": 100, "series": series})
		elif bool(series["current"]):
			found.append({"tag": "series", "score": 50 + int(series["wins"][0]) + int(series["wins"][1]), "series": series})
	if not (facts["clinched"] as Array).is_empty() or not (facts["out"] as Array).is_empty():
		found.append({"tag": "clinch", "score": 62 + 2 * (facts["clinched"] as Array).size()})
	for entry: Dictionary in facts["hot"]:
		if entry["what"] == "team" and int(entry["games"]) >= 5:
			found.append({"tag": "team_streak", "score": 40 + 4 * int(entry["games"]), "team": entry})
			break
	for entry: Dictionary in facts["cold"]:
		if entry["what"] == "team" and int(entry["games"]) >= 6:
			found.append({"tag": "slump", "score": 30 + 4 * int(entry["games"]), "team": entry})
			break
	if not (facts["stars"] as Array).is_empty():
		var star: Dictionary = facts["stars"][0]
		found.append({"tag": "player_week", "score": 38 + int(float(star["score"]) * 2.2), "star": star})
	if not (facts["best"] as Array).is_empty():
		var best: Dictionary = facts["best"][0]
		found.append({"tag": "team_week", "score": 36 + 6 * int(best["w"]), "team": best})
	if int(facts["leader_was"]) > 1:
		found.append({"tag": "new_leader", "score": 58, "team": facts["leader"], "was": int(facts["leader_was"]), "points": int(facts["leader_points"])})
	found.append({"tag": "roundup", "score": 10})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["score"]) > int(b["score"]) if int(a["score"]) != int(b["score"]) else TAGS.find(a["tag"]) < TAGS.find(b["tag"]))
	return found


## What to call a team in a list: its name, or its city when it has none.
static func _name(team: Team) -> String:
	return team.name if team.name != "" else team.city
