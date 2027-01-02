extends SceneTree
## For the baseball audit: plays real plays without a window and writes every man's bones at 60 a second to a file of floats, and tells about the ball.
## out=<bin> [seed=5] [college] [secs=60] [kinds=] [small] (also pitches that only count)
const B := ["pelvis","spine","chest","neck","head","upper_arm_L","forearm_L","hand_L","middle_1_L","upper_arm_R","forearm_R","hand_R","middle_1_R","thigh_L","shin_L","foot_L","toe_L","thigh_R","shin_R","foot_R","toe_R"]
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
	var f := FileAccess.open(o["out"], FileAccess.WRITE)
	var t0 := Time.get_ticks_msec(); var n := 0; var plays := 0
	var kinds := (o.get("kinds", "") as String).split(",", false)
	while Time.get_ticks_msec() - t0 < int(o.get("secs", "60")) * 1000:
		if watch.sim.over: watch.sim = BallSim.new(w, game); watch.sim.told = true
		if watch._task >= 0: watch._collect()
		watch._made.clear(); watch._asked = false
		watch._ask()
		if watch._task >= 0: WorkerThreadPool.wait_for_task_completion(watch._task); watch._task = -1
		var got: Dictionary = watch._worked_out
		for row: Dictionary in got["plans"]:
			var plan: PlayPlan = row["plan"]
			if row.has("small") and not o.has("small"): continue
			var kind: String = "steal" if row.has("steal") else ("wild" if row.has("wild") else ("small" if row.has("small") else str(got["step"]["kind"])))
			if not kinds.is_empty() and not kind in kinds: continue
			plays += 1; n += 200
			watch._begin({"plan": plan, "step": got["step"], "count": [0, 0], "to": plan.ends, "from": plan.starts, "shots": [[-INF, "high"]], "rate": 1.0})
			print("PLAY %d %s frames %d starts %.2f ends %.2f" % [plays, kind, n, plan.starts, plan.ends])
			var ball_was := Vector3.INF; var by_was := ""; var ids := {}
			for key: String in plan.men: ids[key] = (watch._umpires[int(key[1])] if key.begins_with("U") else watch._actors[plan.who[key]]).get_instance_id() % 16000000
			print("MEN ", n, " ", JSON.stringify(ids))
			for key: String in plan.men:
				for act: Dictionary in plan.men[key].acts: print("ACT %d %s %s %s %.3f f %d" % [plays, kind, key, act.get("as", act["move"]), act["at"], n + roundi((float(act["at"]) - plan.starts) * 60)])
			while watch._clock < plan.ends:
				watch._clock += 1.0 / 60; watch._show(1.0 / 60); n += 1
				var r: Dictionary = plan.ball_at(watch._clock)
				var by: String = (str(r["by"]) + "/" + str(r["how"])) if r.has("by") else ""
				if ball_was.is_finite():
					var step := watch._ball.position.distance_to(ball_was)
					if by != by_was: print("BALL %s %s>%s moved %.1f cm clock %.2f play %d" % [kind, by_was, by, step * 100, watch._clock, plays])
					elif by != "" and step > 0.55: print("LEAP in hand %s %.1f cm clock %.2f play %d" % [by, step * 100, watch._clock, plays])
				ball_was = watch._ball.position; by_was = by
				for key: String in plan.men:
					var a: BallActor = watch._umpires[int(key[1])] if key.begins_with("U") else watch._actors[plan.who[key]]
					if not key.begins_with("U") and (plan.men[key] as ManTrack).gone <= watch._clock: continue
					var out := PackedFloat32Array([n, a.get_instance_id() % 16000000])
					var g := a.figure.skeleton.global_transform
					for b: String in B:
						var p: Vector3 = g * a.figure.skeleton.get_bone_global_pose(a.mover._bone[b]).origin
						out.append_array([p.x, p.y - BallFlight.high(a.position), p.z])
					f.store_buffer(out.to_byte_array())
	f.close()
	print("DONE plays ", plays, " frames ", n)
	quit()
