extends SceneTree
## Runs the trials of the lab without a picture and prints what was measured, and with `path` where everybody was.
## Run: godot --headless --path . -s res://bse_sport/tests/lab.gd -- [trial] [path]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 1)
	var made := HockeyTrials.new(league)
	var game := LabGame.new(league.teams[0], league.teams[1], league.rules, RandomNumberGenerator.new(), made.players)
	for i in made.trials.size():
		if args.size() > 0 and int(args[0]) != i + 1:
			continue
		var trial := made.trials[i]
		game.take(trial)
		var steps := 0
		while not trial.is_over():
			game.step()
			steps += 1
			if "path" in args and steps % 10 == 0:
				print("%.1f  " % trial.time, "  ".join(game.men.map(func(man: LiveGame.Man) -> String: return "%.1f %.1f (%.1f m/s, cone %d)" % [man.pos.x, man.pos.y, man.vel.length(), trial.notes[game.men.find(man)]["leg"]])))
		for one in trial.athletes.size():
			print("LAB %d  %s  %s  %s" % [i + 1, trial.athletes[one].title, " ".join(trial.shows.map(func(key: String) -> String: return "%s %d" % [key, roundi(trial.athletes[one].value(key))])), trial.result(one)])
	quit()
