extends SceneTree
## Every play with contact, frame by frame: do gloves get to the ball and to the runner, do feet get to the bag, does anybody go through anybody.
const CAPS := [["pelvis", "chest", 0.125], ["thigh_L", "shin_L", 0.07], ["thigh_R", "shin_R", 0.07], ["shin_L", "foot_L", 0.048], ["shin_R", "foot_R", 0.048], ["foot_L", "toe_L", 0.04], ["foot_R", "toe_R", 0.04], ["upper_arm_L", "forearm_L", 0.045], ["upper_arm_R", "forearm_R", 0.045], ["forearm_L", "hand_L", 0.035], ["forearm_R", "hand_R", 0.035], ["head", "head", 0.10]]
var o := {}
var sheet: Image
var shot := 0
func caps(a: BallActor) -> Array:
	var made := []
	var m := a.mover; var g := a.figure.skeleton.global_transform
	for c: Array in CAPS:
		var p: Vector3 = g * m._at[m._bone[c[0]]]; var q: Vector3 = g * m._at[m._bone[c[1]]]
		if c[0] == "head": p += Vector3(0, 0.02, 0); q += Vector3(0, 0.14, 0)
		made.append([p, q, c[2], c[0]])
	return made
func gap(p: Vector3, cs: Array) -> Array:
	var least := 9.0; var part := ""
	for c: Array in cs:
		var d := Geometry3D.get_closest_point_to_segment(p, c[0], c[1]).distance_to(p) - float(c[2])
		if d < least: least = d; part = c[3]
	return [least, part]
func med(l: Array) -> String:
	if l.is_empty(): return "none"
	l.sort(); return "n %d median %.1f p90 %.1f max %.1f" % [l.size(), l[l.size() / 2], l[int(l.size() * 0.9)], l[-1]]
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
	var t0 := Time.get_ticks_msec()
	var kinds := (o.get("kinds", "steal,dp,fly,2b,3b,1b,go,err,move,bad_bunt") as String).split(",")
	var tags := []; var tag_words := []; var through := []; var words := []; var bags := []; var covers := []; var cover_words := []; var reach := {}; var count := {}
	var n := 0; var each := int(o.get("each", "6"))
	while Time.get_ticks_msec() - t0 < int(o.get("secs", "85")) * 1000 and n < int(o.get("plays", "999")):
		if watch.sim.over:
			watch.sim = BallSim.new(w, game); watch.sim.told = true
		if watch._task >= 0: watch._collect()
		watch._made.clear(); watch._asked = false
		watch._ask()
		if watch._task >= 0:
			WorkerThreadPool.wait_for_task_completion(watch._task); watch._task = -1
		var made: Dictionary = watch._worked_out
		for row: Dictionary in made["plans"]:
			if row.has("small") or row.has("wild"): continue
			var plan: PlayPlan = row["plan"]
			var kind: String = "steal" if row.has("steal") else made["step"]["kind"]
			if not kind in kinds or int(count.get(kind, 0)) >= int(o.get("lim", str(each))): continue
			if kind == "k" or kind == "bb": continue
			count[kind] = int(count.get(kind, 0)) + 1
			n += 1
			if o.has("words"): print("== %d %s ends %.2f moment %.2f " % [n, kind, plan.ends, plan.moment], plan.men.keys().map(func(k: String) -> String: return k + str(plan.men[k].acts.map(func(a: Dictionary) -> String: return "%s %.2f" % [a["move"], a["at"]])) if not plan.men[k].acts.is_empty() else ""))
			watch._begin({"plan": plan, "step": made["step"], "count": [0, 0], "to": plan.ends, "from": 0.3, "shots": [[-INF, "high"]], "rate": 1.0})
			var least := {}; var worst := {}; var foot := {}; var on_bag := {}; var came := {}
			while watch._clock < plan.ends:
				watch._clock += 1.0 / 60; watch._show(1.0 / 60)
				if o.has("pics"):
					var want: Array = []
					for key: String in plan.men:
						for act: Dictionary in plan.men[key].acts:
							if act["move"] == o["pics"]: want.append([key, act])
					if want.is_empty(): break
					var pair: Array = want[0]
					for i in 6:
						var tau: float = float(o.get("a", "-0.4")) + i * float(o.get("step", "0.18"))
						if absf(watch._clock - float(pair[1]["at"]) - tau) < 0.0084:
							var a: BallActor = watch._actors[plan.who[pair[0]]]
							var at: Vector3 = a.position + Vector3(0, 0.8, 0)
							if pair[1].has("glove"): at = at.lerp(pair[1]["glove"], 0.4); at.y = 0.8
							var way := Vector3(sin(float(o.get("side", "0.6"))), 0.32, cos(float(o.get("side", "0.6"))))
							watch.camera.fov = 30; watch.camera.look_at_from_position(at + way * float(o.get("far", "6")), at)
							await process_frame; await process_frame; await process_frame
							var img := root.get_texture().get_image(); img.convert(Image.FORMAT_RGB8)
							var wide := img.get_width(); var high := img.get_height()
							img = img.get_region(Rect2i(wide / 2 - high / 2, 0, high, high)); img.resize(480, 480)
							if sheet == null: sheet = Image.create(480 * 6, 480 * each, false, Image.FORMAT_RGB8)
							sheet.blit_rect(img, Rect2i(0, 0, 480, 480), Vector2i(i * 480, shot * 480))
							if i == 5: shot += 1; sheet.save_png(o["out"])
					if shot >= each: print("pictures done"); quit(); return
					continue
				var t := watch._clock
				var shapes := {}
				for key: String in plan.men:
					if key.begins_with("U"): continue
					var tr: ManTrack = plan.men[key]
					if tr.gone <= t: continue
					var a: BallActor = watch._actors[plan.who[key]]
					for act: Dictionary in tr.acts:
						var tau: float = t - float(act["at"])
						var id := key + str(act["at"])
						if act.has("glove") and absf(tau) < 0.0084:
							if o.has("why") and act["move"] in ["ground", "catch", "tag", "stretch", "dive"]:
								var inv := a.global_transform.affine_inverse()
								if act["move"] == "dive": print("      place ", tr.place(t), " him ", a.position, " spot ", act["glove"], " leg ", tr.legs[-1])
								print("   %s %s %s pocket %s ball %s (his frame) speed %.1f runs %.2f yaw off %.2f glove %.2f slip %s size %.2f late %.2f" % [kind, key, act["move"], (inv * a.held("glove")).snappedf(0.01), (inv * (act["glove"] as Vector3)).snappedf(0.01), tr.pace(t).length(), a.mover.runs, angle_difference(a.yaw, atan2(act["glove"].x - a.position.x, act["glove"].z - a.position.z)), a.mover.glove, a._slip.snappedf(0.01), a.global_transform.basis.y.length(), tau])
							came[id] = [a.held("glove").distance_to(act["glove"]) * 100, act["move"], key]
						if act["move"] == "tag" and tau > 0.0 and tau < 0.8:
							for r: String in ["B", "R1", "R2", "R3"]:
								if not plan.men.has(r) or (plan.men[r] as ManTrack).gone <= t: continue
								var ra: BallActor = watch._actors[plan.who[r]]
								if ra.position.distance_to(a.position) > 4.0: continue
								var g := gap(a.held("glove"), caps(ra))
								if g[0] < least.get(id, [9.0])[0]: least[id] = [g[0], g[1], tau, r, kind]
						if act["move"] == "slide" and tau > -0.3 and tau < 0.5:
							for f: String in ["toe_L", "toe_R", "foot_L", "foot_R", "hand_L", "hand_R"]:
								var p: Vector3 = a.figure.skeleton.global_transform * a.mover._at[a.mover._bone[f]]
								for b in range(1, 5):
									var d := PlayPlan.flat(p - PlayPlan.BASES[b]).length() - 0.19
									if d < foot.get(id, 9.0): foot[id] = d
						if act["move"] in ["stretch", "catch"] and absf(tau) < 0.0084:
							var b := 0
							for i in range(1, 5):
								if a.position.distance_to(PlayPlan.BASES[i]) < 2.0: b = i
							if b > 0:
								var d := 9.0
								for f: String in ["toe_L", "toe_R", "foot_L", "foot_R", "hand_L", "hand_R"]:
									d = minf(d, PlayPlan.flat(a.figure.skeleton.global_transform * a.mover._at[a.mover._bone[f]] - PlayPlan.BASES[b]).length() - 0.19)
								on_bag[id] = [maxf(d, 0.0) * 100, "%s %s base %d %s" % [kind, key, b, act["move"]]]
				for r: String in ["B", "R1", "R2", "R3"]:
					if not plan.men.has(r) or (plan.men[r] as ManTrack).gone <= t: continue
					var ra: BallActor = watch._actors[plan.who[r]]
					for key: String in plan.men:
						if key in ["B", "R1", "R2", "R3"] or key.begins_with("U") or (plan.men[key] as ManTrack).gone <= t: continue
						var a: BallActor = watch._actors[plan.who[key]]
						if ra.position.distance_to(a.position) > 2.4: continue
						if not shapes.has(r): shapes[r] = caps(ra)
						if not shapes.has(key): shapes[key] = caps(a)
						for c: Array in shapes[r]:
							for d: Array in shapes[key]:
								var pts := Geometry3D.get_closest_points_between_segments(c[0], c[1], d[0], d[1])
								var deep: float = float(c[2]) + float(d[2]) - pts[0].distance_to(pts[1])
								if deep > worst.get(r + key, [0.0])[0]: worst[r + key] = [deep, "%s %d %s %s-%s %s t%.2f %s" % [kind, n, r, c[3], key, d[3], t, "tag" if (plan.men[key] as ManTrack).acts.any(func(x: Dictionary) -> bool: return x["move"] == "tag") else ""]]
			for id: String in least: tags.append(maxf(least[id][0], 0.0) * 100); tag_words.append("%.0f %s %s t%.2f %s" % [least[id][0] * 100, least[id][3], least[id][1], least[id][2], least[id][4]])
			for id: String in worst: through.append(worst[id][0] * 100); words.append(worst[id])
			for id: String in foot: bags.append(maxf(foot[id], 0) * 100)
			for id: String in on_bag: covers.append(on_bag[id][0]); cover_words.append(on_bag[id])
			for id: String in came: (reach.get_or_add(came[id][1], []) as Array).append(came[id][0])
	print("plays ", n, " ", count)
	print("TAG glove to runner cm: ", med(tags), " touched (under 3 cm) ", tags.filter(func(x: float) -> bool: return x < 3.0).size()); print("   ", tag_words)
	print("SLIDE foot to bag cm: ", med(bags))
	print("COVER foot to bag cm at the catch: ", med(covers), " on it ", covers.filter(func(x: float) -> bool: return x < 3.0).size())
	cover_words.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0]); print("   ", cover_words.slice(0, 8))
	print("THROUGH runner in fielder cm, plays with any: ", med(through), " over 5 cm ", through.filter(func(x: float) -> bool: return x > 5.0).size())
	words.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
	for x: Array in words.slice(0, 8): print("   %.1f %s" % [x[0] * 100, x[1]])
	for m: String in reach: print("GLOVE to ball cm ", m, ": ", med(reach[m]))
	quit()
