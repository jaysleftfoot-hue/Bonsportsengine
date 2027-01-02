extends SceneTree
# Where the glove is round the moment a man who tags takes the ball.
func _initialize() -> void:
	seed(5)
	var w := World.make(Sport.BASEBALL, false)
	Look.make(Sport.BASEBALL, false, w.user)
	var game: Dictionary = w.next_game(w.user)
	var watch := BallWatch.make(w, game)
	watch.pace = 0; root.add_child(watch); watch._rng.seed = 5
	while not watch.ready_to_show: await process_frame
	watch.set_process(false)
	var t0 := Time.get_ticks_msec(); var n := 0
	while Time.get_ticks_msec() - t0 < 45000 and n < 16:
		if watch.sim.over: watch.sim = BallSim.new(w, game); watch.sim.told = true
		if watch._task >= 0: watch._collect()
		watch._made.clear(); watch._asked = false; watch._ask()
		if watch._task >= 0: WorkerThreadPool.wait_for_task_completion(watch._task); watch._task = -1
		var made: Dictionary = watch._worked_out
		for row: Dictionary in made["plans"]:
			if row.has("small") or row.has("wild"): continue
			var plan: PlayPlan = row["plan"]
			for key: String in plan.men:
				for act: Dictionary in plan.men[key].acts:
					if act["move"] != "tag": continue
					n += 1
					watch._begin({"plan": plan, "step": made["step"], "count": [0, 0], "to": plan.ends, "from": 0.3, "shots": [[-INF, "high"]], "rate": 1.0})
					var lines := []
					while watch._clock < float(act["at"]) + 0.06:
						watch._clock += 1.0 / 60; watch._show(1.0 / 60)
						var tau := watch._clock - float(act["at"])
						if tau > -0.30:
							var a: BallActor = watch._actors[plan.who[key]]; var inv := a.global_transform.affine_inverse(); var m := a.mover
							lines.append("   %.2f off %.2f pocket %s ball %s glove %.2f push %s from %s trunk %s pelvis %s" % [tau, a.held("glove").distance_to(act["glove"]), (inv * a.held("glove")).snappedf(0.01), (inv * (act["glove"] as Vector3)).snappedf(0.01), m.glove, m._pushes[0].snappedf(0.01), (inv.basis * m.glove_from).snappedf(0.01), BodyPose.read(m.pose, BodyPose.TRUNK).snappedf(0.01), BodyPose.read(m.pose, BodyPose.PELVIS).snappedf(0.01)])
					print("== ", key, " ", act.get("as", ""), " style ", act.get("style", ""), " size ", watch._actors[plan.who[key]].mover.girth)
					for i in range(0, lines.size(), 3): print(lines[i])
	quit()
