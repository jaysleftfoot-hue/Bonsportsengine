extends SceneTree
## Takes pictures of every network's score graphic. It isn't a test.
## godot --path . --script res://tests/photo_bugs.gd -- <folder> [background picture]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var networks := Networks.read(league.pack)
	var back := TextureRect.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if args.size() > 1:
		back.texture = ImageTexture.create_from_image(Image.load_from_file(args[1]))
	root.add_child(back)
	var spot := 0
	var show := {"round": "Sweaty Sixteen", "is_final": false, "show": "Bon May Madness", "special": "", "region": "Harbor Region"}
	var all: Array = []
	for network: Dictionary in networks["regional"] + networks["prime_time"]:
		all.append([network["design"][0], {"network": network, "design": network["design"][0]}])
	for entry: Array in [["bsn_slate", "Round of 64", "", false], ["bsn_rail", "Elated Eight", "Bon's Birthday Game", false], ["bsn_crest", "Bon Four", "", false], ["bsn_crown", "Championship", "", true]]:
		var made := show.duplicate()
		made.merge({"network": networks["playoffs"][0], "design": entry[0], "round": entry[1], "special": entry[2], "is_final": entry[3]}, true)
		all.append([entry[0], made])
	for entry: Array in all:
		var home := league.teams[(spot * 37 + 5) % league.teams.size()]
		var away := league.teams[(spot * 53 + 90) % league.teams.size()]
		spot += 1
		home.rank = 4
		home.seed_number = 1
		away.seed_number = 12
		var bug := Scorebug.create(entry[1], home, away)
		root.add_child(bug)
		for view in 3:
			var state := BugState.new()
			state.period = "2ND"
			state.points.assign([78, 74] if view < 2 else [104, 101])
			state.fouls.assign([8, 11] if view == 1 else [5, 6])
			state.timeouts.assign([2, 1])
			state.clock = ["7:42", "1:07", "FINAL"][view]
			state.share = [0.38, 0.05, 0.0][view]
			state.shot_clock = [18, 4, -1][view]
			state.ball = [0, 1, -1][view]
			if view == 2:
				state.finished = true
				state.winner = 0
				state.period = "OT"
			bug.show_state(state)
			if view == 1:
				state = BugState.new()
				bug.tell("%s on a 9-0 run" % home.school)
			bug.advance(1.0, 0.0)
			await _keep(args[0], "%s_%d" % [entry[0], view], bug)
			if view == 0:
				bug.celebrate(0, "THREE")
				bug.advance(1.0, 0.0)
				await _keep(args[0], "%s_big" % entry[0], bug)
				bug._goal_side = -1
		bug.free()
	quit()


## Cuts out the part with the graphic.
func _keep(folder: String, name: String, bug: BseScorebug) -> void:
	bug.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	# The graphic is placed in the units of the canvas, the picture is in pixels.
	var area := root.get_final_transform() * bug.get_global_transform() * Rect2(bug.origin(), bug.box).grow(44)
	picture.get_region(Rect2i(area.intersection(Rect2(Vector2.ZERO, picture.get_size())))).save_png(folder.path_join(name + ".png"))
