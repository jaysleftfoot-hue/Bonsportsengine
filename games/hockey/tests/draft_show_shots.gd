extends "test_base.gd"
## Pictures of the draft: the page, the commissioner, the walk and the close-up. With "film", it plays by itself for --write-movie.
##   --script res://tests/draft_show_shots.gd -- <folder> [film]
var _folder := ""
var _stage: DraftShow


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var given := OS.get_cmdline_user_args()
	_folder = given[0]
	root.add_child(Portraits.new())
	var league := _new_league(4)
	_play_until(league, league.year, League.DRAFT)
	# The sixth team on the list picks for the user.
	league.user_team = league.draft.order[5].owner
	Owner.set_goal(league)
	var theme := UiKit.make_theme(league.user_team)
	var film := given.size() > 1
	if not film:
		var hub := HubScreen.new()
		hub.league = league
		hub.theme = theme
		root.add_child(hub)
		hub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hub.open_tab("Draft")
		for i in 90:
			await process_frame
		await _shot("page_wait")
		hub.queue_free()
		await process_frame
	_stage = DraftShow.make(league)
	_stage.theme = theme
	_stage.hands_free = film
	root.add_child(_stage)
	var start := Time.get_ticks_msec()
	while not _stage.ready_to_show:
		await process_frame
	print("The stage is ready after %d ms" % (Time.get_ticks_msec() - start))
	if film:
		# Two picks, until the third one starts.
		for pick in 2:
			while _stage.clock < 15.0:
				await process_frame
			if pick == 0:
				while _stage.clock > 1.0:
					await process_frame
		for i in 45:
			await process_frame
		quit()
		return
	var names := {0.7: "a", 2.2: "b", 4.6: "c", 6.5: "d", 9.0: "e", 11.6: "f", 12.4: "f2", 13.2: "f3", 14.0: "g", 19.5: "h", 24.0: "i"}
	for at: float in names:
		_stage.clock = at
		for i in 12:
			await process_frame
		_stage.clock = at
		await process_frame
		await _shot(names[at])
	print("%d draw calls, %d triangles" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	var near := INF
	for i in 400:
		var at := _stage._guest.spot(i * 0.05)
		near = minf(near, Vector2(at.x - DraftShow.CUP.x, at.z - DraftShow.CUP.z).length())
	_check(near > 0.9, "he walks past the trophy with room to spare: %.2f m" % near)
	_check(league.draft.chosen.size() == 1, "one pick was made for one picture")
	_check(DraftShow.has_pick_left(league), "the user still has picks")
	await _stage.go_on()
	_check(league.draft.chosen.size() == 2, "Next pick makes exactly one pick")
	_stage.clock = 7.6
	for i in 40:
		await process_frame
	await _shot("j")
	_finish()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_folder, name])
