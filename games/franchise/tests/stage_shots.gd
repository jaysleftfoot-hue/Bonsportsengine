extends SceneTree
## The draft on its stage: -- <folder> [film] [football or basketball]. Pictures of two picks, or one picture after another for a film (with --write-movie).


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var film := "film" in words
	Motion.still = true
	var app: Control = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var w := World.make("football" if "football" in words else ("basketball" if "basketball" in words else "baseball"), false, "", 77)
	app.show_world(w)
	if w.sport != Sport.BASEBALL:
		Season._open_draft(w)
	while not w.drafting and w.phase != "draft":
		Season.step(w)
	app.visit("Home")
	for i in 4:
		await process_frame
	await snap(words[0], "room")
	while Season.on_clock(w) != w.user:
		Season.take(w, Season._choice(w, Season.on_clock(w)))
	var picks: Array = []
	for turn in 3 if not film else 2:
		var club := Season.on_clock(w)
		var man: Man = Season.advice(w) if club == w.user else Season._choice(w, club)
		Season.take(w, man)
		picks.append([w.pick, club, man])
	app.visit("Home")
	for i in 4:
		await process_frame
	await snap(words[0], "room_after")
	var many := picks.size()
	var stage: DraftStage = app.show_stage(func() -> Array: return picks.pop_front() if not picks.is_empty() else [], true)
	stage.hands_free = true
	if film:
		await stage.over
		quit()
		return
	var slow: Array = []
	for turn in many:
		while stage.clock > 1.0 or stage._busy:
			await process_frame
		for at: float in ([0.45, 0.9, 1.6, 3.0, 4.0, 5.0, 6.8, 9.3, 10.2, 11.2, 13.0] if stage.walks() else [0.45, 0.9, 1.6, 3.0, 4.0, 5.0, 6.8]):
			while stage.clock < at and stage.row[0] > 0:
				await process_frame
			await snap(words[0], "stage_%d_%04.1f" % [turn, at])
		while turn < many - 1 and stage.clock > 1.0:
			await process_frame
	print("STAGE: pictures made, draw calls %d, triangles %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()


func snap(folder: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, name])
