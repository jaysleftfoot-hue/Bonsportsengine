extends SceneTree
## Measures every joint of the ten on the floor during a live game. It isn't a test.
## godot --headless --path . --script res://tests/measure_joints.gd -- [seconds] [home] [away]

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
	var frames := int(float(args[0]) * 60.0) if args.size() > 0 else 1800
	for i in frames:
		await process_frame
		if i % 3 != 0:
			continue
		for man: LiveMan in view.sim.men:
			var figure: LiveFigure = view.figures.get(man.player.id)
			if figure == null or figure.pose == null or not figure.visible:
				continue
			var kind := "other"
			if figure.pose.act == LiveMan.Do.SHOOT:
				kind = "shoots"
			elif figure.pose.has_ball:
				kind = "dribbles" if figure.pose.dribbles else "holds"
			elif figure.hand_share[0] > 0.0 or figure.hand_share[1] > 0.0:
				kind = "hands"
			if figure.body.measures == null:
				figure.body.measures = LiveJoints.new(figure.skeleton)
			var all := figure.body.measured
			for name: String in all:
				for key in [name.trim_suffix("_L").trim_suffix("_R") + "|all", name.trim_suffix("_L").trim_suffix("_R") + "|" + kind]:
					if not seen.has(key):
						seen[key] = []
					seen[key].append(all[name])
	for joint: String in LiveJoints.RANGES:
		var most: Vector2 = LiveJoints.RANGES[joint]
		var line := "%-13s" % joint
		for kind: String in ["all", "dribbles", "holds", "shoots", "hands", "other"]:
			var list: Array = seen.get(joint + "|" + kind, [])
			if list.is_empty():
				continue
			list.sort()
			var bad := 0
			for value: float in list:
				bad += int(value < most.x - 1.0 or value > most.y + 1.0)
			line += " %s %.0f..%.0f..%.0f out %.1f%% |" % [kind, list[int(list.size() * 0.02)], list[list.size() / 2], list[int(list.size() * 0.98)], 100.0 * bad / list.size()]
		print(line)
	quit()
