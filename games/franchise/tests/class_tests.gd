extends SceneTree
## A draft class goes from college to the pros and comes out as the same players.
## Start: --script res://tests/class_tests.gd -- <sport>

var bad := 0


func check(good: bool, words: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", words])
	bad += int(not good)


func line(men: Array, value: Callable) -> String:
	var out: Array[String] = []
	for at in 5:
		var part := men.slice(at * men.size() / 5, (at + 1) * men.size() / 5)
		out.append("%.1f" % (part.reduce(func(sum: float, man: Man) -> float: return sum + value.call(man), 0.0) / part.size()))
	return " ".join(out)


func _initialize() -> void:
	var sport := OS.get_cmdline_user_args()[0]
	var w := World.make(sport, true, "", 77)
	while w.phase in ["season", "playoffs"]:
		Season.step(w)
	Season.next(w)
	var path := DraftClass.write(w, w.left, true)
	check(path != "" and w.left.size() == DraftClass.MANY[sport], "%d players written to %s" % [w.left.size(), path])
	check(not "ceiling" in FileAccess.get_file_as_string(path), "The file doesn't tell how good they can get")
	var saved := "user://franchises/class_test.bon"
	check(Keeper.save(w, saved) and Keeper.load(saved).left.size() == w.left.size(), "The class stays in the saved franchise")
	DirAccess.remove_absolute(saved)
	var pro := World.make(sport, false, "", 78)
	var overall := func(man: Man) -> float: return man.overall
	var ceiling := func(man: Man) -> float: return man.ceiling
	print("        made up:  overall %s   ceiling %s" % [line(pro.prospects, overall), line(pro.prospects, ceiling)])
	var file: Dictionary = DraftClass.list(sport).filter(func(one: Dictionary) -> bool: return one["path"] == path)[0]
	print("        " + DraftClass.bring(pro, file))
	print("        imported: overall %s   ceiling %s" % [line(pro.prospects.slice(0, 230), overall), line(pro.prospects.slice(0, 230), ceiling)])
	var names := {}
	for row: Dictionary in w.left:
		var key := "%s %s %s" % [row["first"], row["last"], row["position"]]
		# Two players can have the same name.
		if names.has(key):
			print("        twice: %s, %s and %s" % [key, names[key], row["school"]])
		names[key] = names.get(key, []) + [row["school"]]
	check(pro.prospects.size() >= w.left.size(), "A class of %d, the last ones made up" % pro.prospects.size())
	var brought := pro.prospects.filter(func(man: Man) -> bool: return names.has("%s %s" % [man.full(), man.place]))
	check(brought.size() == w.left.size(), "%d of %d from the file are there" % [brought.size(), w.left.size()])
	check(brought.all(func(man: Man) -> bool: return man.school in names["%s %s" % [man.full(), man.place]] and man.club == null), "The same names, positions and schools")
	check(not pro.prospects[0].past.is_empty(), "His college seasons: %s" % str(pro.prospects[0].past[0]))
	check("another sport" in DraftClass.bring(pro, {"sport": "curling", "players": []}), "A class of another sport is turned down")
	var short := {"sport": sport, "level": "pro", "players": [{"first": "Just", "last": "Him", "position": w.left[0]["position"], "overall": 90, "ceiling": 95}, {"position": "XX"}]}
	DraftClass.bring(pro, short)
	check(pro.prospects.any(func(man: Man) -> bool: return man.full() == "Just Him" and man.ceiling >= 91) and pro.prospects.size() >= 150, "A short class somebody wrote himself works, %d prospects" % pro.prospects.size())
	DraftClass.bring(pro, file)
	while pro.phase != "draft" and not pro.drafting:
		if pro.phase in ["season", "playoffs"]:
			Season.step(pro)
		else:
			Season.next(pro)
	Season.next(pro)
	if Season.on_clock(pro) == pro.user:
		check("started" in DraftClass.bring(pro, file) or pro.pick == 0, "No import in the middle of the draft")
	while not Season.draft_over(pro):
		Season.take(pro, Season.advice(pro) if Season.on_clock(pro) == pro.user else Season._choice(pro, Season.on_clock(pro)))
	check(names.has("%s %s" % [pro.picked[-1][3], pro.picked[-1][4]]), "First pick: %s, %s" % [pro.picked[-1][3], pro.picked[-1][4]])
	DirAccess.remove_absolute(path)
	print("CLASS %s: %s" % [sport, "ALL GOOD" if bad == 0 else "%d BAD" % bad])
	quit(mini(bad, 1))
