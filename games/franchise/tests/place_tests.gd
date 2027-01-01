extends SceneTree
## Second positions in baseball: godot --headless --path . --script res://tests/place_tests.gd -- baseball_pro
var bad := 0


func check(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok " if good else "BAD", what])
	bad += int(not good)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var edition: String = OS.get_cmdline_user_args()[0]
	var w := World.make(edition.get_slice("_", 0), edition.ends_with("college"), "", 77)
	var share := {}
	for place: String in Ballplayer.SHAPE:
		var men := w.everybody().filter(func(man: Man) -> bool: return man.place == place)
		share[place] = men.filter(func(man: Man) -> bool: return man.also != "").size() / maxf(men.size(), 1.0)
		var two := men.filter(func(man: Man) -> bool: return "," in man.also).size() / maxf(men.size(), 1.0)
		var where := {}
		for man: Man in men:
			for one in man.also.split(", ", false):
				where[one] = int(where.get(one, 0)) + 1
		print("        %-3s %4d men, %2d%% play somewhere else, %2d%% two places  %s" % [place, men.size(), roundi(share[place] * 100), roundi(two * 100), where])
	var others: Array = share.keys().filter(func(place: String) -> bool: return not place in ["SS", "CF"]).map(func(place: String) -> float: return share[place])
	check(minf(share["SS"], share["CF"]) > float(others.max()) + 0.15, "Shortstops and center fielders have them most often")
	check(share["SP"] == 0.0 and share["RP"] == 0.0, "Pitchers only pitch")
	check(not w.everybody().any(func(man: Man) -> bool: return man.hand == "L" and (man.plays("2B") or man.plays("SS") or man.plays("3B")) and not man.place in ["2B", "SS", "3B"]), "No left-handed infielders by a second position")
	check(not w.everybody().any(func(man: Man) -> bool: return man.place in man.also.split(", ")), "Nobody has his own position twice")
	var steps := [0, 0, 0, 0]
	for club in w.clubs:
		var men := {}
		for row: Array in club.lineup():
			men[row[0]] = true
			steps[Ballplayer.away(row[0], row[1]) + 1] += 1
		if men.size() != 9:
			check(false, "%s has %d men in the order" % [club.full(), men.size()])
	print("        in the batting orders: %d at their own, %d at a second, %d near it, %d anywhere" % steps)
	check(steps[1] > 0 and steps[2] + steps[3] < w.clubs.size(), "Second positions are used, and hardly anybody plays where he can't")
	var drop := 0.0
	var many := 0
	for man in w.everybody():
		for place in man.also.split(", ", false):
			drop += man.overall - Ballplayer.overall_at(man, place)
			many += 1
	print("        a second position costs %.1f points on average" % (drop / many))
	check(drop / many < 6.0, "Only a little is lost there")
	# The same club in the same games, with its second baseman at his own and at a second position.
	var man: Man = w.user.men.filter(func(one: Man) -> bool: return one.place == "SS")[0]
	man.also = "2B"
	check(Ballplayer.away(man, "2B") == 0 and Ballplayer.away(man, "LF") == 2 and Ballplayer.away(man, "SS") == -1 and Ballplayer.away(man, "DH") == -1, "How far he is from home")
	check(Ballplayer.overall_at(man, "2B") > Ballplayer.overall_at(man, "1B"), "Better where he has played before")
	var path := "user://place_test.bon"
	Keeper.save(w, path)
	var again := Keeper.load(path)
	var same := {}
	for one in w.everybody():
		same[one.id] = one.also
	check(not again.everybody().any(func(one: Man) -> bool: return same[one.id] != one.also), "Saved and loaded")
	for one in w.everybody():
		one.also = ""
	Keeper.save(w, path)
	again = Keeper.load(path)
	check(again.everybody().any(func(one: Man) -> bool: return one.also != ""), "An old save gets them when it's opened")
	DirAccess.remove_absolute(path)
	var file := "user://place_test.csv"
	Mods.export(w, file)
	check("also_plays" in FileAccess.get_file_as_string(file).get_slice("\n", 0), "In roster files")
	DirAccess.remove_absolute(file)
	check(Ballplayer.read_places("ss/2b; QB", "SS") == "2B", "Reads what people write")
	print("PLACES %s: %s" % [edition, "ALL GOOD" if bad == 0 else "%d BAD" % bad])
	quit(mini(bad, 1))
