extends SceneTree
## The depth chart in 3D: -- <folder> [college]. Pictures, and that a man can be put in and two can trade places.


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var college := "college" in words
	Motion.still = true
	var app: Control = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var w := World.make("baseball", college, "", 77)
	app.show_world(w)
	for day in 20:
		Season.step(w)
	app.visit("Lineup")
	for i in 4:
		await process_frame
	await snap(words[0], "lineup")
	var from := Time.get_ticks_msec()
	var chart: FieldChart = app.show_chart()
	while not chart.ready_to_show:
		await process_frame
	var opened := Time.get_ticks_msec() - from
	while chart.clock < 1.0:
		await process_frame
	await snap(words[0], "chart_ss")
	chart.choose("CF")
	await process_frame
	await process_frame
	await snap(words[0], "chart_cf")
	# Everybody on every list can really be put in, and nobody plays twice or is lost.
	var bad := 0
	var swaps := 0
	for spot: String in FieldChart.SPOTS:
		for man: Man in chart.can_play(spot).slice(1, 4):
			var was := chart._who(spot)
			var at := chart._plays_now(man)
			chart.put(man, spot)
			var nine := {}
			for row: Array in w.user.lineup():
				nine[row[0]] = row[1]
			if chart._who(spot) != man or nine.size() != 9 or chart.men[spot][1] != man or at != "" and nine.get(was) != at:
				bad += 1
				print("BAD: %s at %s" % [man.full(), spot])
			if at != "":
				swaps += 1
			chart.put(was, spot)
			await process_frame
	var spent := 0.0
	for i in 200:
		await process_frame
		var began := Time.get_ticks_usec()
		chart._process(0.016)
		spent += (Time.get_ticks_usec() - began) / 1000.0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for i in 10:
		await process_frame
	print("CHART: opened in %d ms, %d traded places, %s" % [opened, swaps, "ALL GOOD" if bad == 0 else "%d BAD" % bad])
	print("CHART: %d draw calls, %d triangles, graphics %.1f ms, work %.1f ms" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()), spent / 200.0])
	chart.choose("RP")
	for i in 3:
		await process_frame
	await snap(words[0], "chart_rp")
	chart.leave()
	for i in 4:
		await process_frame
	await snap(words[0], "after")
	quit()


func snap(folder: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, name])
