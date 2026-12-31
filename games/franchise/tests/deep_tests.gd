extends SceneTree
## A season of one edition, then the advanced numbers against what they have to add up to.
## Start: --script res://tests/deep_tests.gd -- baseball_pro

var bad := 0


func check(good: bool, words: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", words])
	bad += int(not good)


func _initialize() -> void:
	var edition: String = OS.get_cmdline_user_args()[0]
	var w := World.make("baseball", edition.ends_with("college"), "", 100)
	var t := Time.get_ticks_msec()
	while w.phase == "season":
		Season.step(w)
	print("%s season in %d ms" % [edition, Time.get_ticks_msec() - t])
	t = Time.get_ticks_msec()
	var deep := DeepStats.make(w)
	var made := Time.get_ticks_msec() - t
	var bats := deep.men("bat", true)
	var arms := deep.men("SP", true) + deep.men("RP", true)
	for man: Man in bats + arms:
		deep.of(man)
	print("  everybody's numbers in %d ms, %d men" % [Time.get_ticks_msec() - t, bats.size() + arms.size()])
	var plus := 0.0
	var pa := 0.0
	var bat_war := 0.0
	var arm_war := 0.0
	var wpa := 0.0
	var re := 0.0
	var fip := 0.0
	var era := 0.0
	var outs := 0.0
	var clutch := 0.0
	var odd := 0
	for man: Man in bats:
		var n := deep.of(man)
		plus += n["wRC+"] * man.raw["pa"]
		pa += man.raw["pa"]
		bat_war += n["WAR"]
		wpa += n["WPA"]
		re += n["RE24"]
		clutch += 0.0 if is_nan(n["Clutch"]) else n["Clutch"]
	for man: Man in arms:
		var n := deep.of(man)
		if n.is_empty():
			continue
		arm_war += n["WAR"]
		wpa += n["WPA"]
		fip += n["FIP"] * man.raw["outs"]
		era += n["ERA"] * man.raw["outs"]
		outs += man.raw["outs"]
	for man: Man in bats + arms:
		for name: String in deep.of(man):
			if not DeepStats.ABOUT.has(name):
				print("no words for ", name)
				odd += 1
			elif is_inf(deep.of(man)[name]):
				odd += 1
	var games := 0
	for club in deep.clubs:
		games += club.results.size()
	check(absf(plus / pa - 100) < 0.5, "wRC+ of everybody is %.2f" % (plus / pa))
	check(absf(fip - era) / outs < 0.01, "FIP %.3f and ERA %.3f of everybody" % [fip / outs, era / outs])
	check(absf(wpa) < games * 0.03, "WPA of everybody adds up to %.2f in %d team games" % [wpa, games])
	check(absf(re) < 5, "RE24 of all hitters adds up to %.2f" % re)
	check(odd == 0, "%d numbers without words or without an end" % odd)
	check((bat_war + arm_war) / games * 4860 > 800 and (bat_war + arm_war) / games * 4860 < 1200, "WAR: hitters %.0f, pitchers %.0f. For a big league season %.0f, in real life 1,000" % [bat_war, arm_war, (bat_war + arm_war) / games * 4860])
	var hit_wpa := 0.0
	for man: Man in bats:
		hit_wpa += deep.of(man)["WPA"]
	check(absf(hit_wpa) / games < 0.02, "Hitters and pitchers share the wins evenly: %.4f a game" % (hit_wpa / games))
	var sums := {}
	for man: Man in bats + arms:
		for key: String in man.raw:
			sums[key] = int(sums.get(key, 0)) + man.raw[key]
	print("  counted: ", sums)
	for row: Array in [["bat", ["WAR", "wRC+", "wOBA", "BABIP", "WPA", "Clutch", "Fielding", "Running"]], ["SP", ["WAR", "FIP", "ERA", "LOB%", "GmSc", "QS%", "WPA"]], ["RP", ["WAR", "FIP", "LI", "SD", "MD", "HLD", "BS", "SV", "WPA"]]]:
		var men := deep.men(row[0])
		print("  %s: %d regulars" % [row[0], men.size()])
		for name: String in row[1]:
			var all: Array = men.map(func(man: Man) -> float: return deep.of(man)[name])
			all.sort()
			print("    %-9s low %s  middle %s  high %s" % [name, DeepStats.write(name, all[0]), DeepStats.write(name, all[all.size() / 2]), DeepStats.write(name, all[-1])])
	# What is good for a pitcher counts as good.
	var ace: Man = deep.men("SP").reduce(func(a: Man, b: Man) -> Man: return a if deep.of(a)["K%"] > deep.of(b)["K%"] else b)
	check(deep.beats(ace, "K%") >= 98 and deep.beats(deep.men("bat").reduce(func(a: Man, b: Man) -> Man: return a if deep.of(a)["K%"] > deep.of(b)["K%"] else b), "K%") <= 2, "Most strikeouts: best for a pitcher, worst for a hitter")
	# Good teams have more WAR.
	var xy := Vector3.ZERO
	var rows: Array = deep.clubs.map(func(club: Club) -> Vector2: return Vector2(deep.team(club)["Hit WAR"] + deep.team(club)["Pitch WAR"], club.results.count(true)))
	var mean := Vector2.ZERO
	for one: Vector2 in rows:
		mean += one / rows.size()
	for one: Vector2 in rows:
		xy += Vector3((one.x - mean.x) * (one.y - mean.y), pow(one.x - mean.x, 2), pow(one.y - mean.y, 2))
	var fits := xy.x / sqrt(xy.y * xy.z)
	check(fits > 0.75, "Team WAR and wins go together: %.2f" % fits)
	# A save from before the counting still works.
	for man: Man in bats + arms:
		for key: String in ["npa", "bf", "hra", "wpa", "re", "li", "calm", "glove", "pos", "lab", "lh", "ltb", "lbb", "da", "ta", "ur", "sfa"]:
			man.raw.erase(key)
	var old := DeepStats.make(w)
	for man: Man in bats + arms:
		old.of(man)
	check(old.part, "A season from before the counting is noticed")
	print("%s: %s" % [edition, "ALL GOOD" if bad == 0 else "%d BAD" % bad])
	quit()
