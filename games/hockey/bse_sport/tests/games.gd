extends SceneTree
## Plays whole games of the 3D engine without a picture and adds up what happened, to see what a rating is worth there.
## Run: godot --headless --path . -s res://bse_sport/tests/games.gd -- <first> <games> [old] [more=edge_work:15]
## `old` leaves edge work out, as before. `off=sweep,turn` leaves out those of LiveGame.FIX. `more` gives the skaters of one team that much more of a rating: the home team in
## even games and the visitors in odd ones. Only the loaded copies are changed.


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var first := int(args[0])
	var key := ""
	var by := 0
	for text in args:
		if text == "old":
			LiveGame.FIX.erase("edges")
		elif text.begins_with("off="):
			for what in text.trim_prefix("off=").split(","):
				LiveGame.FIX.erase(what)
		elif text.begins_with("more="):
			key = text.trim_prefix("more=").get_slice(":", 0)
			by = int(text.get_slice(":", 1))
	for number in range(first, first + int(args[1])):
		var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 1)
		var dice := RandomNumberGenerator.new()
		dice.seed = 1000 + number / 2
		var pair := number / 2
		var home := league.teams[pair % 32]
		var away := league.teams[(pair + 1 + pair / 32 * 5) % 32]
		if key != "":
			var better := home if number % 2 == 0 else away
			for player: Player in better.roster + better.reserves:
				if player.position != "G" and player.ratings.has(key):
					player.ratings[key] = int(player.ratings[key]) + by
		var game := LiveGame.new(home, away, league.rules, dice)
		var pace := 0.0
		var turning := 0.0
		var count := 0
		var steps := 0
		while not game.is_over() and steps < 200000:
			game.step()
			steps += 1
			if steps % 10 == 0 and game.phase == LiveGame.Phase.PLAY:
				for man in game.men:
					if man.role != "G" and not man.leaving:
						var speed := man.vel.length()
						pace += speed
						turning += absf(man.vel.cross(man.accel)) / maxf(speed, 1.0)
						count += 1
		var said := {"game": number, "better": -1 if key == "" else number % 2, "pace": pace / count, "turning": turning / count}
		for what: String in game.stats:
			said[what] = game.stats[what]
		print("GAME ", JSON.stringify(said))
	quit()
