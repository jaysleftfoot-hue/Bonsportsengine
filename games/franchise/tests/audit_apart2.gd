extends SceneTree
# For runners too near to a fielder after keep_apart: what the plan did about it.
func _initialize() -> void:
	FieldPlan.make()
	seed(7)
	var w := World.make(Sport.BASEBALL, "college" in OS.get_cmdline_user_args())
	var n := 0; var plans := 0; var shown := 0; var bad := 0; var cost := 0; var hist := [0,0,0,0,0]; var near := 0
	for game in w.games.slice(0, 6):
		var sim := BallSim.new(w, game)
		sim.told = true
		while not sim.over:
			var step := sim.step(); n += 1
			var on: Array = step.get("wild_on", step["on"])
			var fielders := {}
			for row: Array in sim.orders[1 - int(step["side"])]:
				if row[1] != "DH": fielders[row[1]] = row[0]
			fielders["P"] = step["arm"]
			if step["kind"] in ["", "k", "bb"]: continue
			var plan := PlayPlan.new()
			plan.set_up(step, fielders, step["man"], on, n)
			plan.in_play()
			plans += 1
			var before := {}
			for key: String in plan.men: before[key] = plan.men[key].asides.size()
			var t := Time.get_ticks_usec(); plan.keep_apart(); cost += Time.get_ticks_usec() - t
			for a: String in ["B","R1","R2","R3"]:
				if not plan.men.has(a): continue
				for b: String in plan.men:
					if b in ["B","R1","R2","R3"] or b.begins_with("U"): continue
					var one: ManTrack = plan.men[a]; var two: ManTrack = plan.men[b]
					var m := INF; var at := 0.0; var x := plan.starts
					while x < plan.ends and x < one.gone and x < two.gone:
						var d := one.place(x) - two.place(x); d.y = 0
						if d.length() < m: m = d.length(); at = x
						x += 0.033
					if m < 0.45:
						bad += 1
						if shown < 14:
							shown += 1
							print("== %s %s-%s %.2f at %.2f ends %.2f moment %.2f busy %d %d pace %s %s" % [step["kind"], a, b, m, at, plan.ends, plan.moment, plan._busy(a, at), plan._busy(b, at), one.pace(at).snappedf(0.1), two.pace(at).snappedf(0.1)])
							for k: String in [a, b]: print("    ", k, " acts ", plan.men[k].acts.map(func(c): return "%s %.2f" % [c["move"], c["at"]]), " at ", plan.men[k].place(at).snappedf(0.01), " asides before ", before[k], " ", plan.men[k].asides.map(func(r): return [snappedf(r[0],.01), snappedf(r[1],.01), snappedf(r[2],.01), snappedf(r[3],.01), (r[4] as Vector3).snappedf(0.01)]))
	print("plans ", plans, " under 0.45: ", bad, " keep_apart ms ", cost / 1000.0 / plans)
	quit()
