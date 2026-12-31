extends SceneTree
## Development tiers, key stats, gems and busts, awards, and a hand-written basketball class.
## Start: --script res://tests/tier_tests.gd -- <baseball_college|football_college|basketball_pro|...>

var bad := 0


func check(good: bool, words: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", words])
	bad += int(not good)


func shares(men: Array) -> String:
	var out: Array[String] = []
	for tier in 4:
		out.append("%s %.0f%%" % [Man.TIERS[tier], men.filter(func(man: Man) -> bool: return man.tier == tier).size() * 100.0 / men.size()])
	return ", ".join(out)


func _initialize() -> void:
	World.names()
	var edition := OS.get_cmdline_user_args()[0]
	var w := World.make(edition.get_slice("_", 0), edition.ends_with("college"), "", 21)
	print("== " + edition)
	var class_before: Array = w.recruits.duplicate()
	if w.college:
		var here: Array = []
		for club in w.clubs:
			here.append_array(club.men)
		check(here.all(func(man: Man) -> bool: return man.tier >= 0) and w.recruits.all(func(man: Man) -> bool: return man.tier >= 0), "Everybody has a tier. On teams: %s. Recruits: %s" % [shares(here), shares(w.recruits)])
		var gems := w.recruits.filter(func(man: Man) -> bool: return man.truth() == "gem")
		var busts := w.recruits.filter(func(man: Man) -> bool: return man.truth() == "bust")
		check(gems.all(func(man: Man) -> bool: return man.tier >= 1), "%d gems, all Impact or better: %s" % [gems.size(), shares(gems)])
		check(busts.all(func(man: Man) -> bool: return man.tier <= 1), "%d busts, all Impact at most: %s" % [busts.size(), shares(busts)])
		check(w.recruits.all(func(man: Man) -> bool: return man.key_stats().size() == 4 and man.key_stats().all(func(row: Array) -> bool: return man.ratings.has(row[0]))), "Four key stats for every recruit")
		var off := 0.0
		for man: Man in w.recruits:
			for row: Array in man.key_stats():
				off += absf(row[1] - man.ratings[row[0]]) / 4.0 / w.recruits.size()
		var man: Man = w.recruits[0]
		man.scouted = 100
		check(off > 1.5 and man.key_stats().all(func(row: Array) -> bool: return is_equal_approx(row[1], man.ratings[row[0]])), "Key stats are %.1f off before scouting and right after it" % off)
	else:
		var first := w.prospects.slice(0, 30)
		print("        first 30 prospects: %d gems, %d busts" % [first.filter(func(man: Man) -> bool: return man.truth() == "gem").size(), first.filter(func(man: Man) -> bool: return man.truth() == "bust").size()])
	if w.sport == Sport.BASKETBALL:
		DirAccess.make_dir_recursive_absolute(DraftClass.FOLDER)
		var path := DraftClass.FOLDER + "/by_hand_basketball.json"
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"game": "BON SPORTS draft class", "sport": "basketball", "level": "pro", "players": [{"first": "Just", "last": "Him", "position": "PG", "overall": 82, "ceiling": 96}, {"position": "XX"}]}))
		file.close()
		print("        " + DraftClass.bring(w, DraftClass.read(path)))
		check(w.prospects.any(func(man: Man) -> bool: return man.full() == "Just Him" and man.ceiling >= 95), "A basketball class written by hand works")
		DirAccess.remove_absolute(path)
	var steps := 0
	while w.phase in ["season", "playoffs"] and steps < 500:
		Season.step(w)
		steps += 1
		if steps == 40:
			check(Season.race(w).size() >= 5, "The race for %d awards" % Season.race(w).size())
	for row: Array in w.awards:
		print("        %s: %s, %s" % [row[0], row[1], row[3]])
	check(w.awards.size() >= 6 and w.awards[0][0].ends_with("MVP"), "%d awards" % w.awards.size())
	check(w.first_team.size() == {Sport.BASKETBALL: 5, Sport.BASEBALL: 11}.get(w.sport, 22), "%s: %s" % [Season.first_team_name(w), ", ".join(w.first_team.map(func(row: Array) -> String: return "%s %s" % [row[0], row[1]]))])
	check(w.history[0]["awards"].size() == w.awards.size(), "The winners are kept in the history")
	var winner: Man = w.everybody().filter(func(man: Man) -> bool: return man.id == w.awards[1][4])[0]
	check(w.awards[1][0] in winner.past[0][4], "%s has it on his card" % winner.full())
	var path := Keeper.new_path(w)
	Keeper.save(w, path)
	var back := Keeper.load(path)
	check(back.awards.size() == w.awards.size() and back.first_team.size() == w.first_team.size(), "Awards survive saving")
	DirAccess.remove_absolute(path)
	if w.college:
		var before := {}
		for club in w.clubs:
			for man in club.men:
				if man.year < 2:
					before[man] = man.overall
		for i in 60:
			if w.phase == "camp":
				Season.tidy(w, w.user)
			if w.phase != "season":
				Season.next(w)
		check(w.phase == "season", "The next season starts")
		var grew: Array = [0.0, 0.0, 0.0, 0.0]
		var many: Array = [0, 0, 0, 0]
		for man: Man in before:
			if man.club and man.tier >= 0:
				grew[man.tier] += man.overall - before[man]
				many[man.tier] += 1
		for i in 4:
			grew[i] /= maxf(many[i], 1)
		check(grew[0] < grew[1] and grew[1] < grew[2] and grew[2] < grew[3], "A year later: Normal %+.1f, Impact %+.1f, Star %+.1f, Elite %+.1f" % grew)
		check(class_before.filter(func(man: Man) -> bool: return man.club != null).size() > 100, "Recruits are on teams now")
	print("ALL GOOD" if bad == 0 else "%d BAD" % bad)
	quit(mini(bad, 1))
