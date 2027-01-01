extends SceneTree
## Shows a football game as franchise does. After "--": [college=1] [game=N] [pace=0] [view=0] [speed=1] [seconds=N] [shots=folder] [every=2] [start=SPOT]

func _initialize() -> void:
	var said := {"college": "0", "game": "3", "pace": "0", "view": "0", "speed": "1", "seconds": "60", "shots": "", "every": "2"}
	for text in OS.get_cmdline_user_args():
		var two := text.split("=")
		if two.size() == 2: said[two[0]] = two[1]
	var w := World.make(Sport.FOOTBALL, said["college"] == "1", "", 11)
	Look.make(Sport.FOOTBALL, said["college"] == "1", w.user)
	root.msaa_3d = Viewport.MSAA_4X
	root.mesh_lod_threshold = 2.0
	var began := Time.get_ticks_msec()
	var shown := GridWatch.make(w, w.games[int(said["game"])])
	shown.pace = int(said["pace"])
	shown.view = int(said["view"])
	shown.speed = float(said["speed"])
	root.add_child(shown)
	while not shown.ready_to_show:
		await process_frame
	print("LOADED in %d ms, %d figures" % [Time.get_ticks_msec() - began, shown.crew._kept.size()])
	var since := 0.0
	var shot := 0
	var frames := PackedFloat64Array()
	var last := Time.get_ticks_usec()
	var stood := 0.0
	while since < float(said["seconds"]):
		await process_frame
		var took := (Time.get_ticks_usec() - last) / 1000000.0
		last = Time.get_ticks_usec()
		since += took if not OS.has_feature("movie") else 1.0 / Engine.get_frames_per_second() if false else took
		frames.append(took * 1000.0)
		if shown.now["at"] >= shown.now["ends"]: stood += took
		if said["shots"] != "" and since > shot * float(said["every"]):
			root.get_texture().get_image().save_jpg("%s/%03d.jpg" % [said["shots"], shot], 0.85)
			shot += 1
	frames.sort()
	print("FRAMES middle %.1f ms, 95 of 100 under %.1f, worst %.1f | waited for plays %.1f s of %.0f | score %s" % [frames[frames.size() / 2], frames[int(frames.size() * 0.95)], frames[-1], stood, since, shown.play.score])
	shown.queue_free()
	await process_frame
	quit()
