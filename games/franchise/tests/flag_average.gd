extends SceneTree
## What football games come to on average, with and without flags. Start: --script res://tests/flag_average.gd -- <pro|college> [games] [seed]

func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var college := words[0] == "college"
	var many := int(words[1]) if words.size() > 1 else 2000
	var w := World.make(Sport.FOOTBALL, college, "", int(words[2]) if words.size() > 2 else 7)
	w.user = Club.new()
	var clubs: Array = w.clubs.slice(0, 64) if college else w.clubs
	var sums := {}
	var flags := {}
	var by_club := {}
	var began := Time.get_ticks_msec()
	var margin := 0.0
	for number in many:
		var a: Club = clubs[number % clubs.size()]
		var b: Club = clubs[(number + 1 + number / clubs.size() % (clubs.size() - 1)) % clubs.size()]
		var on := GridGame.new(w, {"home": b, "away": a, "day": 0}, true)
		while not on.over:
			var told := on.step()
			_count(sums, "how " + str(told["end"]["how"]), 1)
			if told["first"]: _count(sums, "first downs told", 1)
			var flag: Dictionary = told.get("flag", {})
			if flag.is_empty(): continue
			var row: Array = flags.get_or_add(flag["name"], [0, 0, 0, 0])
			row[["taken", "declined", "offset"].find(flag["ruling"])] += 1
			row[3] += int(flag["moved"])
			if flag["ruling"] == "taken" and told["end"]["how"] in ["run", "caught"] and flag["voids"] and told["end"]["gain"] >= 100 - int(told["now"]["spot"]): _count(sums, "touchdowns called back", 1)
		for k in 2:
			for part in 2: _count(sums, "temper %d" % part, on.flags.temper[k][part] * 0.5)
		margin += absf(on.score[0] - on.score[1])
		for k in 2:
			_count(sums, "points", on.score[k])
			for key: String in on.total[k]: _count(sums, key, on.total[k][key])
			if on.total[k].has("flags"):
				var mine: Array = by_club.get_or_add(on.clubs[k], [0, 0])
				mine[0] += on.total[k]["flags"]
				mine[1] += 1
	print("== %s, %d games, %.2f ms a game. Per game, both teams together" % [words[0], many, float(Time.get_ticks_msec() - began) / many])
	var keys := sums.keys()
	keys.sort()
	for key: String in keys: print("  %-24s %.2f" % [key, float(sums[key]) / many])
	print("  %-24s %.2f" % ["margin", margin / many])
	for name: String in flags:
		print("  FLAG %-30s taken %.2f declined %.2f offset %.2f yards %.1f" % [name, float(flags[name][0]) / many, float(flags[name][1]) / many, float(flags[name][2]) / many, float(flags[name][3]) / maxf(flags[name][0], 1)])
	var each: Array = by_club.values().map(func(row: Array) -> float: return float(row[0]) / row[1])
	each.sort()
	if not each.is_empty(): print("  flags a game: cleanest club %.1f, middle %.1f, worst %.1f" % [each[0], each[each.size() / 2], each[-1]])
	quit()


func _count(sums: Dictionary, what: String, much: float) -> void:
	sums[what] = sums.get(what, 0.0) + much
