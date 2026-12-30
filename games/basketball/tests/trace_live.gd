extends SceneTree
## Writes down what the ball and the man with it do, step by step, to find out why something went wrong. It isn't a test.
## Arguments: from second, to second, seed.


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var game := LiveGame.new()
	game.quick = true
	game.trace = true
	game.begin(league.teams[10], league.teams[40], false, int(args[2]) if args.size() > 2 else 5)
	var said := 0
	var n := 0
	while game.time < float(args[1]) and game.phase != LiveGame.Phase.OVER:
		game.step()
		n += 1
		if game.time < float(args[0]):
			said = game._log.size()
			continue
		if n % 4 == 0:
			var man := game.holder
			var who := "-" if not man else "%s%d %s (%.1f %.1f) v%.1f act%d%s" % ["HA"[man.side], man.spot, man.job, man.at.x, man.at.y, man.speed.length(), man.act, (" b" if game.bouncing else " d") if game.dribbling else ""]
			var foe := "" if not man else " foe %.2f" % man.at.distance_to(game.mind.nearest_foe(man).at)
			print("%.2f ph%d sc%.0f ball(%.1f %.1f %.1f) %s%s  %s" % [game.time, game.phase, game.shot_clock, game.ball.at.x, game.ball.at.y, game.ball.at.z, who, foe, "" if man else str(game.flight.get("kind", "")) + (" to %s%d" % ["HA"[game.flight["to"].side], game.flight["to"].spot] if game.flight.has("to") else "")])
		while said < game._log.size():
			print("   >>> ", game._log[said][3])
			said += 1
	quit()
