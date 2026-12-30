extends SceneTree
## Plays whole live games without drawing them and shows how close they are to real college averages. It isn't a test.
## Arguments: how many games, a seed, lines of the log to show, and "half" to play first halves only and count them double.

const REAL := {"pts": 72.6, "fgm": 25.75, "fga": 58.1, "tpm": 7.47, "tpa": 21.8, "ftm": 13.6, "fta": 19.2, "orb": 10.2, "drb": 25.2, "ast": 13.4, "stl": 6.4, "blk": 3.3, "tov": 12.6, "pf": 17.6, "poss": 69.1}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var number := int(args[0]) if args.size() > 0 else 12
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, int(args[1]) if args.size() > 1 else 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var pairs: Array = []
	for i in number:
		pairs.append([league.teams[rng.randi() % league.teams.size()], league.teams[rng.randi() % league.teams.size()], rng.randi()])
		pairs[i][0].rotation()
		pairs[i][1].rotation()
	var games: Array = []
	games.resize(number)
	var took: Array = []
	took.resize(number)
	var half := "half" in args
	var times := 2.0 if half else 1.0
	var one := func(i: int) -> void:
		var from := Time.get_ticks_msec()
		if half:
			var game := LiveGame.new()
			game.quick = true
			game.begin(pairs[i][0], pairs[i][1], false, pairs[i][2], i == 0)
			while game.period() == 1 and game.phase != LiveGame.Phase.BREAK or game.seconds_left() > 0.0 and game.period() == 1:
				game.step()
			game._finish()
			games[i] = game
		else:
			games[i] = LiveGame.play_all(pairs[i][0], pairs[i][1], false, pairs[i][2], i == 0)
		took[i] = Time.get_ticks_msec() - from
	var task := WorkerThreadPool.add_group_task(one, number, 8)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var sum := {}
	var counts := {}
	var spread := 0.0
	var better := 0
	for i in number:
		var game: LiveGame = games[i]
		if game.phase != LiveGame.Phase.OVER:
			print("game %d never ended: phase %d, period %d, %.1f left" % [i, game.phase, game.period(), game.seconds_left()])
			continue
		for side in 2:
			for key: String in game.result.totals[side]:
				sum[key] = float(sum.get(key, 0)) + float(game.result.totals[side][key]) * times / number / 2.0
		for key: String in game.counts:
			counts[key] = float(counts.get(key, 0)) + float(game.counts[key]) * times / number / 2.0
		spread += absf(game.result.score[0] - game.result.score[1]) / number
		better += int((game.result.score[0] > game.result.score[1]) == (pairs[i][0].strength() > pairs[i][1].strength()))
	var line := ""
	for key: String in REAL:
		line += "%s %.1f (%.1f)  " % [key, float(sum.get(key, 0)), REAL[key]]
	print(line)
	print("FG%% %.3f (.443)  3P%% %.3f (.343)  FT%% %.3f (.711)  margin %.1f  better team wins %d of %d" % [sum["fgm"] / sum["fga"], sum["tpm"] / maxf(sum["tpa"], 0.1), sum["ftm"] / maxf(sum["fta"], 0.1), spread, better, number])
	var text := ""
	var names := counts.keys()
	names.sort()
	var means := ""
	for key: String in names:
		if key.begins_with("~"):
			means += "%s %.2f, " % [key, counts[key] / maxf(float(counts.get("~n", 1)), 0.01)]
			continue
		text += "%s %.1f, " % [key, counts[key]]
	print(text)
	print(means)
	print("ms a game: ", took)
	var paces: Array = []
	for game: LiveGame in games:
		paces.append(roundi((game.result.totals[0]["poss"] + game.result.totals[1]["poss"]) * times / 2.0))
	print("possessions: ", paces)
	if args.size() > 2:
		for row: Array in games[0].result.log.slice(0, int(args[2])):
			print("%d %s  %s  %d-%d" % [row[0], BugState.clock_text(row[1]), row[3], row[4], row[5]])
	quit()
