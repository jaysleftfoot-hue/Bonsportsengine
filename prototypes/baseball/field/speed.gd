extends SceneTree
## Milliseconds a frame takes from every camera of the tour.
func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(1920, 1080)
	var main: Node3D = load("res://main.gd").new()
	root.add_child(main)
	main._stays = true
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for i in 40: await process_frame
	for shot in 8:
		main._shot = shot
		for i in 30: await process_frame
		var from := Time.get_ticks_usec()
		var gpu := 0.0
		for i in 200:
			await process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		print("camera %d: %.2f ms a frame, graphics card %.2f ms, %d thousand triangles, %d draws" % [shot + 1, (Time.get_ticks_usec() - from) / 200000.0, gpu / 200.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit()
