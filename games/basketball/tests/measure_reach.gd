extends SceneTree
## Measures arms that are flung out where no ball is, as drawn, while a game is played. It isn't a test.
## godot --headless --fixed-fps 60 --path . --script res://tests/measure_reach.gd -- <from second> <seconds> [seed] [print]

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var fixture := Fixture.new()
	fixture.home = league.teams[3]
	fixture.away = league.teams[40]
	league.user_team = fixture.home
	for team: Team in [fixture.home, fixture.away]:
		team.set_order()
		team.rotation()
	var view := LiveView.new()
	view.league = league
	view.fixture = fixture
	view.game_seed = int(args[2]) if args.size() > 2 else 5
	root.add_child(view)
	var tells := args.has("print")
	view.set_process(false)
	while view.sim.time < float(args[0]):
		view.sim.step()
		if view.sim.time > float(args[0]) - 1.0:
			view._after = LiveFrame.take(view.sim)
			view._before = view._after
	view.set_process(true)
	while view._settles > 0 or view._cover:
		await process_frame
	var all := 0
	var out := {}
	var spells := {}
	var last := {}
	for frame in int(float(args[1]) * 60.0):
		await process_frame
		for man: LiveMan in view.sim.men:
			var one: LiveFigure = view.figures.get(man.player.id)
			if one == null or one.pose == null or not one.visible:
				continue
			for i in 2:
				all += 1
				var body := one.body
				var palm: Vector3 = body.palms[i]
				var upper := one.skeleton.global_transform * one.skeleton.get_bone_global_pose(body._arm[i]["upper"]).origin
				var arm := palm - upper
				var flat := Vector2(arm.x, arm.z)
				var chest := Vector2(sin(one.hips + one.twist), cos(one.hips + one.twist))
				# Long, behind the line of his shoulders and well up from his side.
				if arm.length() < 0.52 or flat.length() < 0.40 or flat.normalized().dot(chest) > -0.10:
					continue
				var act: String = LiveMan.Do.keys()[one.pose.act]
				var job := "%s %s%s" % [act + (" dribble" if one.pose.dribbles and one.pose.has_ball else ""), "has ball" if one.pose.has_ball else ("receiver" if view.sim.flight.get("to") == man and view.sim.flight.get("kind", "") == "pass" else ("free ball" if view.sim.holder == null else "other")), " wanted" if one.hand_share[i] > 0.5 else ""]
				out[job] = out.get(job, 0) + 1
				var key := "%d.%d" % [man.player.id, i]
				if frame - last.get(key, -99) > 6 or not spells.has(job):
					spells[job] = spells.get(job, 0) + 1
				last[key] = frame
				if tells and not (one.pose.dribbles and one.pose.has_ball):
					var goal := one.hand_at[i]
					var way := Vector2(goal.x - upper.x, goal.z - upper.z)
					var ball := Vector2(one.ball_at.x - upper.x, one.ball_at.z - upper.z)
					print("%.2f #%s hand %d %s | drawn %.0f deg, wanted %.0f deg %.2f m, ball %.0f deg %.2f m high %.2f | turning %.1f speed %.1f | hand %.2f above the shoulder, share %.2f, ease %.2f" % [view.sim.time, man.player.number if "number" in man.player else man.spot, i, job, rad_to_deg(chest.angle_to(flat)), rad_to_deg(chest.angle_to(way)), way.length(), rad_to_deg(chest.angle_to(ball)), ball.length(), one.ball_at.y, one._turn_speed, man.speed.length(), arm.y, one.hand_share[i], one.strides])
	print("%d arms seen, %.2f%% flung out" % [all, 100.0 * out.values().reduce(func(a, b): return a + b, 0) / all])
	for job: String in out:
		print("  %-28s %5d pictures in %d spells" % [job, out[job], spells[job]])
	quit()
