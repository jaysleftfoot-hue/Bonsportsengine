extends "res://tests/test_base.gd"
## Pictures of the newspaper's draft pages: --script res://tests/paper_draft_shots.gd -- <folder> <days, or draft>


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var given := OS.get_cmdline_user_args()
	root.add_child(Portraits.new())
	var league := _new_league(4)
	league.user_team = league.teams[4]
	Owner.set_goal(league)
	if given[1] == "draft":
		_play_until(league, league.year, League.DRAFT)
		league.draft.run(league, true, 4)
	else:
		SeasonCycle.let_assistant_handle(league)
		SeasonCycle.advance(league)
		league.sim_until(int(given[1]))
		for row in DraftDesk.board(league).slice(2, 20):
			if int(row["place"]) % 4 == 0:
				league.scouting_board[(row["thing"] as Player).id] = 20
	var hub := HubScreen.new()
	hub.league = league
	hub.theme = UiKit.make_theme(league.user_team)
	root.add_child(hub)
	hub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for view: String in ["home", "board", "mock", "news"]:
		if view == "home":
			hub.open_tab("Home")
		else:
			hub.go_to("Newspaper", view if view != "news" else league.paper.latest())
		for i in 70:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [given[0], given[1], view])
		if view in ["board", "mock"]:
			var tab: PaperTab = hub.find_children("*", "PaperTab", true, false)[0]
			print(view, " built in %.1f ms" % tab.build_msec)
			tab._area.scroll_vertical = 2000
			for i in 4:
				await process_frame
			root.get_texture().get_image().save_png("%s/%s_%s_2.png" % [given[0], given[1], view])
	quit()
