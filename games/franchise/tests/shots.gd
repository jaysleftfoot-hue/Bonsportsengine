extends SceneTree
## Takes a picture of every page, in the middle of a season and then through the summer.
## Start: --script res://tests/shots.gd -- <folder> <edition> [team or -] [page,page or -] [summer]

var folder := ""


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	folder = words[0]
	Motion.still = true
	var app: Control = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	if words[1] == "menus":
		for one: Array in MainMenu.GAMES:
			if (one[5] as Array).is_empty():
				app.only = one[0]
				app.title()
				await snap("main_" + one[0])
				app.dive(func(on: Canvas) -> void: Office.choose(on, (one[0] as String).get_slice("_", 0), (one[0] as String).ends_with("college")))
				await snap("choose_" + one[0])
				app.back()
		app.only = ""
		app.title()
		await snap("main_all")
		quit()
		return
	if words[1] == "menu":
		app.only = "football_college"
		app.title()
		await snap("menu_football_college")
		app.dive(func(on: Canvas) -> void: Office.choose(on, "football", true))
		await snap("menu_choose_football_college")
		app.back()
		app.only = ""
		app.title()
		await snap("menu_all")
		quit()
		return
	if words[1] == "start":
		await snap("start_title")
		app.dive(func(on: Canvas) -> void: Office.choose(on, "baseball", false))
		await snap("start_choose_pro")
		app.back()
		app.dive(func(on: Canvas) -> void: Office.choose(on, "football", true))
		await snap("start_choose_college")
		app.back()
		app.dive(func(on: Canvas) -> void: Office.files(on))
		await snap("start_files")
		quit()
		return
	var edition := words[1]
	app.show_world(World.make(edition.get_slice("_", 0), edition.ends_with("college"), words[2] if words.size() > 2 and words[2] != "-" else ""))
	var wanted: Array = words[3].split(",") if words.size() > 3 and words[3] != "-" else []
	var w: World = app.world
	if wanted.is_empty():
		app.visit("Home")
		await snap(edition + "_00_opening_day")
	# The board while it is set up: "scouting" as the page wanted.
	if "scouting" in wanted:
		w.trail.fill_board()
		var men := w.trail.board()
		men.sort_custom(func(a: BseRace, b: BseRace) -> bool: return a.place < b.place)
		for i in 6:
			for turn in 4 - i / 2:
				w.trail.look(men[i])
		app.set_meta("row", (w.trail.host as RecruitDesk).who(men[4]))
		for page: String in ["My board", "Find recruits"]:
			app.visit(page)
			await snap("%s_before_%s" % [edition, page.to_lower().replace(" ", "_")])
		app.card((w.trail.host as RecruitDesk).who(men[4]))
		await snap(edition + "_before_recruit")
		app.set_meta("recruit_view", 1)
		app.again()
		await snap(edition + "_before_recruit_2")
		app.set_meta("recruit_view", 0)
	# The coaches before the season, when they can be hired: "staff" as the page wanted.
	if "staff" in wanted:
		for at: int in 2:
			app.set_meta("coach", at)
			app.visit("Coaches")
			await create_timer(1.0).timeout
			await snap("%s_staff_%d" % [edition, at])
		app.set_meta("coach_market", true)
		app.again()
		await create_timer(1.0).timeout
		await snap(edition + "_staff_hire")
		app.set_meta("coach_market", false)
		app.set_meta("coach", 0)
	# Some players on the board first, then most of a season.
	if w.college:
		w.trail.fill_board()
	for man: Man in w.prospects.slice(0, 12):
		man.wanted = true
	while w.cursor < w.games.size() * 0.62:
		var day := w.today
		Season.step(w)
		if w.drafting:
			app.show_world(w)
			for name: String in ["day", "pick", "over"]:
				if name == "pick":
					app.visit("The draft")
					await snap(edition + "_draft_order")
					Season.next(w)
				elif name == "over":
					while not Season.draft_over(w):
						Season.take(w, Season.advice(w) if Season.on_clock(w) == w.user else Season._choice(w, Season.on_clock(w)))
				app.visit("Home")
				await snap("%s_draft_%s" % [edition, name])
			Season.next(w)
			for page: String in ["Home", "The draft", "Draft board"]:
				app.visit(page)
				await snap("%s_draft_then_%s" % [edition, page.to_lower().replace(" ", "_")])
		if w.college and w.today / 7 != day / 7:
			w.trail.fill_board()
	var pages: Array = []
	for section: Array in app.sections:
		for page: Array in section[2]:
			pages.append(page[0])
	pages.append_array(["player", "teams", "ahead"])
	if w.college:
		pages.append("recruit")
	if w.sport == Sport.FOOTBALL:
		pages.append("books")
	if app.look.has_menus or app.look.fronts:
		pages.append_array(["menu 1", "menu 2", "menu 3"])
	# The papers' boards: "boards" as the page wanted.
	if "boards" in wanted:
		for at: int in [1, 2, 3, 0]:
			app.set_meta("paper", at)
			app.visit("Newspaper")
			await snap("%s_paper_%d" % [edition, at])
			for page: Node in app.find_children("*", "ScrollContainer", true, false) if at == 0 else []:
				page.scroll_vertical = 99999
				await snap("%s_paper_0_below" % edition)
	for page: String in pages:
		if wanted.is_empty() or page.to_lower().replace(" ", "_") in wanted:
			if page == "recruit":
				var mine := w.trail.board()
				mine.sort_custom(func(a: BseRace, b: BseRace) -> bool: return w.trail.host.known(a) > w.trail.host.known(b))
				app.card((w.trail.host as RecruitDesk).who(mine[0]))
			elif page.begins_with("menu"):
				app.enter(int(page.right(1)))
			else:
				app.visit(page)
			await snap("%s_%s" % [edition, page.to_lower().replace(" ", "_")])
	if words.size() > 4:
		await summer(app, w, edition)
	quit()


func summer(app: Control, w: World, edition: String) -> void:
	var number := 0
	var seen := {}
	var start := w.year
	while (w.year == start or w.phase != "season") and number < 90:
		number += 1
		var key := w.phase + (str(w.bracket.size()) if w.phase == "playoffs" else ("y" if w.phase == "draft" and Season.on_clock(w) == w.user else ""))
		if not seen.has(key) and w.phase != "season":
			seen[key] = true
			app.visit("Home")
			await snap("%s_s%02d_%s" % [edition, seen.size(), key])
			for view in [1, 2] if w.phase == "arbitration" else []:
				app.set_meta("pay_view_arbitration", view)
				app.visit("Contracts")
				await snap("%s_s%02d_%s_%d" % [edition, seen.size(), key, view])
		if w.phase in ["season", "playoffs"]:
			var phase := w.phase
			var size := w.bracket.size()
			while w.phase == phase and w.bracket.size() == size:
				Season.step(w)
		elif w.phase == "draft" and Season.on_clock(w) == w.user:
			Season.take(w, Season.advice(w))
		else:
			if w.phase == "camp":
				Season.tidy(w, w.user)
			Season.next(w)
	for page: String in ["Home", "History", "player", "Awards"]:
		app.visit(page)
		await snap("%s_t_%s" % [edition, page.to_lower()])
	Season.step(w)
	Season.step(w)
	for i in 2:
		app.visit("Awards")
		await process_frame
		for one: Button in app.find_children("*", "Button", true, false):
			if one is Press and one.title == [Season.first_team_name(app.world), "Past winners"][i]:
				one.pressed.emit()
				break
		await snap("%s_u_%d" % [edition, i])


func snap(name: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, name])
