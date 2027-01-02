extends SceneTree
## For the baseball audit: peak run speed of batters and runners in real plans against their Speed rating, and the time home to first. [college] [secs=60] [seed=5]
var o := {}
func _initialize() -> void:
	for word in OS.get_cmdline_user_args(): o[word.get_slice("=", 0)] = word.get_slice("=", 1)
	seed(int(o.get("seed", "5")))
	var w := World.make(Sport.BASEBALL, o.has("college"))
	Look.make(Sport.BASEBALL, o.has("college"), w.user)
	var game: Dictionary = w.next_game(w.user)
	var watch := BallWatch.make(w, game)
	watch.pace = 0; root.add_child(watch); watch._rng.seed = 5
	while not watch.ready_to_show: await process_frame
	watch.set_process(false)
	var t0 := Time.get_ticks_msec(); var rows := []
	while Time.get_ticks_msec() - t0 < int(o.get("secs", "60")) * 1000:
		if watch.sim.over: watch.sim = BallSim.new(w, game); watch.sim.told = true
		if watch._task >= 0: watch._collect()
		watch._made.clear(); watch._asked = false
		watch._ask()
		if watch._task >= 0: WorkerThreadPool.wait_for_task_completion(watch._task); watch._task = -1
		for row: Dictionary in watch._worked_out["plans"]:
			if row.has("small") or row.has("wild"): continue
			var plan: PlayPlan = row["plan"]
			for key: String in plan.men:
				if not key in ["B", "R1", "R2", "R3"] or plan.who.get(key) == null: continue
				var track: ManTrack = plan.men[key]; var top := 0.0; var began := INF; var half := -1.0
				var t := 0.0
				while t < plan.ends:
					var v := track.place(t + 0.05).distance_to(track.place(t - 0.05)) / 0.1
					if v > 1.0 and began == INF: began = t
					if half < 0 and v > 6.0: half = t - began
					top = maxf(top, v); t += 0.02
				if top > 6.0: rows.append([float(plan.who[key].ratings.get("Speed", 50.0)), top, half])
	rows.sort()
	print("RUNS ", rows.size())
	var mx := 0.0; var my := 0.0
	for r: Array in rows: mx += r[0]; my += r[1]
	mx /= rows.size(); my /= rows.size()
	var sxy := 0.0; var sxx := 0.0; var syy := 0.0
	for r: Array in rows: sxy += (r[0] - mx) * (r[1] - my); sxx += (r[0] - mx) ** 2; syy += (r[1] - my) ** 2
	print("rating mean %.0f speed mean %.2f correlation %.3f m/s per 10 points %.3f" % [mx, my, sxy / sqrt(sxx * syy), sxy / sxx * 10])
	for i in 5:
		var part := rows.slice(rows.size() * i / 5, rows.size() * (i + 1) / 5); var a := 0.0; var b := 0.0; var c := 0.0
		for r: Array in part: a += r[0]; b += r[1]; c += r[2]
		print("fifth %d rating %.0f top %.2f m/s, 1 to 6 m/s in %.2f s" % [i + 1, a / part.size(), b / part.size(), c / part.size()])
	print("DONE"); quit()
