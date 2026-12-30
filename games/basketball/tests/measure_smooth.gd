extends SceneTree
## Measures how smoothly hands, elbows and fingers move in a live game, seen from the chest. It isn't a test.
## A jump is how much the movement of one picture differs from the one before: turns in degrees, places in millimetres.
## godot --headless --path . --fixed-fps 60 --script res://tests/measure_smooth.gd -- [seconds] [home] [away]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var fixture := Fixture.new()
	fixture.home = league.teams[int(args[1]) if args.size() > 1 else 3]
	fixture.away = league.teams[int(args[2]) if args.size() > 2 else 40]
	league.user_team = fixture.home
	for team: Team in [fixture.home, fixture.away]:
		team.set_order()
		team.rotation()
	var view := LiveView.new()
	view.league = league
	view.fixture = fixture
	view.game_seed = 5
	root.add_child(view)
	while view._settles > 0 or view._cover:
		await process_frame
	var seen := {}
	for i in int(float(args[0]) * 60.0) if args.size() > 0 else 1800:
		await process_frame
		for man: LiveMan in view.sim.men:
			var figure: LiveFigure = view.figures.get(man.player.id)
			if figure == null or figure.pose == null or not figure.visible:
				continue
			if figure.body.track == null:
				figure.body.track = LiveSmooth.new(figure.skeleton)
			var jumps := figure.body.jerks
			var kind := "other"
			if figure.pose.act == LiveMan.Do.SHOOT:
				kind = "shoots"
			elif figure.pose.has_ball:
				kind = "dribbles" if figure.pose.dribbles else "holds"
			elif figure.hand_share[0] > 0.0 or figure.hand_share[1] > 0.0:
				kind = "hands"
			for name: String in jumps:
				var key := name + "|" + kind
				if not seen.has(key):
					seen[key] = PackedFloat32Array()
				seen[key].append(jumps[name])
	for name: String in LiveSmooth.NAMES:
		var line := "%-13s" % name
		for kind: String in ["dribbles", "holds", "shoots", "hands", "other"]:
			var list: PackedFloat32Array = seen.get(name + "|" + kind, PackedFloat32Array())
			if list.is_empty():
				continue
			list.sort()
			var bad := list.size() - list.bsearch(LiveSmooth.NAMES[name])
			line += " %s %.1f / %.1f / %.0f  %.1f%% |" % [kind, list[list.size() / 2], list[int(list.size() * 0.95)], list[-1], 100.0 * bad / list.size()]
		print(line)
	quit()
