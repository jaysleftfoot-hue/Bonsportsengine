extends "res://bse/tools/bse_lab.gd"
## Run: godot --headless --path . -s res://bse_sport/tests/tries.gd -- [trial] [tries=60] [seed=1] [twice] [each]


func make() -> Dictionary:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 1)
	var made := HockeyTrials.new(league)
	var game := LabGame.new(league.teams[0], league.teams[1], league.rules, RandomNumberGenerator.new(), made.players)
	var stored := func() -> String:
		var all := PackedStringArray()
		for team in league.teams:
			for player: Player in team.roster:
				all.append(str(player.to_dict()))
		return "\n".join(all)
	return {"trials": made.trials, "game": game, "stored": stored}


func start(game: Object, trial: BseTrial) -> void:
	(game as LabGame).take(trial)
