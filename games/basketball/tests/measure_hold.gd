extends SceneTree
## Measures how fingers and palms lie on the ball in a live game. It isn't a test. All in millimetres.
## godot --headless --path . --fixed-fps 60 --script res://tests/measure_hold.gd -- [seconds] [home] [away]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var fixture := Fixture.new()
	fixture.home = league.teams[int(args[1]) if args.size() > 1 else 3]
	fixture.away = league.teams[int(args[2]) if args.size() > 2 else 40]
	var view := LiveView.new()
	view.league = league
	view.fixture = fixture
	view.game_seed = 5
	root.add_child(view)
	while view._settles > 0 or view._cover:
		await process_frame
	var seen := {}
	var where := {}
	for i in int(float(args[0]) * 60.0) if args.size() > 0 else 1800:
		await process_frame
		for man: LiveMan in view.sim.men:
			var figure: LiveFigure = view.figures.get(man.player.id)
			if figure == null or figure.pose == null or not figure.visible or not figure.pose.has_ball:
				continue
			var kind := "shoots" if figure.pose.act == LiveMan.Do.SHOOT else ("dribbles" if figure.pose.dribbles else "holds")
			var ball := figure.ball_at + figure.body.ball_off()
			for hand in 2:
				if figure.hand_ball[hand] > 0.999 and figure.body.clear[hand] < 1.0:
					if figure.body.missed[hand].length() > 0.15:
						print("MISS ", i, " ", man.player.id, " ", kind, " hand ", hand, " act ", figure.pose.act, " since ", snappedf(man.since, .01), " missed ", snappedf(figure.body.missed[hand].length(), .01), " goal ", figure.to_local(figure.hand_at[hand]).snappedf(.01), " palm ", figure.to_local(figure.body.palms[hand]).snappedf(.01), " ball ", figure.to_local(figure.ball_at).snappedf(.01))
					for pair: Array in [["fingers", figure.body.clear[hand] * 1000.0], ["palm", (figure.body.palms[hand].distance_to(ball) - Ball.RADIUS) * 1000.0], ["missed", figure.body.missed[hand].length() * 1000.0]]:
						var key: String = pair[0] + " " + kind
						if not seen.has(key):
							seen[key] = PackedFloat32Array()
						seen[key].append(pair[1])
					if figure.body.clear[hand] < 0.004:
						var name := "%s %d" % [kind, figure.body._fingers.nearest[hand]]
						where[name] = int(where.get(name, 0)) + 1
	for key: String in seen:
		var list: PackedFloat32Array = seen[key]
		list.sort()
		print("%-18s %5d | least %.0f  5%% %.0f  half %.0f  95%% %.0f  most %.0f |" % [key, list.size(), list[0], list[int(list.size() * 0.05)], list[list.size() / 2], list[int(list.size() * 0.95)], list[-1]])
	print("deepest finger and bone | ", where)
	quit()
