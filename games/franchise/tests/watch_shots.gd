extends SceneTree
## Plays a watched game and saves pictures: out=<folder/prefix> every=<seconds> count=<pictures> [skip=<seconds>] [pace=] [speed=]
func _initialize() -> void:
	var o := {}
	for word in OS.get_cmdline_user_args():
		o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	root.msaa_3d = Viewport.MSAA_4X
	root.mesh_lod_threshold = 2.0
	seed(int(o.get("seed", "5")))
	var w := World.make(Sport.BASEBALL, o.has("college"))
	Look.make(Sport.BASEBALL, false, w.user)
	var game: Dictionary = w.next_game(w.user)
	var watch := BallWatch.make(w, game)
	watch.pace = int(o.get("pace", "1"))
	root.add_child(watch)
	watch.only = Array(str(o["only"]).split(",")) if o.has("only") else []
	watch.speed = float(o.get("speed", "1"))
	var t := Time.get_ticks_msec()
	while not watch.ready_to_show:
		await process_frame
	print("loaded in %d ms" % (Time.get_ticks_msec() - t))
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var gpu := 0.0
	var every := float(o.get("every", "1"))
	var time := -float(o.get("skip", "0"))
	var taken := 0
	var worst := 0
	var sum := 0.0
	var n := 0
	while taken < int(o.get("count", "8")):
		await process_frame
		if watch._now.is_empty(): break
		time += 1.0 / 60.0
		worst = maxi(worst, watch.spent)
		sum += watch.spent
		n += 1
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		if time >= taken * every:
			root.get_texture().get_image().save_png("%s%02d.png" % [o["out"], taken])
			taken += 1
	print("gpu %.2f ms" % (gpu / n))
	print("script %.2f ms on average, %.2f ms at most; draw calls %d, triangles %d" % [sum / n / 1000.0, worst / 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
