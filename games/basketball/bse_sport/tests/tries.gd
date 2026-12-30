extends "res://bse/tools/bse_lab.gd"
## Run: godot --headless --path . -s res://bse_sport/tests/tries.gd -- [trial] [tries=60] [seed=1] [twice] [each]


func make() -> Dictionary:
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	for team: Team in [league.teams[1], league.teams[41]]:
		team.set_order()
	var made := BasketballTrials.new(league)
	var game := LabGame.new()
	game.athletes = made.players
	game.begin(league.teams[1], league.teams[41], true, 1)
	var stored := func() -> String:
		var all := PackedStringArray()
		for team in league.teams:
			for player: Player in team.roster:
				all.append(str(player.to_dict()))
		return "\n".join(all)
	return {"trials": made.trials, "game": game, "stored": stored}


func start(game: Object, trial: BseTrial) -> void:
	(game as LabGame).take_trial(trial)
