extends SceneTree
## Pictures of the pages that show penalties. Start: --script res://tests/flag_shots.gd -- <folder> <pro|college>
func _initialize() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	var college := OS.get_cmdline_user_args()[1] == "college"
	Motion.still = true
	var app: Control = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var w := World.make("football", college)
	w.rng.seed = 3
	app.show_world(w)
	var shown := {}
	for game: Dictionary in w.games.slice(0, 250):
		w.play(game)
		if game.has("box"): shown = game
	var line: Array = w.user.men.filter(func(man: Man) -> bool: return man.place in ["LT", "RT", "CB"])
	line.sort_custom(func(a: Man, b: Man) -> bool: return a.raw.get("pen", 0) > b.raw.get("pen", 0))
	for one: Array in [["box", func() -> void: app.dive(func(on: Canvas) -> void: Office.box(on, shown))],
			["player", func() -> void: app.dive(func(on: Canvas) -> void: Shared.player(on, line[0]))], ["leaders", func() -> void: app.dive(func(on: Canvas) -> void: Shared.leaders(on))]]:
		one[1].call()
		for i in 12:
			await process_frame
		if one[0] == "leaders":
			for press: Press in app.find_children("*", "Press", true, false):
				if press.title == "Flags": press.pressed.emit()
			for i in 12:
				await process_frame
		root.get_texture().get_image().save_png("%s/flags_%s_%s.png" % [folder, OS.get_cmdline_user_args()[1], one[0]])
	quit()
