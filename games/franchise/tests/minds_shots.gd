extends SceneTree
## Pictures of the pages that show what football players remember. Start: --script res://tests/minds_shots.gd -- <folder>
func _initialize() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	Motion.still = true
	var app: Control = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var w := World.make("football", false)
	w.rng.seed = 3
	app.show_world(w)
	var shown := {}
	for game: Dictionary in w.games.slice(0, 200):
		w.play(game)
		if game.has("box") and (shown.is_empty() or game["box"]["heads"].size() > shown["box"]["heads"].size()):
			shown = game
	for one: Array in [["plan", func() -> void: app.visit("Game plan")], ["box", func() -> void: app.dive(func(on: Canvas) -> void: Office.box(on, shown))],
			["player", func() -> void: app.dive(func(on: Canvas) -> void: Shared.player(on, w.user.fit("MLB")[0]))]]:
		one[1].call()
		for i in 12:
			await process_frame
		root.get_texture().get_image().save_png(folder + "/minds_%s.png" % one[0])
	quit()
