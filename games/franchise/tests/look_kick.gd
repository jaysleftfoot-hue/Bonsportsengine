extends SceneTree
## Pictures of one kick in the viewer. After "--": shots=folder what=goal|punt|extra spot=N at=-1.2,0.3,... [seed=N] [views=0,1,2,near,replay] [man=N] [chance=N] [college=1]
## Times are those of the play: 0 is the snap, and k+0.1 is a tenth after the kick.

func _initialize() -> void:
	var o := {"shots": "", "what": "goal", "spot": "75", "at": "-0.9,0.4,1.0,k+0.0,k+0.5,k+1.5", "seed": "100", "views": "0", "man": "7", "college": "0", "chance": "0"}
	for word in OS.get_cmdline_user_args():
		o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	root.msaa_3d = Viewport.MSAA_4X
	root.mesh_lod_threshold = 2.0
	var w := World.make(Sport.FOOTBALL, o["college"] == "1", "", 11)
	Look.make(Sport.FOOTBALL, o["college"] == "1", w.user)
	var watch := GridWatch.make(w, w.games[3])
	root.add_child(watch)
	while not watch.ready_to_show:
		await process_frame
	watch.paused = true
	var spot := int(o["spot"])
	var its: Dictionary = watch.now["told"]["now"].duplicate()
	var side: int = its["side"]
	var goal: bool = o["what"] != "punt"
	its.merge({"what": o["what"], "spot": spot, "down": -1 if o["what"] == "extra" else 4, "need": 7, "far": 117 - spot, "foot": watch.play.kicker(side) if goal else watch.play.men[side]["P"][0]}, true)
	var kick := GridKick.new(int(o["seed"]), GridKick.order(its, watch.play, float(o["chance"]) if float(o["chance"]) > 0.0 else 0.9), spot)
	kick.play_out()
	kick.go_on(3.0)
	var hit := kick.kicked
	var whistle := kick.over + 1.0
	for line: Dictionary in kick.log:
		print("%6.2f  %s" % [line["time"], line["what"]])
	print("void " if kick.void_ else "", kick.ending())
	var told := {"now": its, "play": kick, "end": kick.ending(), "points": 0, "after": -1, "safety": false, "first": false, "score": its["score"], "clock": its["clock"], "sums": {}}
	var n := 0
	for view: String in o["views"].split(","):
		for at: String in o["at"].split(","):
			var time := float(at) if not at.begins_with("k") else hit + float(at.substr(1))
			watch.view = int(view) if view.is_valid_int() else 0
			watch.now = {"told": told, "film": kick, "its": its, "kind": "replay" if view == "replay" else "play", "at": maxf(time + 1.0 - 1.2, 0.0), "pre": 0.0, "ends": 99.0, "whistle": whistle, "slow": 1.0, "side": 1.0}
			watch._begin()
			watch.set_process(false)
			# The camera and the cloth need a moment to come along.
			for k in 24:
				watch.now["at"] = maxf(time + 1.0 - (23 - k) * 0.05, 0.0)
				watch._show(0.05)
			watch.bug.visible = not view.begins_with("near")
			if view.begins_with("near"):
				var man: Vector3 = kick._man(int(o["man"])).middle
				watch.camera.fov = 32.0
				watch.camera.position = man + Vector3(2.2, 0.7, 3.8).rotated(Vector3.UP, float(view.substr(4)) * PI / 180.0)
				watch.camera.look_at(man + Vector3(0, -0.05, 0))
			for k in 3:
				await process_frame
			root.get_texture().get_image().save_jpg("%s/%02d_%s_%s.jpg" % [o["shots"], n, view, at], 0.88)
			n += 1
	watch.queue_free()
	await process_frame
	quit()
