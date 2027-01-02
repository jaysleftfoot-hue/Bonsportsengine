extends "res://tests/test_base.gd"
## The rules of the pros in the same engine: quarters, six fouls, the minutes, the score, and what happens when a watched game is
## left in the middle.


func _init() -> void:
	var league := _new_league()
	for team in league.teams:
		team.set_order()
	var wrong := {}
	var most_fouls := 0
	for i in 80:
		var sim := GameSim.new()
		sim.rules = GameRules.pro()
		sim.rng.seed = 500 + i
		_add_up(sim._run(league.teams[i], league.teams[319 - i], false), wrong)
		for man: GameSim.Man in sim._sides[0].men + sim._sides[1].men:
			most_fouls = maxi(most_fouls, man.pf)
	_check(wrong.is_empty(), "80 games keep to the rules of the pros %s" % wrong)
	_check(most_fouls == 6, "the sixth foul is the last one (%d)" % most_fouls)
	# Left at any moment, the rest is played by the odds and nothing gets lost.
	# On the floor the clock runs on for a moment after a basket without anybody getting minutes for it.
	wrong = {}
	for i in 9:
		var live := LiveGame.new()
		live.rules = GameRules.pro() if i % 3 > 0 else GameRules.new()
		live.quick = true
		live.begin(league.teams[i], league.teams[40 + i], false, 90 + i, false)
		for n in i * 900:
			live.step()
		var so_far := [live.squad(0).points, live.squad(1).points]
		live.by_odds()
		if live.phase != LiveGame.Phase.OVER or live.result.score[0] < so_far[0] or live.result.score[1] < so_far[1]:
			wrong["lost points"] = i
		_add_up(live.result, wrong, live.rules, 250.0)
	_check(wrong.is_empty(), "a game that is left in the middle ends properly %s" % wrong)
	var rules := GameRules.pro()
	_check(rules.free_throws(4, 2, 0) == 0 and rules.free_throws(5, 2, 0) == 2 and rules.free_throws(3, 4, 2) == 2, "two free throws from the fifth team foul, or the second late one")
	_check(GameRules.new().free_throws(7, 1, 0) == 1 and GameRules.new().free_throws(10, 1, 0) == 2, "one and one in college")
	_check([1, 2, 3, 4].map(func(period: int) -> int: return rules.starts(period, 0)) == [1, 1, 1, 0], "who starts each quarter")
	_finish()


func _add_up(result: GameResult, wrong: Dictionary, rules := GameRules.pro(), loose := 60.0) -> void:
	if result.score[0] == result.score[1]:
		wrong["a tie"] = result.score
	if result.periods.size() < rules.periods:
		wrong["a period is missing"] = result.periods.size()
	var seconds := [0.0, 0.0]
	var points := [0, 0]
	for key: String in result.box:
		var line: Dictionary = result.box[key]
		seconds[int(line["side"])] += float(line["sec"])
		points[int(line["side"])] += int(line["pts"])
		if line["pf"] > rules.foul_limit:
			wrong["too many fouls"] = line["pf"]
		if line["pts"] != line["ftm"] + 2 * line["fgm"] + line["tpm"]:
			wrong["a line that doesn't add up"] = line
	for side in 2:
		if points[side] != result.score[side]:
			wrong["points that don't add up"] = [points, result.score]
		if absf(seconds[side] - 5.0 * (rules.whole() + 300.0 * (result.periods.size() - rules.periods))) > loose:
			wrong["five men all the time"] = seconds
