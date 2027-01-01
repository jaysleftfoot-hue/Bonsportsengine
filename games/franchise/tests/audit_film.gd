extends "res://tests/audit_dump.gd"
## Audit: pictures of moments of the dumped plays. The same arguments as audit_dump.gd (seed, many, college, kicks), and
## shots=play:man:from:to:every:view:far;...  view: side, front, back, left, top (moves with the man), wide. out=<folder>

func _initialize() -> void:
	for word in OS.get_cmdline_user_args():
		o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	root.size = Vector2i(640, 480)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.msaa_3d = Viewport.MSAA_4X
	var w := World.make(Sport.FOOTBALL, o["college"] == "1", "", 11)
	Look.make(Sport.FOOTBALL, o["college"] == "1", w.user)
	_jobs(w)
	var watch := GridWatch.make(w, w.games[int(o["game"])])
	root.add_child(watch)
	while not watch.ready_to_show:
		await process_frame
	watch.paused = true
	watch.set_process(false)
	watch.bug.visible = false
	var made := {}
	for shot: String in o["shots"].split(";", false):
		var s := shot.split(":")
		var i := int(s[0])
		if not made.has(i):
			var play := make(jobs[i])
			play.play_out()
			play.go_on(3.2)
			made[i] = play
		var play: GridPlay = made[i]
		var its: Dictionary = jobs[i]["now"]
		watch.stadium.put_under(its["spot"], 1)
		watch.crew.bring(play, its["side"])
		var at := float(s[2])
		watch.crew.show_at(at + 0.9, 1.0)
		var n := 0
		var look := Vector3.INF
		while at <= float(s[3]) + 0.001:
			for k in 4:
				watch.crew.show_at(at + 1.0 - 0.05 + 0.0125 * (k + 1), 0.0125)
			var man := play.crowd.men[int(s[1])]
			var spot := Vector3(man.middle.x, 0.9, man.middle.z)
			var far := float(s[6])
			if s[5] == "wide":
				if not look.is_finite(): look = spot
				spot = look
			var off: Vector3 = {"side": Vector3(0, 0.25, 1), "front": Vector3(1, 0.25, 0.15), "back": Vector3(-1, 0.3, 0.15), "left": Vector3(0, 0.25, -1), "top": Vector3(-0.25, 1, 0), "wide": Vector3(-0.3, 0.55, 1)}[s[5]]
			watch.camera.fov = 32.0
			watch.camera.position = spot + off.normalized() * far
			watch.camera.look_at(spot)
			await process_frame
			await process_frame
			root.get_texture().get_image().save_jpg("%s/p%d_m%s_%s_%02d.jpg" % [o["out"], i, s[1], s[5], n], 0.9)
			n += 1
			at += float(s[4])
		print("shot ", shot, " ", n, " pictures, film ", play.film.size())
	watch.queue_free()
	await process_frame
	quit()
