extends "res://tests/test_base.gd"
## The game engine: box scores that add up, the rules, real averages, and what decides games.


func _init() -> void:
	var league := _new_league()
	for team in league.teams:
		team.set_order()
	var home := league.teams[10]
	var away := league.teams[11]
	var first := GameSim.play(home, away, false, 77, true)
	_check(JSON.stringify(first.to_dict()) == JSON.stringify(GameSim.play(home, away, false, 77, true).to_dict()), "the same luck gives the same game")
	var ends := {}
	for i in 30:
		ends[str(GameSim.play(home, away, false, i, false).score)] = true
	_check(ends.size() > 24, "the same two teams end differently every time (%d of 30)" % ends.size())
	_rules(league)
	_averages(league)
	_what_counts(league)
	_check(JSON.stringify(GameResult.from_dict(JSON.parse_string(JSON.stringify(first.to_dict()))).to_dict()) == JSON.stringify(first.to_dict()), "a result can be saved")
	_finish()


func _rules(league: League) -> void:
	var wrong := {}
	var overtimes := 0
	for i in 160:
		var home := league.teams[i]
		var result := GameSim.play(home, league.teams[319 - i], i % 5 == 0, 1000 + i, true)
		overtimes += int(result.overtimes() > 0)
		if result.score[0] == result.score[1]:
			wrong["a tie"] = i
		var seconds := [0.0, 0.0]
		var points := [0, 0]
		var starters := [0, 0]
		for key: String in result.box:
			var line: Dictionary = result.box[key]
			var side := int(line["side"])
			seconds[side] += float(line["sec"])
			points[side] += int(line["pts"])
			if line["pf"] > 5:
				wrong["six fouls"] = i
			if line["pts"] != line["ftm"] + 2 * line["fgm"] + line["tpm"] or line["fgm"] > line["fga"] or line["tpm"] > line["tpa"] or line["ftm"] > line["fta"] or line["tpa"] > line["fga"]:
				wrong["a line that doesn't add up"] = line
		for side in 2:
			if points[side] != result.score[side] or int(result.totals[side]["pts"]) != result.score[side]:
				wrong["points that don't add up"] = i
			if absf(seconds[side] - 5.0 * (2400 + 300 * result.overtimes())) > 60.0:
				wrong["five men all the time"] = seconds
			if result.periods.reduce(func(sum: int, part: Array) -> int: return sum + int(part[side]), 0) != result.score[side]:
				wrong["halves that don't add up"] = i
		_log(result, wrong)
	_check(wrong.is_empty(), "160 games keep to the rules %s" % wrong)
	_check(overtimes > 0 and overtimes < 25, "%d of them went to overtime" % overtimes)


func _log(result: GameResult, wrong: Dictionary) -> void:
	var before: Array = []
	var used := 0
	for line: Array in result.log:
		if not before.is_empty():
			if line[0] == before[0] and line[1] > before[1]:
				wrong["a clock that runs back"] = [before, line]
			if line[4] < before[4] or line[5] < before[5]:
				wrong["points taken away"] = line
			for side in [8, 9]:
				if line[side] < 0 or line[side] > 4 + maxi(line[0] - 2, 0):
					wrong["timeouts"] = line
				# The half ends with one lost if nobody used any, and overtime adds one.
				if line[side] > before[side] and line[0] <= 2:
					wrong["a timeout out of nowhere"] = line
				if line[0] == 2 and line[side] > 3:
					wrong["four timeouts in the second half"] = line
				used += int(line[side] < before[side])
		before = line
	if [before[4], before[5]] != (result.score as Array):
		wrong["a log that ends with another score"] = before
	if used == 0:
		wrong["nobody took a timeout"] = true
	var end := BugState.from_log(result, result.log.size() - 1)
	if not end.finished or end.points != result.score or end.winner != result.winner():
		wrong["a score graphic with another score"] = true


## The average of ten real seasons, 2016 to 2025, and how far off one season may be.
func _averages(league: League) -> void:
	const REAL := {"pts": [72.6, 3.0], "fgm": [25.75, 1.3], "fga": [58.1, 1.8], "tpm": [7.47, 0.8], "tpa": [21.8, 1.6], "ftm": [13.6, 1.4], "fta": [19.2, 1.7], "orb": [10.2, 0.9], "reb": [35.4, 1.8], "ast": [13.4, 1.0], "stl": [6.4, 0.7], "blk": [3.3, 0.5], "tov": [12.6, 0.9], "pf": [17.6, 1.2], "poss": [69.1, 1.6]}
	var sums := {}
	var home_wins := 0
	var games: Array = league.fixtures.slice(0, 1600)
	for i in games.size():
		var fixture: Fixture = games[i]
		var result := GameSim.play(fixture.home, fixture.away, false, 50 + i, false)
		home_wins += int(result.winner() == 0)
		for side in 2:
			for key: String in REAL:
				sums[key] = float(sums.get(key, 0.0)) + float(result.totals[side][key] if key != "reb" else result.totals[side]["orb"] + result.totals[side]["drb"])
	for key: String in REAL:
		var average: float = sums[key] / games.size() / 2.0
		_check(absf(average - REAL[key][0]) <= REAL[key][1], "%s: %.1f a game, really %.1f" % [key, average, REAL[key][0]])
	var share := float(home_wins) / games.size()
	_check(share > 0.55 and share < 0.70, "home teams win %.3f" % share)


## Wins out of 400 against the same team, after everybody got better at some things.
func _wins(league: League, keys: Array, by: int) -> int:
	var one := Team.from_dict(JSON.parse_string(JSON.stringify(league.teams[20].to_dict())))
	var other := Team.from_dict(JSON.parse_string(JSON.stringify(one.to_dict())))
	other.id = "OTHER"
	for player in one.roster:
		for key: String in keys:
			player.ratings[key] = clampi(player.rating(key) + by, 25, 99)
		player.forget()
	one.forget()
	var wins := 0
	for i in 400:
		wins += int(GameSim.play(one, other, true, i, false).winner() == 0)
	return wins


func _what_counts(league: League) -> void:
	var even := _wins(league, [], 0)
	_check(even > 165 and even < 235, "equal teams win about half (%d of 400)" % even)
	var iq := _wins(league, ["offensive_iq", "defensive_iq"], 12)
	_check(iq > 260, "smarter teams win a lot more (%d of 400)" % iq)
	for pair: Array in [["ball_handle", "speed_with_ball"], ["driving_layup", "driving_dunk"], ["steal", "block"], ["speed", "agility"], ["strength", "vertical"], ["three_point", "mid_range"], ["offensive_rebound", "defensive_rebound"], ["interior_defense", "perimeter_defense"]]:
		var wins := _wins(league, pair, 12)
		_check(wins > 195 and wins < iq, "%s and %s help, but less than knowing the game (%d)" % [pair[0], pair[1], wins])
