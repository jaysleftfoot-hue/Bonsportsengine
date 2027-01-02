extends SceneTree
## Takes pictures of every page of sandbox mode. It isn't a test, and nothing is saved.
## godot --path . --script res://tests/photo_sandbox.gd -- <folder> [size, such as 1600x900] [only pages whose name has this in it]

const MainScene := preload("res://main.tscn")

var _folder := ""
var _only := ""


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0]
	_only = args[2] if args.size() > 2 else ""
	var size := (args[1] if args.size() > 1 else "1600x900").split("x")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(int(size[0]), int(size[1]))
	var main := MainScene.instantiate()
	root.add_child(main)
	await _wait(12)
	var start: StartScreen = main._screen
	start._show(true)
	await _wait(110)
	await _keep("start_off")
	start._sandbox.button_pressed = true
	await _wait(10)
	await _keep("start_on")
	# The button below the conference is on the screen, whatever the conference has to say about itself.
	var conference := start._conference
	var lowest := 0.0
	for index in start._conference_select.item_count:
		start._conference = start._conference_select.get_item_metadata(index)
		start._show_card()
		await _wait(2)
		lowest = maxf(lowest, start._start.get_global_rect().end.y)
	print("%s  the start button ends at %d of %d" % ["PASS" if lowest <= start.get_viewport_rect().size.y else "FAIL", lowest, start.get_viewport_rect().size.y])
	start._conference = conference
	start._show_card()
	start._on_start()
	await _wait(10)
	var league: League = main._league
	await _wait(110)
	await _keep("home")
	league.start_season()
	while league.day < 40:
		league.advance()
	await _pages(main, "season")
	while league.phase != League.PORTAL:
		league.advance()
	await _shot(main, "portal", "players", "portal", 0, 3)
	quit()


func _pages(main: Node, when: String) -> void:
	var mine: String = main._league.user_team.id
	await _shot(main, when, "players", mine, 0, 5)
	await _shot(main, when, "players", "class", 0, 4)
	await _shot(main, when, "teams", mine, 3, 4)
	await _shot(main, when, "coaches", mine, 0, 3)
	await _shot(main, when, "coaches", mine, 1, 1)
	await _shot(main, when, "league", "", 0, 3)
	await _shot(main, when, "move", mine, 0, 1)


func _shot(main: Node, when: String, kind: String, team: String, which: int, sheets: int) -> void:
	var hub: HubScreen = main._screen
	hub.refresh()
	hub.go_to("Sandbox")
	await _wait(6)
	var tab: SandboxTab = hub._current()
	for sheet in sheets:
		var name := "%s_%s%s_%d_%d" % [when, kind, "_" + team if team in ["class", "portal"] else "", which, sheet]
		if _only != "" and not _only in name:
			continue
		tab._at["kind"] = kind
		if team != "":
			tab._at["team"] = team
		tab._at["tab"] = sheet
		tab._at.erase("thing")
		var all := Sandbox.things(main._league, kind, tab._at["team"])
		if which < all.size():
			tab._at["thing"] = all[which][0]
		tab.refresh()
		await _wait(50)
		await _keep(name)
		for scroll: ScrollContainer in tab.find_children("*", "ScrollContainer", true, false):
			if scroll.get_child_count() > 0 and scroll.get_child(0) is Control and (scroll.get_child(0) as Control).size.y > scroll.size.y + 20:
				scroll.scroll_vertical = 100000
				await _wait(4)
				await _keep(name + "_below")


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _keep(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_folder.path_join(name + ".png"))
	print("kept ", name)
