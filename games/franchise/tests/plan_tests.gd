extends SceneTree
## Plays games in the engine and checks that every play that is made up for them ends the way the engine says.
func _initialize() -> void:
	FieldPlan.make()
	var w := World.make(Sport.BASEBALL, false)
	var kinds := {}
	var slow := 0
	var wrong := 0
	var began := Time.get_ticks_msec()
	var n := 0
	var fastest := 0.0
	for game in w.games.slice(0, 14):
		var sim := BallSim.new(w, game)
		sim.told = true
		while not sim.over:
			var step := sim.step()
			if step.get("change") != null and n < 0: pass
			n += 1
			var on: Array = step.get("wild_on", step["on"])
			var fielders := {}
			for row: Array in sim.orders[1 - int(step["side"])]:
				if row[1] != "DH": fielders[row[1]] = row[0]
			fielders["P"] = step["arm"]
			if step["kind"] in ["k", "bb", ""]:
				continue
			var plan := PlayPlan.new()
			var t := Time.get_ticks_usec()
			plan.set_up(step, fielders, step["man"], on, n)
			plan.in_play()
			t = Time.get_ticks_usec() - t
			slow = maxi(slow, t)
			var row: Dictionary = kinds.get_or_add(step["kind"], {"n": 0, "ms": 0.0, "tries": 0, "gave up": 0, "long": 0.0, "by": {}})
			row["n"] += 1; row["ms"] += t / 1000.0; row["tries"] += plan.tries; row["long"] += plan.ends
			if plan.tries >= 260: row["gave up"] += 1
			for k in plan.ball.size() - 1:
				if plan.ball[k + 1]["at"] < plan.ball[k]["at"] - 0.001:
					wrong += 1
					if wrong < 9: print("ball goes back in time: ", step["kind"], plan.ball.map(func(b: Dictionary) -> String: return "%.2f %s" % [b["at"], b.get("by", "flies")]))
					break
			if n % 3 == 0:
				# Nobody is anywhere faster than he can run.
				plan.keep_apart()
				for key: String in plan.men:
					var track: ManTrack = plan.men[key]
					var time := plan.starts
					var was := track.place(time)
					while time < plan.ends:
						time += 1.0 / 60.0
						var now := track.place(time)
						var fast := now.distance_to(was) * 60.0
						was = now
						if track._leg_at(time).has("hop"):
							continue
						fastest = maxf(fastest, fast)
						if fast > 12.0:
							wrong += 1
							if wrong < 9: print("%s goes %.0f m/s at %.2f: %s" % [key, fast, time, step["kind"]])
							break
	print("Fastest %.1f m/s" % fastest)
	for kind: String in kinds:
		var r: Dictionary = kinds[kind]
		print("%-9s %4d plays  %5.1f ms  %5.1f tries  %d gave up  %.1f s long" % [kind, r["n"], r["ms"] / r["n"], float(r["tries"]) / r["n"], r["gave up"], r["long"] / r["n"]])
	print("PLAN TESTS slowest %.0f ms, %d wrong, %.1f s" % [slow / 1000.0, wrong, (Time.get_ticks_msec() - began) / 1000.0])
	quit()
