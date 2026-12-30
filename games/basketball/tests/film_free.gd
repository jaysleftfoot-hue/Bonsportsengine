extends SceneTree
## Films free throws from close by, one shooter after another. It isn't a test.
## godot --path . --fixed-fps 60 --script res://tests/film_free.gd -- <folder or -> <seconds> <pictures a second> [side|front|behind|wide] [player's place in the five]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var fixture := Fixture.new()
	fixture.home = league.teams[3]
	fixture.away = league.teams[40]
	for team: Team in [fixture.home, fixture.away]:
		team.set_order()
		team.rotation()
	var view := LiveView.new()
	view.league = league
	view.fixture = fixture
	view.game_seed = 5
	root.add_child(view)
	view.set_process(false)
	var game := view.sim
	while game.phase != LiveGame.Phase.LIVE or game.holder == null or game.time < 4.0:
		game.step()
	var place := int(args[4]) if args.size() > 4 else 0
	game._to_the_line(game.fives[0][place], 2, false)
	while game.holder != game.free_shooter or game.free_shooter.at.distance_to(game.free_shooter.goal) > 0.12:
		game.step()
	view._after = LiveFrame.take(game)
	view._before = view._after
	view.set_process(true)
	while view._settles > 0 or view._cover:
		await process_frame
	view._hud.hide()
	var lens := Camera3D.new()
	root.add_child(lens)
	lens.current = true
	var man := game.free_shooter
	var ahead := signf(game.hoop(0).x)
	var from: Vector3 = {"side": Vector3(0.3 * ahead, 1.5, -6.0), "front": Vector3(6.0 * ahead, 1.7, 1.6), "behind": Vector3(-4.6 * ahead, 2.3, 3.4), "wide": Vector3(0.5 * ahead, 2.4, -8.0)}[args[3] if args.size() > 3 else "side"]
	lens.fov = 28.0 if args.size() < 6 else 13.0
	print("starts at %.2f s" % (Engine.get_process_frames() / 60.0))
	var every := int(round(60.0 / float(args[2])))
	for i in int(float(args[1]) * 60.0):
		await process_frame
		if game.free_shooter:
			man = game.free_shooter
		var at := man.goal if game.free_shooter else man.at
		lens.look_at_from_position(Vector3(at.x, 0, at.y) + from, Vector3(at.x, 1.25 if lens.fov > 20.0 else 1.85, at.y) + (Vector3(1.6 * ahead, 0.1, 0) if args.size() > 3 and args[3] == "wide" else Vector3.ZERO))
		var figure: LiveFigure = view.figures.get(man.player.id)
		if man.act == LiveMan.Do.SHOOT and i % 3 == 0 and figure and figure.body.measures:
			print("%.2f knee %.0f / %.0f" % [man.since, figure.body.measured.get("knee_L", 0.0), figure.body.measured.get("knee_R", 0.0)])
		if figure and i % 8 == 0:
			var row := "%.2f e" % (i / 60.0)
			for h: int in [man.strong_hand, 1 - man.strong_hand]:
				var e := figure.body.elbows[h]
				var top := figure.skeleton.global_transform * figure.skeleton.get_bone_global_pose(figure.skeleton.find_bone("upper_arm_L" if h == 0 else "upper_arm_R")).origin
				row += " | out %5.2f up %5.2f front %5.2f bent %3.0f hand %5.2f above" % [e.x, e.y, e.z, e.w, figure.body.palms[h].y - top.y]
			print(row)
		if figure and figure.body.measures == null:
			figure.body.measures = LiveJoints.new(figure.skeleton)
		if args[0] != "-" and i % every == 0:
			root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [args[0], i / every], 0.9)
	quit()
