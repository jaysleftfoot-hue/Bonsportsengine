extends SceneTree
## Plays the same pairs of teams the quick way (GameSim) and as a watched game without a picture (LiveGame), and adds up
## both from the box score they both fill in. It shows how far apart simming and watching are. It changes nothing.
## Run: godot --headless --path . -s res://bse_sport/tests/both_ways.gd -- sim|live <first> <games> [off=sweep]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for text in args:
		if text.begins_with("off="):
			for what in text.trim_prefix("off=").split(","):
				LiveGame.FIX.erase(what)
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 1)
	for number in range(int(args[1]), int(args[1]) + int(args[2])):
		var dice := RandomNumberGenerator.new()
		dice.seed = 5000 + number
		var home := league.teams[number % 32]
		var away := league.teams[(number + 1 + number / 32 * 5) % 32]
		var result: GameResult
		if args[0] == "sim":
			result = GameSim.play(home, away, league.rules, dice)
		else:
			var game := LiveGame.new(home, away, league.rules, dice)
			var steps := 0
			while not game.is_over() and steps < 200000:
				game.step()
				steps += 1
			result = game.result()
		var sums := {"game": number, "goals": result.goals[0] + result.goals[1], "shots": result.shots[0] + result.shots[1],
			"even": 0.0 if result.decided_in == "REG" else 1.0, "best": 0.0, "scorers": 0.0}
		for id: int in result.box:
			var line: Dictionary = result.box[id]
			for key: String in line:
				if line[key] is float or line[key] is int:
					sums["box_" + key] = float(sums.get("box_" + key, 0.0)) + float(line[key])
			sums["best"] = maxf(sums["best"], float(line.get("s", 0.0)))
		print("GAME ", JSON.stringify(sums))
	quit()
