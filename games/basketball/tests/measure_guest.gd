extends SceneTree
## Plays games from the pro program without drawing them and shows how close they are to real pro averages. It isn't a test.
## Arguments: a folder with game_0.bin and so on, see franchise/tests/hoop_watch_tests.gd, the first, the last + 1, and "odds", or "half" to
## play first halves only and count them double.

const REAL := {"pts": 113.5, "fgm": 41.8, "fga": 88.6, "tpm": 12.9, "tpa": 35.6, "ftm": 17.2, "fta": 22.0, "orb": 10.6, "drb": 33.2, "ast": 26.3, "stl": 7.6, "blk": 5.0, "tov": 13.7, "pf": 19.2, "poss": 99.4}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var from := int(args[1])
	var number := int(args[2]) - from
	var guests: Array = []
	for i in number:
		guests.append(GuestGame.read("%s/game_%d.bin" % [args[0], from + i]))
		if guests[i] == null:
			print("no game %d" % (from + i))
			quit(1)
			return
	var games: Array = []
	games.resize(number)
	var odds := "odds" in args
	var half := "half" in args
	var times := 2.0 if half else 1.0
	var one := func(i: int) -> void:
		games[i] = guests[i].play(odds or half)
		if half:
			while games[i].result.periods.size() < 2:
				games[i].step()
			games[i]._finish()
		else:
			games[i].by_odds()
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(one, number, 4))
	var sum := {}
	for game: LiveGame in games:
		for side in 2:
			for key: String in REAL:
				sum[key] = float(sum.get(key, 0)) + float(game.result.totals[side].get(key, 0)) * times / number / 2.0
		var most := 0
		for line: Dictionary in game.result.box.values():
			most = maxi(most, line["sec"])
		print("game %s %s top minutes %.1f" % [game.result.score, game.result.periods, most / 60.0])
	var line := ""
	for key: String in REAL:
		line += "%s=%.1f(%.1f) " % [key, sum[key], REAL[key]]
	print("mean ", number, " ", line)
	quit()
