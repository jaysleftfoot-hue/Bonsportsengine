extends SceneTree
## Pictures of baseball player cards, both rating pages. Start: --script res://tests/cards.gd -- <folder> <baseball_pro|baseball_college>

var folder := ""


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	folder = words[0]
	var app: Control = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var college := words[1].ends_with("college")
	app.show_world(World.make("baseball", college))
	var w: World = app.world
	while w.cursor < w.games.size() * 0.5:
		Season.step(w)
	var who := {}
	for place: String in ["C", "SS", "SP"]:
		who[place] = w.user.fit(place)[0]
	who["new"] = (w.recruits if college else w.prospects)[2]
	for key: String in who:
		app.card(who[key])
		await snap("%s_card_%s" % [words[1], key])
		for one: Button in app.find_children("*", "Button", true, false):
			if one is Press and one.title == "All ratings":
				one.pressed.emit()
				await snap("%s_card_%s_all" % [words[1], key])
				break
	for page: String in ["Pitchers", "Lineup", "Roster", "My board", "Draft board"]:
		for section: Array in app.sections:
			if section[2].any(func(one: Array) -> bool: return one[0] == page):
				app.visit(page)
				await snap("%s_card_page_%s" % [words[1], page.to_lower().replace(" ", "_")])
	print(app.sections.map(func(one: Array) -> Array: return one[2].map(func(two: Array) -> String: return two[0])))
	quit()


func snap(name: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, name])
