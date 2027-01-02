extends SceneTree
func _initialize() -> void:
	FieldPlan.make()
	var w := World.make(Sport.BASEBALL, "college" in OS.get_cmdline_user_args())
	var n := 0; var plans := 0; var cost := 0; var most := 0
	var rows := {}
	var hist := {"ff<0.5": 0, "ff<0.9": 0, "rf<0.4": 0, "rf<0.65": 0}
	var least := {}
	for game in w.games.slice(0, 5):
		var sim := BallSim.new(w, game)
		sim.told = true
		while not sim.over:
			var step := sim.step(); n += 1
			var on: Array = step.get("wild_on", step["on"])
			var fielders := {}
			for row: Array in sim.orders[1 - int(step["side"])]:
				if row[1] != "DH": fielders[row[1]] = row[0]
			fielders["P"] = step["arm"]
			if step["kind"] == "": continue
			var plan := PlayPlan.new()
			plan.set_up(step, fielders, step["man"], on, n)
			if step["kind"] == "k": plan.only_pitch("miss", true)
			elif step["kind"] == "bb": plan.only_pitch("ball", true)
			else: plan.in_play()
			plans += 1
			var t := Time.get_ticks_usec()
			if plan.has_method("keep_apart"): plan.call("keep_apart")
			t = Time.get_ticks_usec() - t; cost += t; most = maxi(most, t)
			var keys := plan.men.keys()
			for a in keys.size():
				for b in range(a + 1, keys.size()):
					var one: ManTrack = plan.men[keys[a]]; var two: ManTrack = plan.men[keys[b]]
					if one.legs.is_empty() and two.legs.is_empty(): continue
					var m := INF; var at := 0.0; var x := plan.starts
					while x < plan.ends:
						var d := one.place(x) - two.place(x); d.y = 0
						if d.length() < m: m = d.length(); at = x
						x += 0.033 if d.length() < 4.0 else 0.1
					var runs: bool = keys[a] in ["B","R1","R2","R3"] or keys[b] in ["B","R1","R2","R3"]
					for lim: float in ([0.4, 0.65] if runs else [0.5, 0.9]):
						if m < lim: hist[("rf<" if runs else "ff<") + str(lim)] += 1
					if m < (0.65 if runs else 0.9):
						var k := "%s-%s %s" % [keys[a], keys[b], step["kind"]]
						var r: Array = rows.get_or_add(k, [0, 9.0, 0.0]); r[0] += 1
						if m < r[1]: r[1] = snappedf(m, 0.01); r[2] = snappedf(at, 0.01)
	print("plans ", plans, " ", hist, " keep_apart ms avg %.1f max %.1f" % [cost / 1000.0 / plans, most / 1000.0])
	var list := rows.keys(); list.sort_custom(func(p, q): return rows[p][0] > rows[q][0])
	for k in list.slice(0, 22): print(k, " ", rows[k])
	quit()
