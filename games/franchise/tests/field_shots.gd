extends SceneTree
## Pictures of a watched football play from every camera, and what a frame costs there. Needs a window, so no --headless.
## out=<folder> game=3 college=0 plays=2 at=1.6 (seconds after the play begins)

const VIEWS := ["behind", "side", "high", "close"]


func _initialize() -> void:
	var o := {"out": "user://", "game": "3", "college": "0", "plays": "2", "at": "1.6"}
	for word in OS.get_cmdline_user_args():
		o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	root.size = Vector2i(1920, 1080)
	root.msaa_3d = Viewport.MSAA_4X
	root.mesh_lod_threshold = 2.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var w := World.make(Sport.FOOTBALL, o["college"] == "1", "", 11)
	Look.make(Sport.FOOTBALL, o["college"] == "1", w.user)
	var watch := GridWatch.make(w, w.games[int(o["game"])])
	root.add_child(watch)
	var patience := Time.get_ticks_msec() + 90000
	while not watch.ready_to_show and Time.get_ticks_msec() < patience:
		await process_frame
	if not watch.ready_to_show:
		print("BAD the game never got ready")
		quit(1)
		return
	var screen := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(screen, true)
	var made := 0
	var last := {}
	while made < int(o["plays"]) and Time.get_ticks_msec() < patience:
		await process_frame
		if watch.now.is_empty() or watch.now["kind"] != "play" or is_same(watch.now, last) or watch.now["at"] < float(o["at"]):
			continue
		last = watch.now
		watch.set_process(false)
		for view in VIEWS.size():
			watch.view = view
			watch._film(0.0)
			for i in 20:
				await process_frame
			var gpu := PackedFloat32Array()
			var cpu := PackedFloat32Array()
			for i in 150:
				await process_frame
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(screen))
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(screen))
			gpu.sort()
			cpu.sort()
			print("MS play %d %-7s gpu %.2f cpu %.2f calls %d" % [made, VIEWS[view], gpu[75], cpu[75], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%d_%s.png" % [o["out"], made, VIEWS[view]])
		watch.view = 0
		watch.set_process(true)
		made += 1
	print("DONE ", made, " plays")
	watch.queue_free()
	await process_frame
	quit()
