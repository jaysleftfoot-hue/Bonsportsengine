extends "res://tests/test_base.gd"
## The rules of a game played live: overtime, shootouts, icing, the goalie who comes off, and the result it leaves.
##   godot --headless --script res://tests/live_rules_tests.gd

const PLAYOFFS := {"overtime_minutes": 20, "overtime_skaters": 5, "shootout": false, "endless_overtime": true}

var _league: League


func _initialize() -> void:
	_league = _new_league(1)
	_test_shootout_winner()
	_test_overtime()
	_test_playoffs()
	_test_shootout()
	_test_icing()
	_test_waved_off()
	_test_goalie_pulled()
	_test_result()
	_finish()


func _game(number: int, rules := {}) -> LiveGame:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var all := _league.rules.duplicate()
	all.merge(rules, true)
	var count := _league.teams.size()
	var game := LiveGame.new(_league.teams[number * 2 % count], _league.teams[(number * 2 + 1) % count], all, rng)
	var pens: Variant = game.get("pens")
	if pens:
		# These look at the rules alone, without anybody in the box.
		pens.strict = 0.0
	return game


## Plays it out. False when it never ends.
func _play_out(game: LiveGame) -> bool:
	for i in 500000:
		if game.is_over():
			return true
		game.step()
	return false


func _skaters(game: LiveGame, side: int) -> int:
	return game.sides[side].on.filter(func(man: LiveGame.Man) -> bool: return man.role != "G").size()


func _events(game: LiveGame, what: String) -> Array:
	return game.events.filter(func(event: Dictionary) -> bool: return event["what"] == what)


func _test_shootout_winner() -> void:
	var cases := [
		[[true, true], [false, false], 0], [[true], [false], -1], [[false, false, true], [false, false], -1], [[false, false, true], [false, false, false], 0],
		[[false, false, false], [true, true], 1], [[true, false, false], [true, false, false], -1], [[true, false, false, true], [true, false, false], -1],
		[[true, false, false, true], [true, false, false, false], 0], [[false, false], [true, true], 1], [[true, true], [false], -1],
	]
	var right := cases.all(func(each: Array) -> bool: return LiveRules.shootout_winner(each[0], each[1]) == each[2])
	_check(right, "a shootout is decided after three rounds, sooner when it can't be caught up, and round by round after that")


func _test_overtime() -> void:
	var went := 0
	var three := true
	var sudden := true
	var decided := 0
	var ended := true
	for number in range(1, 41):
		if went >= 8:
			break
		var game := _game(number, {"periods": 1, "period_minutes": 1})
		while game.period == 1 and not game.is_over() and game.law.stage == LiveRules.Stage.REGULATION:
			game.step()
		if game.law.stage != LiveRules.Stage.OVERTIME:
			continue
		went += 1
		while not game.is_over():
			game.step()
			if game.law.stage == LiveRules.Stage.OVERTIME and game.phase == LiveGame.Phase.PLAY:
				three = three and _skaters(game, 0) == 3 and _skaters(game, 1) == 3
			if game.clock > 3000.0:
				ended = false
				break
		var goals: Array = game.stats["goals"]
		if game.law.decided_in == "OT":
			decided += 1
			var last: Dictionary = game.result().scoring[-1]
			sudden = sudden and absi(goals[0] - goals[1]) == 1 and last["period"] == 2 and game.is_over()
		else:
			sudden = sudden and game.law.decided_in == "SO" and absi(goals[0] - goals[1]) == 1
	_check(went >= 5 and ended, "tied games go on (%d of them) and all of them end" % went)
	_check(three, "overtime is three on three, with a goalie each")
	_check(sudden, "the first goal in overtime ends it (%d of %d), and the rest go to a shootout" % [decided, went])


func _test_playoffs() -> void:
	var rules := {"periods": 1, "period_minutes": 1}
	rules.merge(PLAYOFFS)
	rules["overtime_minutes"] = 2
	var went := 0
	var five := true
	var won := true
	var later := 0
	for number in range(1, 31):
		if went >= 6:
			break
		var game := _game(number, rules)
		while not game.is_over() and game.clock < 9000.0:
			game.step()
			if game.phase == LiveGame.Phase.PLAY and game.law.stage == LiveRules.Stage.OVERTIME:
				five = five and _skaters(game, 0) >= 5 and _skaters(game, 1) >= 5
		if game.law.decided_in == "REG":
			continue
		went += 1
		won = won and game.is_over() and game.law.decided_in == "OT" and game.stats["goals"][0] != game.stats["goals"][1] and _events(game, "shootout").is_empty()
		later += 1 if game.period > 2 else 0
	_check(went >= 4 and won, "in the playoffs it goes on until somebody scores: %d games, %d of them past the first extra period" % [went, later])
	_check(five, "and stays five on five")


func _test_shootout() -> void:
	var went := 0
	var alone := true
	var counted := true
	var fair := true
	var again := true
	var goals_in := 0
	var tries := 0
	for number in range(1, 41):
		if went >= 8:
			break
		var game := _game(number, {"periods": 1, "period_minutes": 1, "overtime_minutes": 0})
		while not game.is_over() and not game.law.in_shootout():
			game.step()
		if game.is_over():
			continue
		went += 1
		var shots: Array = game.stats["shots"].duplicate()
		var goals: Array = game.stats["goals"].duplicate()
		while not game.is_over() and game.clock < 3000.0:
			game.step()
			if game.phase == LiveGame.Phase.PLAY and game.law.in_shootout():
				alone = alone and game.sides[0].on.size() + game.sides[1].on.size() == 3
		var result := game.result()
		var winner := result.winner()
		counted = counted and result.decided_in == "SO" and winner >= 0 and shots == game.stats["shots"] and result.shots == Array(shots, TYPE_INT, "", null) \
				and result.goals[winner] == goals[winner] + 1 and result.goals[1 - winner] == goals[1 - winner] and result.scoring.size() == goals[0] + goals[1]
		fair = fair and LiveRules.shootout_winner(game.law.results[0], game.law.results[1]) == winner
		for side in 2:
			var who := _events(game, "shootout_attempt").filter(func(event: Dictionary) -> bool: return event["side"] == side).map(func(event: Dictionary) -> int: return event["player"])
			var seen := {}
			for id: int in who:
				again = again and (not seen.has(id) or seen.size() >= 17)
				seen[id] = true
			tries += who.size()
			goals_in += (game.law.results[side] as Array).count(true)
	_check(went >= 5 and alone, "in a shootout there is one shooter and two goalies on the ice (%d shootouts)" % went)
	_check(counted, "the winner gets one goal, and no shots or scorers for it")
	_check(fair, "whoever is ahead by the rules has won it")
	_check(again, "nobody goes twice before everybody has gone")
	_check(tries > 0 and float(goals_in) / tries > 0.1 and float(goals_in) / tries < 0.6, "%d of %d attempts go in" % [goals_in, tries])


## A game in play with everybody but the goalies in one place, and the puck shot down the ice by a home player.
func _iced(number: int, from: float, attackers: float, defenders: float, across := 9.0, speed := 24.0) -> LiveGame:
	var game := _game(number)
	while game.phase != LiveGame.Phase.PLAY:
		game.step()
	for i in 20:
		game.step()
	var spread := -6.0
	for man in game.men:
		if man.role != "G" and not man.leaving:
			man.pos = Vector2(attackers if man.side == 0 else defenders, spread * 0.9)
			man.vel = Vector2.ZERO
			spread += 1.3
	var by: LiveGame.Man = game.sides[0].on[0]
	game.owner = null
	game._shot = {}
	game.puck.launch(Vector3(from, 0, across), Vector3(speed, 0, 0))
	game.law.forget_touches()
	game.law._by = by
	game.law._from = from
	game._free_for = 0.0
	return game


func _until_stopped(game: LiveGame, seconds := 8.0) -> void:
	var until := game.clock + seconds
	while game.clock < until and game.phase == LiveGame.Phase.PLAY and _events(game, "icing_waved_off").is_empty():
		game.step()


func _test_icing() -> void:
	var called := 0
	var place := true
	var stay := true
	for number in range(1, 9):
		var game := _iced(number, -8.0, -12.0, 2.0)
		var on := game.sides[0].on.duplicate()
		_until_stopped(game)
		if _events(game, "icing").is_empty():
			continue
		called += 1
		place = place and absf(game._spot.x + LiveGame.GOAL_LINE - 6.1) < 0.2 and absf(absf(game._spot.y) - 6.7) < 0.1
		stay = stay and on.all(func(man: LiveGame.Man) -> bool: return man in game.sides[0].on)
	_check(called >= 6, "a puck shot down from behind the red line is icing when a defender wins the race (%d of 8)" % called)
	_check(place, "the faceoff is at a dot in the offender's end")
	_check(stay, "and the offender's players have to stay on")


func _test_waved_off() -> void:
	var beaten := 0
	var fine := 0
	for number in range(1, 9):
		var game := _iced(number, -8.0, 12.0, -12.0)
		# He can't be over the line before the puck: that is offside.
		for man in game.sides[0].on:
			if man.role != "G":
				man.pos.x = 6.0
				man.vel = Vector2(7, 0)
		_until_stopped(game)
		beaten += 1 if _events(game, "icing").is_empty() else 0
		game = _iced(number, 2.0, -12.0, 2.0)
		_until_stopped(game)
		fine += 1 if _events(game, "icing").is_empty() else 0
	_check(beaten >= 6, "no icing when the other side gets to the dots first (%d of 8)" % beaten)
	_check(fine == 8, "and none from past the red line")
	var game := _iced(3, -8.0, -12.0, 2.0, 0.6, 22.0)
	_until_stopped(game)
	_check(_events(game, "icing").is_empty(), "nor when it goes through the crease or the goalie plays it")


func _test_goalie_pulled() -> void:
	var out := 0
	var six := true
	var back := true
	for number in range(1, 7):
		var game := _game(number, {"periods": 1, "period_minutes": 4})
		game.stats["goals"][1] = 1
		while game.played < 235.0 and not game.is_over() and game.stats["goals"][0] == 0 and game.stats["goals"][1] == 1:
			game.step()
			if game.law.net_empty(0) and game.phase == LiveGame.Phase.PLAY:
				six = six and _skaters(game, 0) == 6
			six = six and not game.law.net_empty(1)
		if _events(game, "goalie_pulled").is_empty():
			continue
		out += 1
		game.stats["goals"][0] = game.stats["goals"][1]
		for i in 1000:
			game.step()
			if game.phase == LiveGame.Phase.PLAY and i > 20:
				break
		for i in 10:
			game.step()
		back = back and not game.law.net_empty(0)
	_check(out >= 4, "a goalie comes off when they are a goal behind late (%d of 6)" % out)
	_check(six, "a sixth skater goes on for him, and the other goalie stays")
	_check(back, "he is back as soon as they are level")


func _test_result() -> void:
	var before := _state(_league)
	var game := _game(5)
	_check(_play_out(game), "a whole game is played to its end")
	var result := game.result()
	var team := [game.sides[0].team, game.sides[1].team]
	var sums := {}
	for side in 2:
		for player: Player in team[side].everyone():
			var line: Dictionary = result.box.get(player.id, {})
			for key: String in line:
				sums[key + str(side)] = float(sums.get(key + str(side), 0.0)) + float(line[key])
	var shots := true
	var time := true
	for side in 2:
		shots = shots and sums.get("s%d" % side, 0.0) == result.shots[side] and result.shots[side] == game.stats["shots"][side] and result.goals[side] == game.stats["goals"][side]
		shots = shots and sums.get("sv%d" % (1 - side), 0.0) + sums.get("ga%d" % (1 - side), 0.0) + result.scoring.filter(func(goal: Dictionary) -> bool: return goal["side"] == side and goal["empty_net"]).size() == result.shots[side]
		var minutes: float = sums["toi%d" % side] / 60.0
		time = time and minutes > 340.0 and minutes < 400.0
	_check(shots, "shots, saves and goals of the players add up to the team's: %s, shots %s" % [result.score_text(), result.shots])
	_check(time, "and so does the ice time")
	var scored := 0
	var helped := true
	for goal in result.scoring:
		scored += 1
		helped = helped and goal["assists"].size() <= 2 and not goal["scorer"] in goal["assists"]
	_check(helped and scored == result.goals[0] + result.goals[1] - (1 if result.decided_in == "SO" else 0), "every goal is on the scoring list with two assists at most")
	_check(absf(sums.get("fow0", 0.0) - sums.get("fol1", 0.0)) < 0.5 and sums.get("fow0", 0.0) > 5.0, "a faceoff won is a faceoff lost for the other side")
	var older := GameSim.play(team[0], team[1], _league.rules, _rng(5))
	if older:
		var missing := []
		var known := {}
		for id: int in older.box:
			known.merge(older.box[id])
		var mine := {}
		for id: int in result.box:
			mine.merge(result.box[id])
		for key: String in mine:
			if not known.has(key) and not key in ["so", "shg", "ppg", "ppp", "pim", "shtoi", "pptoi"]:
				missing.append(key)
		_check(missing.is_empty() and result.team_stats[0].keys() == older.team_stats[0].keys(), "it has the older engine's shape %s" % [missing])
	_check(_state(_league) == before, "the league is the same as before the game")
	var other := _copy(_league)
	while other.phase != League.SEASON:
		_step(other)
	var fixture: Fixture = other.fixtures.filter(func(each: Fixture) -> bool: return each.result == null)[0]
	var real := LiveGame.new(fixture.home, fixture.away, {"periods": 1, "period_minutes": 2, "overtime_minutes": 5, "overtime_skaters": 3, "shootout": true}, _rng(4))
	_play_out(real)
	other.record_result(fixture, real.result())
	_check(fixture.result == real.result() and fixture.home.points(other.rules) + fixture.away.points(other.rules) >= 2, "a league can record it like any other result")
	var copy := GameResult.from_dict(JSON.parse_string(JSON.stringify(result.to_dict())))
	_check(copy.goals == result.goals and copy.scoring.size() == result.scoring.size(), "it can be saved and loaded")


func _rng(number: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	return rng
