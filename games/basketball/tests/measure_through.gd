extends SceneTree
## Counts how often a loose ball goes through somebody between two steps, where only the ends are outside of him. Not a test.
## godot --headless --path . --script res://tests/measure_through.gd -- [first] [games] [seconds]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var first := int(args[0]) if args.size() > 0 else 1
	var games := int(args[1]) if args.size() > 1 else 3
	var seconds := float(args[2]) if args.size() > 2 else 600.0
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var through := 0
	var bumps := 0
	var loose := 0.0
	var all := 0.0
	var kinds := {}
	for number in range(first, first + games):
		var home := league.teams[(number * 7) % league.teams.size()]
		var away := league.teams[(number * 7 + 5) % league.teams.size()]
		home.rotation()
		away.rotation()
		var game := LiveGame.new()
		game.begin(home, away, false, number, true)
		while game.phase != LiveGame.Phase.OVER and game.time < seconds:
			var before := game.ball.at
			var places := {}
			for man in game.men:
				places[man] = man.at
			var free := game.holder == null
			game.step()
			all += LiveGame.STEP
			if not free or game.holder != null or game.ball.at.distance_to(before) > 1.5:
				continue
			loose += LiveGame.STEP
			for man in game.men:
				if not places.has(man) or man == game.flight.get("by") and game.time - float(game.flight.get("since", -9.0)) < 0.4 or man == game.flight.get("to"):
					continue
				var room: float = man.wide + BallFlight.R - 0.06
				var from := Vector2(before.x, before.z) - (places[man] as Vector2)
				var to := Vector2(game.ball.at.x, game.ball.at.z) - man.at
				var share := BseSolid.comes_within(from, to, room - 0.04)
				var high := lerpf(before.y, game.ball.at.y, maxf(share, 0.0))
				if share >= 0.0 and high < man.tall * 0.95 + man.high and high > man.high and high < 2.1:
					if from.length() < room + 0.01 or to.length() < room + 0.01:
						bumps += 1
						continue
					through += 1
					var what := "%s at %d m/s" % [game.flight.get("kind", "?"), int(game.ball.speed.length() / 4) * 4]
					kinds[what] = int(kinds.get(what, 0)) + 1
	print("games %d from %d, %.0f s, ball loose %.0f s: through somebody %d times  %s  (met at the end of a step %d times)" % [games, first, all, loose, through, kinds, bumps])
	quit()
