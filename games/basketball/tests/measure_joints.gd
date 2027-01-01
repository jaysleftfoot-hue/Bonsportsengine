extends SceneTree
## Measures the ten on the floor during a watched game: every joint, how abruptly the hands move in each state, and how deep anybody is
## in somebody else. It goes by the game's own time at 60 pictures a second, however fast the computer is. It isn't a test.
## godot --headless --path . --script res://tests/measure_joints.gd -- [seconds] [home] [away] [seed]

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
	view.replays = false
	view.game_seed = int(args[3]) if args.size() > 3 else 5
	root.add_child(view)
	view.set_process(false)
	while view._settles > 0 or view._cover:
		view._process(1.0 / 60.0)
		await process_frame
	var seen := {}
	# Per state: pictures, hands that jerk, by more than twice that, and the most, in millimetres.
	var hands := {}
	var worst: Array = []
	var pairs := 0
	var deep := [0, 0, 0]
	var through := {}
	var until := view.sim.time + (float(args[0]) if args.size() > 0 else 30.0)
	while view.sim.time < until:
		view._process(1.0 / 60.0)
		await process_frame
		var on: Array = []
		for figure: LiveFigure in view._everybody():
			if figure.visible and figure.sits <= 0.0 and figure.pose and not figure.body.solid.parts.is_empty():
				on.append(figure)
		for a in on.size():
			for b in range(a + 1, on.size()):
				if on[a].place.distance_to(on[b].place) > 2.5:
					continue
				pairs += 1
				var most: Array = on[a].body.solid.deep_in(on[b].body.solid)
				for k in 3:
					deep[k] += int(most[0] > [0.02, 0.04, 0.08][k])
				if most[0] > 0.04:
					var names := [str(most[1]).trim_suffix("_L").trim_suffix("_R"), str(most[2]).trim_suffix("_L").trim_suffix("_R")]
					names.sort()
					var what := " in ".join(names) + (" (on the floor)" if on[a].tumble > 0.0 or on[b].tumble > 0.0 else "") + (" (official)" if on[a].staff or on[b].staff else "")
					if not through.has(what):
						through[what] = [0, 0.0, 0.0]
					through[what][0] += 1
					if most[0] > through[what][1]:
						through[what][1] = most[0]
						through[what][2] = view.sim.time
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
				figure.body.measures = BseJoints.new(figure.skeleton)
				figure.body.track = BseSmooth.new(figure.skeleton)
			var state := "falls" if figure.tumble > 0.0 else kind
			var jerk: float = figure.body.jerks.get("hand place", 0.0)
			if not hands.has(state):
				hands[state] = [0, 0, 0, 0.0, 0.0]
			hands[state][0] += 1
			hands[state][1] += int(jerk > 25.0)
			hands[state][2] += int(jerk > 50.0)
			if jerk > hands[state][3]:
				hands[state][3] = jerk
				hands[state][4] = view.sim.time
			if jerk > 100.0:
				worst.append("%.2f %s %s act %d %.0f mm" % [view.sim.time, man.player.last_name, state, man.act, jerk])
			var all := figure.body.measured
			for name: String in all:
				for key in [name.trim_suffix("_L").trim_suffix("_R") + "|all", name.trim_suffix("_L").trim_suffix("_R") + "|" + kind]:
					if not seen.has(key):
						seen[key] = []
					seen[key].append(all[name])
	for joint: String in BseJoints.RANGES:
		var most: Vector2 = BseJoints.RANGES[joint]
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
	for state: String in hands:
		print("hands, %-9s %6d pictures, jerk over 25 mm %.2f%%, over 50 mm %.2f%%, most %.0f mm at %.2f s" % [state, hands[state][0], 100.0 * hands[state][1] / hands[state][0], 100.0 * hands[state][2] / hands[state][0], hands[state][3], hands[state][4]])
	for one: String in worst.slice(0, 60):
		print("  ", one)
	print("two men near each other: %d looks, deeper than 2 cm %.2f%%, 4 cm %.3f%%, 8 cm %.3f%%" % [pairs, 100.0 * deep[0] / maxi(pairs, 1), 100.0 * deep[1] / maxi(pairs, 1), 100.0 * deep[2] / maxi(pairs, 1)])
	for what: String in through:
		print("  %s: %d times, most %.1f cm at %.2f s" % [what, through[what][0], through[what][1] * 100.0, through[what][2]])
	quit()
