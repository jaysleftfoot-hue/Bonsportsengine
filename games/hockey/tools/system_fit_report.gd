extends SceneTree
## Shows how the rosters of a league pack fit the systems in its systems.json (see SystemFit), and what computer
## coaches make of it. The "usual" numbers it prints belong in systems.json, so run it again after changing the fits.
##   godot --headless --path . --script res://tools/system_fit_report.gd -- 3 res://leagues/default
## The number is how many leagues to look at, and the folder is the pack.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var leagues := int(args[0]) if not args.is_empty() else 3
	var pack: String = args[1] if args.size() > 1 else LeagueLoader.DEFAULT_PACK
	var raw := {}
	var picks := {}
	var words := {}
	var chosen: Array[float] = []
	var best: Array[float] = []
	var worst: Array[float] = []
	var styles := {}
	var teams := 0
	var level: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	var strength: Array[float] = []
	var wrong := 0
	var poor := {}
	var known := SystemFit.table()
	for number in leagues:
		var league := LeagueLoader.new().load_pack(pack, number + 1)
		for i in league.teams.size():
			var team := league.teams[i]
			var lineup := team.lineup()
			teams += 1
			var found := SystemFit.roster_fit(team, lineup, true, true)
			for key: String in found:
				raw[key] = float(raw.get(key, 0.0)) + float(found[key])
			var plan := Tactics.plan_for(team, league.teams[(i + 3) % league.teams.size()])
			var fits := SystemFit.roster_fit(team, lineup)
			var even := Vector4.ZERO
			var is_wrong := false
			for topic in SystemFit.TOPICS:
				var key := "%s/%s" % [topic, plan[topic]]
				picks[key] = int(picks.get(key, 0)) + 1
				var kind := 0 if topic in SystemFit.EVEN else (1 if topic == "power_play" else 2)
				var gets: Vector4 = (known["systems"][key]["asks"] as Vector4) * SystemFit.effect(float(fits[key]), kind != 0)
				level[kind] += gets
				if kind == 0:
					even += gets
				var word := SystemFit.word_for(topic, float(fits[key]))
				is_wrong = is_wrong or (kind == 0 and word in ["Poor", "Bad"])
				if word in ["Poor", "Bad"]:
					poor[topic] = int(poor.get(topic, 0)) + 1
			strength.append((even.x + even.y + even.z + even.w) / 4.0)
			wrong += 1 if is_wrong else 0
			chosen.append(SystemFit.plan_fit(team, plan))
			best.append(SystemFit.plan_fit(team, SystemFit.extreme_plan(team, true)))
			worst.append(SystemFit.plan_fit(team, SystemFit.extreme_plan(team, false)))
			var whole := SystemFit.group_word(chosen[-1])
			words[whole] = int(words.get(whole, 0)) + 1
			for unit: Array in lineup["forwards"] + lineup["defense"]:
				for player: Player in unit:
					if player:
						styles[player.style()] = int(styles.get(player.style(), 0)) + 1
	print("Styles of the players who dress: ", styles)
	print("How a usual roster fits each system (\"usual\" in systems.json), and how many coaches pick it:")
	for topic in SystemFit.TOPICS:
		for choice: String in Tactics.OPTIONS[topic]:
			var key := "%s/%s" % [topic, choice]
			print("USUAL %s %.3f   picked by %.0f%%" % [key, float(raw.get(key, 0.0)) / teams, 100.0 * int(picks.get(key, 0)) / teams])
	for group: Array in [["their coach's plan", chosen], ["the plan that suits them best", best], ["the plan that suits them worst", worst]]:
		var values: Array[float] = group[1]
		values.sort()
		print("Fit of %s: lowest %.3f, one in ten below %.3f, middle %.3f, one in ten above %.3f, highest %.3f" % [
			group[0], values[0], values[teams / 10], values[teams / 2], values[teams * 9 / 10], values[-1]])
	print("Coaches' plans by how they fit: ", words)
	print("Teams with a part of the plan at even strength that is a poor or bad fit: %d of %d. By part: %s" % [wrong, teams, poor])
	var middle := 0.0
	var spread := 0.0
	for value in strength:
		middle += value / teams
	for value in strength:
		spread += (value - middle) * (value - middle) / teams
	print("What a team's plan is worth at even strength, in rating points: %.2f on average, differing by %.2f (sd), from %.2f to %.2f" % [middle, sqrt(spread), strength.min(), strength.max()])
	print("What computer coaches get out of it (\"level\" in systems.json):")
	for kind in 3:
		var vector := level[kind] / teams
		print("LEVEL %s [%.2f, %.2f, %.2f, %.2f]" % [SystemFit.KINDS[kind], vector.x, vector.y, vector.z, vector.w])
	quit()
