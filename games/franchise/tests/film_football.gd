extends SceneTree
## Films a watched football game: run with --write-movie --fixed-fps 30. seconds= game= view= pace= [college=1]
## Time in the film stands still while the next play is being worked out, so that it shows what a fast computer shows.

func _initialize() -> void:
	var o := {"seconds": "60", "game": "3", "view": "0", "pace": "0", "college": "0", "views": "0"}
	for word in OS.get_cmdline_user_args():
		o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	root.msaa_3d = Viewport.MSAA_4X
	root.mesh_lod_threshold = 2.0
	var w := World.make(Sport.FOOTBALL, o["college"] == "1", "", 11)
	Look.make(Sport.FOOTBALL, o["college"] == "1", w.user)
	var watch := GridWatch.make(w, w.games[int(o["game"])])
	watch.pace = int(o["pace"])
	watch.view = int(o["view"])
	root.add_child(watch)
	while not watch.ready_to_show:
		await process_frame
	print("FROM ", Engine.get_process_frames())
	var last := {}
	for i in int(o["seconds"]) * 30:
		# A new view now and then.
		if o["views"] == "1" and not is_same(watch.now, last) and watch.now["kind"] == "play":
			if not last.is_empty():
				watch.view = (watch.view + 1) % 3
			last = watch.now
		while watch.now["at"] > watch.now["ends"] - 0.1 and watch._next.is_empty() and (watch.director.ready.is_empty() or watch.director.ready[0].has("thread") and watch.director.ready[0]["thread"].is_alive()) and not watch.play.over:
			watch.director.go_on()
			OS.delay_msec(10)
		await process_frame
	print("TO ", Engine.get_process_frames())
	watch.queue_free()
	await process_frame
	quit()
