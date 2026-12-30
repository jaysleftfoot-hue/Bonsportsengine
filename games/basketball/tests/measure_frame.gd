extends SceneTree
## Measures the milliseconds a frame costs with ten players and the ball in a full gym. It isn't a test.
## godot --path . --script res://tests/measure_frame.gd -- [width x height] [picture]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var size := (args[0] if args.size() > 0 else "1920x1080").split("x")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(int(size[0]), int(size[1]))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var home := league.teams[3]
	var away := league.teams[40]
	var gym := Gym.make(home.school, home.name, home.primary, home.secondary, league.sponsors, ["Conference champions"])
	root.add_child(gym)
	var camera := Camera3D.new()
	camera.fov = 42.0
	root.add_child(camera)
	camera.look_at_from_position(Vector3(0, 7.5, 21), Vector3(3, 0.8, 0))
	camera.current = true
	await _measure("empty gym", 90)
	for team: Team in [home, away]:
		var five := team.rotation().slice(0, 5)
		for i in 5:
			var figure := PlayerFigure.new()
			root.add_child(figure)
			figure.wear(five[i], team, "home" if team == home else "away")
			figure.play("dribble" if team == home and i == 0 else ("defend" if team == away else "run"), 0.0)
			figure.position = Vector3([3.0, 7.0, 8.0, 11.0, 12.0][i] + (1.2 if team == away else 0.0), 0, [0.0, -5.0, 5.0, -2.5, 2.0][i])
			figure.rotation.y = PI / 2.0 if team == home else -PI / 2.0
	await _measure("ten players", 200)
	if args.size() > 1:
		root.get_texture().get_image().save_png(args[1])
	quit()


func _measure(what: String, frames: int) -> void:
	for i in 60:
		await process_frame
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var gpu := 0.0
	var cpu := 0.0
	var clock := Time.get_ticks_usec()
	for i in frames:
		await process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
	print("%s: %.1f ms a frame, %.1f of it drawing on the graphics card, %.1f handing out the work; %d draws" % [what, (Time.get_ticks_usec() - clock) / 1000.0 / frames, gpu / frames, cpu / frames, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
