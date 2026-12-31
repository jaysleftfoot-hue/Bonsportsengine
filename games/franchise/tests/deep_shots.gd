extends "res://tests/shots.gd"
## Pictures of every part of the advanced stats page.
## Start: --script res://tests/deep_shots.gd -- <folder> <edition>

func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	folder = words[0]
	var app: Control = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.show_world(World.make("baseball", words[1].ends_with("college"), ""))
	var w: World = app.world
	app.visit("Advanced stats")
	await snap("%s_first_day" % words[1])
	# Real years first, so that the player card has some.
	var years := SeasonRun.new()
	for number in 1 if w.college else 2:
		years._year(w, number + 1)
	while w.cursor < w.games.size() * 0.62:
		Season.step(w)
	app.visit("Home")
	app.visit("Advanced stats")
	for group: Array in Numbers.GROUPS:
		push(group[0])
		for tab: Array in group[2]:
			push(tab[0])
			await snap("%s_%s_%s" % [words[1], group[0], (tab[0] as String).replace(" ", "_")])
		push("What do these mean?")
		await snap("%s_%s_words" % [words[1], group[0]])
		push("Back to the numbers")
	var deep := DeepStats.make(w)
	for group: String in ["bat", "SP", "RP"]:
		var men := deep.men(group)
		men.sort_custom(func(a: Man, b: Man) -> bool: return deep.of(a)["WAR"] > deep.of(b)["WAR"])
		app.card(men[0])
		push("Advanced")
		await snap("%s_card_%s" % [words[1], group])
		push("All ratings")
		app.back()
	push("My team")
	push("Hitters")
	await snap("%s_mine" % words[1])
	quit()


func push(title: String) -> void:
	for one: Node in root.find_children("*", "Button", true, false):
		if one is Press and (one as Press).title == title:
			(one as Press).pressed.emit()
			return
	print("NO BUTTON ", title)
