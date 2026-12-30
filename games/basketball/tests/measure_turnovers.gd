extends SceneTree
## Plays whole live games that nobody watches and counts the turnovers, and how many of them are travels. It isn't a test.
## Unlike measure_live it lets every game finish, however busy the computer is.
## godot --headless --path . --script res://tests/measure_turnovers.gd -- [games] [league seed] [draw]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var number := int(args[0]) if args.size() > 0 else 16
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, int(args[1]) if args.size() > 1 else 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(args[2]) if args.size() > 2 else 11
	var pairs: Array = []
	for i in number:
		pairs.append([league.teams[rng.randi() % league.teams.size()], league.teams[rng.randi() % league.teams.size()], rng.randi()])
		pairs[i][0].rotation()
		pairs[i][1].rotation()
	var games: Array = []
	games.resize(number)
	var clock := Time.get_ticks_msec()
	var one := func(i: int) -> void:
		var game := LiveGame.new()
		game.quick = true
		game.begin(pairs[i][0], pairs[i][1], false, pairs[i][2], true)
		while game.phase != LiveGame.Phase.OVER and game.time < 9000.0:
			game.step()
		games[i] = game
	var task := WorkerThreadPool.add_group_task(one, number, 8)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var sum := {}
	var counts := {}
	var each: Array = []
	for game: LiveGame in games:
		var tov := 0
		for side in 2:
			tov += int(game.result.totals[side]["tov"])
			for key: String in game.result.totals[side]:
				sum[key] = float(sum.get(key, 0)) + float(game.result.totals[side][key]) / number / 2.0
		each.append(tov)
		for key: String in game.counts:
			counts[key] = float(counts.get(key, 0)) + float(game.counts[key]) / number / 2.0
	var line := "%d games, a team a game: " % number
	for key: String in ["tov", "stl", "pts", "fgm", "fga", "tpm", "tpa", "fta", "orb", "ast", "blk", "pf", "poss"]:
		line += "%s %.1f  " % [key, float(sum.get(key, 0))]
	print(line)
	print("turnovers of both teams in each game: ", each)
	var names := counts.keys()
	names.sort()
	var text := ""
	for key: String in names:
		if not key.begins_with("lost") and not key.begins_with("~"):
			text += "%s %.2f, " % [key, counts[key]]
	print(text)
	print("%.0f s in all" % ((Time.get_ticks_msec() - clock) / 1000.0))
	quit()
