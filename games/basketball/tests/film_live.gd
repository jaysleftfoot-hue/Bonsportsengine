extends SceneTree
## Films a watched game, or takes pictures of it. It isn't a test.
## godot --path . --script res://tests/film_live.gd -- <folder> <from second> <seconds> <pictures a second> [seed] [width x height] [home] [away] [close]
## With --fixed-fps and --write-movie Godot itself writes the film; then the folder is "-".


func _init() -> void:
	_run.call_deferred()


## What the parts of the picture cost: each is left out for a while.
func _parts(view: LiveView) -> void:
	var hide := {"all": func(_on: bool) -> void: pass,
		"bench": func(on: bool) -> void:
			for one: LiveFigure in view.figures.values():
				one.visible = on or one.sits < 0.5,
		"players": func(on: bool) -> void:
			for one: LiveFigure in view.figures.values():
				one.visible = on,
		"gym": func(on: bool) -> void: view._gym.visible = on,
		"screens": func(on: bool) -> void: view._hud.visible = on,
		"shadows": func(on: bool) -> void:
			for lamp: Light3D in view._gym.find_children("*", "SpotLight3D", true, false):
				lamp.shadow_enabled = on and absf(lamp.position.x) < 1.0,
		"game": func(on: bool) -> void: view.set_process(on)}
	for part: String in hide:
		(hide[part] as Callable).call(false)
		for i in 10:
			await process_frame
		var from := Time.get_ticks_usec()
		for i in 90:
			await process_frame
		print("without %s: %.2f ms, %d draws" % [part, (Time.get_ticks_usec() - from) / 90000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		(hide[part] as Callable).call(true)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var size := (args[5] if args.size() > 5 else "1280x720").split("x")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(int(size[0]), int(size[1]))
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	league.user_team = league.teams[int(args[6]) if args.size() > 6 else 3]
	var fixture := Fixture.new()
	fixture.home = league.user_team
	fixture.away = league.teams[int(args[7]) if args.size() > 7 else 40]
	for team: Team in [fixture.home, fixture.away]:
		team.set_order()
		team.rotation()
	var view := LiveView.new()
	view.league = league
	view.fixture = fixture
	view.game_seed = int(args[4]) if args.size() > 4 else 5
	root.add_child(view)
	var from := float(args[1])
	# Up to there nobody watches.
	view.set_process(false)
	while view.sim.time < from:
		view.sim.step()
		if view.sim.time > from - 1.0:
			view._after = LiveFrame.take(view.sim)
			view._before = view._after
	view.set_process(true)
	while view._settles > 0 or view._cover:
		await process_frame
	var every := int(round(60.0 / float(args[3])))
	print("starts at %.2f s" % (Engine.get_process_frames() / 60.0))
	var clock := Time.get_ticks_usec()
	var count := int(float(args[2]) * 60.0)
	var near := args.size() > 8
	var lens := Camera3D.new()
	lens.fov = 34.0
	root.add_child(lens)
	if near:
		lens.current = true
		view._hud.hide()
	for i in count:
		await process_frame
		if near:
			# Close to whoever has the ball.
			var at := view._ball_wanted
			lens.look_at_from_position(Vector3(clampf(at.x, -12.5, 12.5) + 0.8, 1.9, at.z + 6.2), Vector3(at.x, 1.15, at.z))
		if args[0] != "-" and i % every == 0:
			root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [args[0], i / every], 0.9)
	if args[0] == "-" and OS.get_cmdline_user_args().has("parts"):
		await _parts(view)
	print("%.1f ms a picture, %d draws" % [(Time.get_ticks_usec() - clock) / 1000.0 / count, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit()
