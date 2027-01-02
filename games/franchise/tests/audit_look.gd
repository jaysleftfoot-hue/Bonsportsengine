extends SceneTree
## For the baseball audit: moments of REAL plays from close by and several sides, one sheet per moment.
## out=<prefix> which=<moves, comma> [kinds=] [times=-0.4,-0.2,0,0.2] [views=30,120] (degrees from where he faces) [far=4] [high=0.35] [at=0.9]
## [bone=hand_L] to look at one bone, [lim=4] sheets, [skip=0], [seed=5] [college] [man=B clocks=1,2,3] for moments without a move
## [who=C] only this man, [size=420] [fov=30] [world] views from the world's sides instead of his, [secs=100] [rows=]
var o := {}
func _initialize() -> void:
	for word in OS.get_cmdline_user_args(): o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	var size := int(o.get("size", "420"))
	root.size = Vector2i(size, size)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.msaa_3d = Viewport.MSAA_4X
	root.mesh_lod_threshold = 1.0
	seed(int(o.get("seed", "5")))
	var w := World.make(Sport.BASEBALL, o.has("college"))
	Look.make(Sport.BASEBALL, o.has("college"), w.user)
	var game: Dictionary = w.next_game(w.user)
	var watch := BallWatch.make(w, game)
	watch.pace = 0; root.add_child(watch); watch._rng.seed = 5
	while not watch.ready_to_show: await process_frame
	watch.set_process(false)
	watch.bug.visible = false
	root.size = Vector2i(size, size)
	var t0 := Time.get_ticks_msec()
	var times: Array = Array((o.get("clocks", o.get("times", "-0.4,-0.2,0,0.2,0.4")) as String).split(",")).map(func(x: String) -> float: return float(x))
	var views: Array = Array((o.get("views", "30,120") as String).split(",")).map(func(x: String) -> float: return deg_to_rad(float(x)))
	var which := (o.get("which", "") as String).split(",")
	var kinds := (o.get("kinds", "") as String).split(",", false)
	var lim := int(o.get("lim", "4")); var skip := int(o.get("skip", "0")); var made := 0; var n := 0
	while made < lim and Time.get_ticks_msec() - t0 < int(o.get("secs", "150")) * 1000:
		if watch.sim.over:
			watch.sim = BallSim.new(w, game); watch.sim.told = true
		if watch._task >= 0: watch._collect()
		watch._made.clear(); watch._asked = false
		watch._ask()
		if watch._task >= 0:
			WorkerThreadPool.wait_for_task_completion(watch._task); watch._task = -1
		var got: Dictionary = watch._worked_out
		for row: Dictionary in got["plans"]:
			if made >= lim: break
			var plan: PlayPlan = row["plan"]
			var kind: String = "steal" if row.has("steal") else ("wild" if row.has("wild") else ("small" if row.has("small") else str(got["step"]["kind"])))
			n += 1
			if not kinds.is_empty() and not kind in kinds: continue
			# The moments.
			var wants: Array = []
			if o.has("man"):
				for key: String in (o["man"] as String).split(","):
					if plan.men.has(key) or key.begins_with("U"): wants.append([key, 0.0, "clock"])
			else:
				for key: String in plan.men:
					if o.has("who") and not key in (o["who"] as String).split(","): continue
					for act: Dictionary in plan.men[key].acts:
						if act["move"] in which or act.get("as", "-") in which:
							if which[0] == "swing" and o.has("does") and plan.does != o["does"]: continue
							wants.append([key, float(act["at"]), str(act.get("as", act["move"]))])
			if wants.is_empty(): continue
			if skip > 0: skip -= 1; continue
			wants = wants.slice(0, int(o.get("per", "1")))
			for want: Array in wants:
				if made >= lim: break
				var key: String = want[0]
				watch._begin({"plan": plan, "step": got["step"], "count": [0, 1], "to": plan.ends, "from": plan.starts, "shots": [[-INF, "high"]], "rate": 1.0})
				var sheet := Image.create(size * times.size(), size * views.size(), false, Image.FORMAT_RGB8)
				var k := 0
				var label := ""
				while k < times.size() and watch._clock < plan.ends + 1.5:
					var at_time: float = want[1] + times[k]
					if watch._clock + 0.5 / 60 < at_time:
						watch._clock += 1.0 / 60; watch._show(1.0 / 60)
						continue
					var a: BallActor = watch._umpires[int(key[1])] if key.begins_with("U") else watch._actors[plan.who[key]]
					if label == "":
						var m: Man = a.man if "man" in a else null
						label = "%s play %d %s %s at %.2f (moment %.2f ends %.2f)" % [kind, n, key, want[2], want[1], plan.moment, plan.ends]
					for v in views.size():
						var middle := a.position + Vector3(0, float(o.get("at", "0.9")), 0)
						if o.has("bone"):
							middle = a.figure.skeleton.global_transform * a.mover._at[a.mover._bone[o["bone"]]]
						elif o.has("hips"):
							middle = a.figure.skeleton.global_transform * a.mover._at[a.mover._bone["pelvis"]]
							middle.y = maxf(middle.y, 0.45)
						var turn: float = views[v] + (0.0 if o.has("world") else a.rotation.y)
						var way := Vector3(sin(turn), float(o.get("high", "0.30")), cos(turn)).normalized()
						var from := middle + way * float(o.get("far", "5"))
						from.y = maxf(from.y, 0.25 + BallFlight.high(from))
						watch.camera.fov = float(o.get("fov", "30"))
						watch.camera.look_at_from_position(from, middle)
						(watch.camera.attributes as CameraAttributesPractical).dof_blur_far_enabled = false
						for i in 3: await process_frame
						var img := root.get_texture().get_image(); img.convert(Image.FORMAT_RGB8)
						if img.get_width() != size or img.get_height() != size: img.resize(size, size)
						sheet.blit_rect(img, Rect2i(0, 0, size, size), Vector2i(k * size, v * size))
					k += 1
				var path := "%s%02d.jpg" % [o["out"], made]
				sheet.save_jpg(path, 0.9)
				print("SHEET ", path.get_file(), " ", label, " times ", times)
				made += 1
	print("DONE made ", made, " plays ", n)
	quit()
