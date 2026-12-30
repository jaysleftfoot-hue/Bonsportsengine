class_name GameFacts
extends RefCounted
## The fact sheet of one finished game: everything the newspaper may say about it, and nothing else.
## It is plain data (texts, numbers, lists) so that it can be saved, shown later and handed to any writer.
## Build it right after the game was recorded, while the box score is still there.
## Numbers read back from a save are decimals, so read them with int().

## Which side of the playoff line a team is on needs most of a season to mean anything.
const RACE_FROM := 0.6


## `side` is whose paper this is: 0 for the home team, 1 for the away team.
static func build(league: League, fixture: Fixture, desk: Newsroom, side := 0) -> Dictionary:
	var result := fixture.result
	var sides: Array[Team] = [fixture.home, fixture.away]
	# The two clubs' players by id, for this one sheet: looking each up in the whole league is slow.
	_by_id.clear()
	for team in sides:
		for player in team.everyone():
			_by_id[player.id] = player
	var iso := league.date_text(fixture.day)
	var facts := {
		"kind": "game", "year": league.year, "day": fixture.day, "iso": iso, "date": PaperText.long_date(iso),
		"season": league.season_text(), "league": league.name, "side": side,
		"periods": int(league.rules["periods"]), "period_seconds": int(float(league.rules["period_minutes"]) * 60.0), "decided": result.decided_in,
		"goals": [result.goals[0], result.goals[1]], "shots": [result.shots[0], result.shots[1]],
		"playoff": fixture.is_playoff(), "title": CupDesk.cup_name(league),
		"players": {}, "stories": [],
	}
	var seen := _look_back(league, fixture)
	var table := league.standings()
	var teams: Array = []
	for i in 2:
		teams.append(_team(league, sides[i], seen["letters"][i], TeamForm.letter(fixture, sides[i]), table.find(sides[i]) + 1, fixture.is_playoff()))
	facts["teams"] = teams
	facts["h2h"] = seen["h2h"]
	facts["season_games"] = int(league.rules["games_per_team"])
	_add_scoring(league, facts, result)
	_add_box(league, facts, result, sides, desk)
	if result.team_stats.size() == 2:
		var stats: Array = []
		for i in 2:
			var line := {}
			for key: String in ["pp", "ppg", "hits", "blocks", "faceoffs", "pim"]:
				line[key] = int(result.team_stats[i].get(key, 0))
			stats.append(line)
		facts["stats"] = stats
	if fixture.is_playoff() and league.playoffs:
		facts["series"] = _series(league, fixture)
	elif bool(league.rules["playoffs"]) and seen["played"] >= RACE_FROM:
		var race := race_of(league, seen["left"])
		var now: Array = []
		for i in 2:
			var entry: Dictionary = race[sides[i].id]
			entry["new_in"] = bool(entry["in"]) and not desk.clinched.has(sides[i].id)
			entry["new_out"] = bool(entry["out"]) and not desk.eliminated.has(sides[i].id)
			now.append(entry)
		facts["race"] = now
	_add_table(league, facts, sides[side], table)
	var next := league.next_fixture(sides[side])
	if next:
		var at_home := next.home == sides[side]
		var other := next.away if at_home else next.home
		facts["next"] = {
			"city": other.city, "name": other.name, "home": at_home, "date": PaperText.long_date(league.date_text(next.day)),
			"record": other.record_text(), "playoff": next.is_playoff(), "days": next.day - fixture.day,
		}
	facts["last_game"] = not fixture.is_playoff() and int(seen["left"].get(sides[side].id, 0)) == 0
	PaperContext.add(league, fixture, facts, desk)
	_by_id.clear()
	return facts


static var _by_id := {}


## A player of this game by id: from the two clubs if he is there, else from the whole league.
static func find(league: League, id: int) -> Player:
	return _by_id[id] if _by_id.has(id) else league.player_by_id(id)


## One pass over the schedule: both teams' earlier results, their games against each other, how much of the
## season is played and how many games each team has left.
static func _look_back(league: League, fixture: Fixture) -> Dictionary:
	var letters: Array = [[], []]
	var h2h: Array[int] = [0, 0]
	var left := {}
	var open: Array[Fixture] = []
	var done := 0
	var total := 0
	var playoff := fixture.is_playoff()
	for other in league.fixtures:
		if other.is_playoff():
			continue
		total += 1
		if other.result == null:
			# Who has how many games left is only asked late in the season; see below.
			open.append(other)
			continue
		done += 1
		var has_home := other.home == fixture.home or other.away == fixture.home
		var has_away := other.home == fixture.away or other.away == fixture.away
		if not has_home and not has_away:
			continue
		if has_home and has_away:
			var winner := other.result.winner()
			if winner >= 0:
				h2h[0 if (other.home if winner == 0 else other.away) == fixture.home else 1] += 1
		if other == fixture or playoff:
			continue
		if has_home:
			(letters[0] as Array).append(TeamForm.letter(other, fixture.home))
		if has_away:
			(letters[1] as Array).append(TeamForm.letter(other, fixture.away))
	if done >= total * RACE_FROM or open.size() < 40:
		for other: Fixture in open:
			left[other.home.id] = int(left.get(other.home.id, 0)) + 1
			left[other.away.id] = int(left.get(other.away.id, 0)) + 1
	else:
		# Early on, it is enough that both teams have games left.
		left[fixture.home.id] = 1
		left[fixture.away.id] = 1
	return {"letters": letters, "h2h": h2h, "left": left, "played": done / float(maxi(total, 1))}


## `before` is the team's earlier results this season as letters, `now` the letter of this game.
static func _team(league: League, team: Team, before: Array, now: String, place: int, playoff: bool) -> Dictionary:
	var after := before.duplicate()
	if not playoff:
		after.append(now)
	return {
		"id": team.id, "city": team.city, "name": team.name, "color": team.primary.to_html(false), "color2": team.secondary.to_html(false),
		"conference": team.conference, "division": team.division, "record": team.record_text(), "gp": team.games_played(),
		"points": team.points(league.rules), "place": place, "teams": league.teams.size(), "overall": team.overall(),
		"before": TeamForm.streak(before), "after": TeamForm.streak(after), "letter": now,
		"diff": team.count("gf") - team.count("ga"),
	}


static func _add_scoring(league: League, facts: Dictionary, result: GameResult) -> void:
	var columns := int(facts["periods"])
	for goal in result.scoring:
		columns = maxi(columns, int(goal["period"]))
	if result.decided_in == "OT":
		columns = maxi(columns, int(facts["periods"]) + 1)
	var by_period: Array = [[], []]
	for i in 2:
		for period in columns:
			(by_period[i] as Array).append(0)
	var tally: Array[int] = [0, 0]
	var scoring: Array = []
	for goal in result.scoring:
		var who := int(goal["side"])
		tally[who] += 1
		by_period[who][int(goal["period"]) - 1] += 1
		var helpers: Array = []
		for id: int in goal["assists"]:
			helpers.append(_remember(league, facts, id, who, result))
		scoring.append({
			"period": int(goal["period"]), "time": int(goal["time"]), "side": who, "scorer": _remember(league, facts, int(goal["scorer"]), who, result),
			"assists": helpers, "strength": str(goal.get("strength", "EV")), "empty": bool(goal.get("empty_net", false)),
			"home": tally[0], "away": tally[1],
		})
	facts["scoring"] = scoring
	facts["by_period"] = by_period


## Puts a player on the sheet, once, and returns his key there. An unknown id gives "".
static func _remember(league: League, facts: Dictionary, id: int, side: int, result: GameResult) -> String:
	var key := str(id)
	var players: Dictionary = facts["players"]
	if players.has(key):
		return key
	var player := find(league, id)
	if player == null:
		return ""
	var line: Dictionary = result.box.get(id, {})
	var playoff := bool(facts["playoff"])
	var season := player.playoff_stats if playoff else player.stats
	var career := player.career_totals()
	var entry := {
		"first": player.first_name, "last": player.last_name, "position": player.position, "number": player.number, "age": player.age,
		"side": side, "rookie": player.career.is_empty() and player.age <= 23,
		"g": int(line.get("g", 0)), "a": int(line.get("a", 0)), "s": int(line.get("s", 0)), "pim": int(line.get("pim", 0)),
		"season_g": int(season.get("g", 0)), "season_a": int(season.get("a", 0)), "season_gp": int(season.get("gp", 0)),
		"career_g": int(career.get("g", 0)), "career_p": int(career.get("g", 0)) + int(career.get("a", 0)), "career_gp": int(career.get("gp", 0)),
	}
	if player.is_goalie():
		entry["sv"] = int(line.get("sv", 0))
		entry["ga"] = int(line.get("ga", 0))
		entry["w"] = int(line.get("w", 0))
		entry["so"] = int(line.get("so", 0))
		entry["minutes"] = int(float(line.get("toi", 0)) / 60.0)
		entry["season_w"] = int(season.get("w", 0))
		entry["season_so"] = int(season.get("so", 0))
		entry["career_w"] = int(career.get("w", 0))
		entry["career_so"] = int(career.get("so", 0))
	players[key] = entry
	return key


## Goalies, penalties, the three stars, injuries, returns and streaks, from the box score.
static func _add_box(league: League, facts: Dictionary, result: GameResult, sides: Array[Team], desk: Newsroom) -> void:
	var goalies: Array = [[], []]
	var penalties: Array = [[], []]
	var rated: Array = []
	var streaks := {}
	var back: Array = []
	var winner := result.winner()
	var decider := _winning_goal(facts)
	for i in 2:
		for player in sides[i].everyone():
			if not result.box.has(player.id):
				continue
			var line: Dictionary = result.box[player.id]
			var score := 0.0
			if player.is_goalie():
				var faced := int(line.get("sv", 0)) + int(line.get("ga", 0))
				if faced == 0 and float(line.get("toi", 0)) <= 0.0:
					continue
				(goalies[i] as Array).append([float(line.get("toi", 0)), _remember(league, facts, player.id, i, result)])
				score = (int(line.get("sv", 0)) - 0.9 * faced) * 1.3 + int(line.get("w", 0)) * 1.5 + int(line.get("so", 0)) * 2.5
			else:
				score = int(line.get("g", 0)) * 3.0 + int(line.get("a", 0)) * 2.0 + int(line.get("s", 0)) * 0.1
				if decider.get("scorer", "") == str(player.id):
					score += 1.5
			if i == winner:
				score += 0.75
			# The id settles ties, so the same game always has the same stars.
			rated.append([score, -player.id, i])
			if int(line.get("pim", 0)) > 0:
				(penalties[i] as Array).append([int(line["pim"]), _remember(league, facts, player.id, i, result)])
			var run: Array = desk.runs.get(player.id, [])
			var wins := int(desk.goalie_wins.get(player.id, 0))
			if (run.size() >= 2 and (int(run[0]) >= 5 or int(run[1]) >= 3)) or wins >= 4:
				streaks[_remember(league, facts, player.id, i, result)] = {"points": int(run[0]) if run.size() > 0 else 0, "goals": int(run[1]) if run.size() > 1 else 0, "wins": wins}
			if desk.returned.has(player.id):
				back.append({"player": _remember(league, facts, player.id, i, result), "days": int(desk.returned[player.id])})
			var career_games := int(player.career_totals().get("gp", 0))
			if not bool(facts["playoff"]) and career_games >= 100 and career_games % 100 == 0:
				_remember(league, facts, player.id, i, result)
	for i in 2:
		(goalies[i] as Array).sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		goalies[i] = (goalies[i] as Array).map(func(entry: Array) -> String: return entry[1])
		(penalties[i] as Array).sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	rated.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] > b[1])
	var stars: Array = []
	for entry: Array in rated.slice(0, 3):
		stars.append(_remember(league, facts, -int(entry[1]), int(entry[2]), result))
	var hurt: Array = []
	for injury in result.injuries:
		var player: Player = injury["player"]
		for i in 2:
			if sides[i].has_player(player):
				hurt.append({"player": _remember(league, facts, player.id, i, result), "what": str(injury["kind"]).to_lower(), "days": int(injury["days"])})
	facts["goalies"] = goalies
	facts["penalties"] = penalties
	facts["stars"] = stars
	facts["hurt"] = hurt
	facts["back"] = back
	facts["streaks"] = streaks


## The goal that put the winner ahead for good: one more than the loser ended with. Empty for ties and shootouts.
static func _winning_goal(facts: Dictionary) -> Dictionary:
	var goals: Array = facts["goals"]
	if int(goals[0]) == int(goals[1]) or facts["decided"] == "SO":
		return {}
	var winner := 0 if int(goals[0]) > int(goals[1]) else 1
	var needed := int(goals[1 - winner]) + 1
	for goal: Dictionary in facts.get("scoring", []):
		if int(goal["side"]) == winner and int(goal["home" if winner == 0 else "away"]) == needed:
			return goal
	return {}


## Where the series stands after this game. Wins are in the order home, away.
static func _series(league: League, fixture: Fixture) -> Dictionary:
	var playoffs := league.playoffs
	# The round this game belongs to is the last one that has both teams.
	for index in range(playoffs.rounds.size() - 1, -1, -1):
		for series: Playoffs.Series in playoffs.rounds[index]:
			if series.low and fixture.involves(series.high) and fixture.involves(series.low):
				var home_is_high := fixture.home == series.high
				var wins: Array[int] = [series.wins[0 if home_is_high else 1], series.wins[1 if home_is_high else 0]]
				return {
					"round": playoffs.round_name(index), "final": playoffs.rounds[index].size() == 1 and playoffs.round_count() == index + 1,
					"game": wins[0] + wins[1], "best_of": series.best_of, "wins": wins, "over": series.winner() != null,
				}
	return {}


## Every team's place in the playoff race: { id: { in, out, place, gap, spots } }. "in" and "out" are only true
## when nothing can change them any more. `left` is the games each team has left.
static func race_of(league: League, left: Dictionary) -> Dictionary:
	var race := {}
	var count := Playoffs.team_count(league)
	var wild := Playoffs.has_wild_cards(league)
	var conferences := {}
	for team in league.teams:
		(conferences.get_or_add(team.conference, []) as Array).append(team)
	var groups: Array = conferences.values()
	if groups.size() < 2 or count % groups.size() != 0 or groups.any(func(group: Array) -> bool: return group.size() < count / groups.size()):
		groups = [league.teams.duplicate()]
	var by_conference := groups.size() > 1
	var spots := count / groups.size()
	var win := int(league.rules["points_win"])
	var table := league.standings()
	# Worked out once: the loops below ask for them many times.
	var place := {}
	var has := {}
	var top := {}
	for index in table.size():
		var team := table[index]
		place[team.id] = index
		has[team.id] = team.points(league.rules)
		top[team.id] = int(has[team.id]) + int(left.get(team.id, 0)) * win
	for group: Array in groups:
		group.sort_custom(func(a: Team, b: Team) -> bool: return int(place[a.id]) < int(place[b.id]))
		var cut := int(has[(group[spots - 1] as Team).id]) if group.size() >= spots else 0
		var first_out := int(has[(group[spots] as Team).id]) if group.size() > spots else 0
		for index in group.size():
			var team: Team = group[index]
			var points := int(has[team.id])
			var most := int(top[team.id])
			# How many others can still finish level or ahead, and how many are ahead for good.
			var can_catch := 0
			var ahead := 0
			var ahead_in_division := 0
			var catch_in_division := 0
			for other: Team in group:
				if other == team:
					continue
				if int(top[other.id]) >= points:
					can_catch += 1
					catch_in_division += int(other.division == team.division)
				if int(has[other.id]) > most:
					ahead += 1
					ahead_in_division += int(other.division == team.division)
			var is_in := can_catch < spots
			var is_out := ahead >= spots
			if wild:
				is_in = catch_in_division < 3 or can_catch < spots - 3
				is_out = ahead >= spots and ahead_in_division >= 3
			race[team.id] = {
				"in": is_in and group.size() > spots, "out": is_out, "place": index + 1, "spots": spots, "group": team.conference if by_conference else "",
				"gap": points - first_out if index < spots else points - cut,
			}
	return race


## The part of the standings the paper's team is in: its division, or the league's top when there are none.
static func _add_table(league: League, facts: Dictionary, team: Team, table: Array[Team]) -> void:
	var rows: Array = []
	var members := table.filter(func(other: Team) -> bool: return other.division == team.division and other.conference == team.conference)
	var title := team.division
	if team.division == "" or members.size() < 3 or members.size() == table.size():
		members = table
		title = league.name
	var at := members.find(team)
	var first := clampi(at - 4, 0, maxi(members.size() - 8, 0))
	for index in range(first, mini(first + 8, members.size())):
		var other: Team = members[index]
		rows.append({"place": index + 1, "name": other.name if other.name != "" else other.city, "gp": other.games_played(), "record": other.record_text(), "points": other.points(league.rules), "own": other == team})
	facts["table"] = rows
	facts["table_title"] = title
