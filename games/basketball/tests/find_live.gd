extends SceneTree
## Lists when things happen in a live game, for film_live.gd. It isn't a test.
## godot --headless --path . --script res://tests/find_live.gd -- <seed> <seconds> [home] [away]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var home := league.teams[int(args[2]) if args.size() > 2 else 3]
	var away := league.teams[int(args[3]) if args.size() > 3 else 40]
	for team: Team in [home, away]:
		team.set_order()
		team.rotation()
	var game := LiveGame.new()
	game.begin(home, away, false, int(args[0]))
	var lines := 0
	while game.time < float(args[1]) and game.phase != LiveGame.Phase.OVER:
		game.step()
		if game.lines().size() > lines:
			lines = game.lines().size()
			print("%.1f  %s" % [game.time, game.lines()[-1][3]])
	quit()
