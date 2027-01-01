extends "res://tests/test_base.gd"
## Pictures of Discipline on a player's page and in the roster. Start: --script res://tests/calm_shots.gd -- <folder>

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1600, 900)
	root.add_child(Portraits.new())
	var league := _new_league(4)
	league.user_team = league.teams[4]
	Owner.set_goal(league)
	var hub := HubScreen.new()
	hub.league = league
	hub.theme = UiKit.make_theme(league.user_team)
	root.add_child(hub)
	hub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var men := league.user_team.roster.duplicate()
	men.sort_custom(func(a: Player, b: Player) -> bool: return a.rating("discipline") < b.rating("discipline"))
	for man: Player in [men[0], men[-1]]:
		hub.go_to("Player", man)
		await _snap("hockey_player_%d" % man.rating("discipline"))
	hub.go_to("Rosters")
	for i in 6: await process_frame
	for table: Node in hub.find_children("*", "", true, false):
		if table is StatTable and table.is_visible_in_tree(): table.show_page("DEFENSIVE IQ")
	await _snap("hockey_roster")
	quit()


func _snap(title: String) -> void:
	for i in 110: await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], title])
