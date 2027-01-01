extends SceneTree
## Takes pictures of the menu screens of a saved league. It isn't a test.
## godot --path . --script res://tests/photo_menus.gd -- <folder> <save or "start"> <screens, such as Home,Roster> [size, such as 1600x900]

const MainScene := preload("res://main.tscn")


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var size := (args[3] if args.size() > 3 else "1600x900").split("x")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(int(size[0]), int(size[1]))
	var main := MainScene.instantiate()
	root.add_child(main)
	await _wait(12)
	if args[1] == "start":
		await _keep(args[0], "start")
		main._screen._show(true)
		await _wait(110)
		await _keep(args[0], "start_new")
		main.show_settings()
		await _wait(6)
		await _keep(args[0], "settings")
		quit()
		return
	var league := League.load_save(args[1])
	main._on_league_ready(league)
	var hub: HubScreen = main._screen
	await _wait(10)
	var stage := args[1].get_file().get_basename()
	for title in args[2].split(","):
		var about: Variant = null
		var parts := title.split(":")
		match parts[0]:
			"Player":
				about = HomeTab.star_of(league.user_team)
				if parts.size() > 1:
					about = league.recruit(league.board[0]).player if parts[1] == "recruit" and not league.board.is_empty() else league.user_team.roster[-1]
			"Game":
				for fixture in league.games_of(league.user_team):
					if fixture.result:
						about = fixture
			"Settings":
				main.show_settings()
				await _wait(10)
				await _keep(args[0], stage + "_Settings")
				continue
			"Gym":
				main.show_gym()
				await _wait(40)
				await _keep(args[0], stage + "_Gym")
				continue
		hub.go_to(parts[0], about)
		await _wait(8)
		var tab: HubTab = hub._current()
		if parts.size() > 1 and parts[0] != "Player":
			_press(tab, parts[1])
			await _wait(8)
		if parts[-1] == "below":
			for scroll: ScrollContainer in tab.find_children("*", "ScrollContainer", true, false):
				scroll.scroll_vertical = 100000
		if parts[0] == "Roster" and parts.size() > 1:
			tab._table_view.show_page(parts[1])
			await _wait(4)
		# The faces come one after another.
		await _wait(110)
		await _keep(args[0], "%s_%s" % [stage, title.replace(":", "_").replace(" ", "")])
	quit()


## Presses the button with this text.
func _press(parent: Node, text: String) -> bool:
	for child in parent.get_children():
		if child is Button and (child as Button).text.to_upper() == text.to_upper():
			if (child as Button).toggle_mode:
				(child as Button).button_pressed = true
			(child as Button).pressed.emit()
			return true
		if _press(child, text):
			return true
	return false


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _keep(folder: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))
	print("kept ", name)
