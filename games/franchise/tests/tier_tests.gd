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


## Before the season a look shows ratings at once. After that points a week do, and more points are faster.
func _scouting(w: World) -> void:
	var trail := w.trail
	var one: BseRace = trail.races[0]
	var man: Man = (trail.host as RecruitDesk).who(one)
	var seen := func(of: Man) -> int: return of.report().filter(func(row: Array) -> bool: return row[1] >= 0.0).size()
	check(trail.before_season() and trail.set_scouting(one, 2) != "", "Before the season scouting costs looks, not weeks")
	var counts: Array = []
	for turn in 4:
		check(trail.look(one) == "", "Look %d" % (turn + 1))
		counts.append(seen.call(man))
	check(counts[0] > 0 and counts[0] < counts[1] and counts[3] == man.report().size() and man.report().all(func(row: Array) -> bool: return is_equal_approx(row[1], man.ratings[row[0]])), "Every look shows more: %s" % [counts])
	var looks := 4
	for other: BseRace in trail.races.slice(1):
		while trail.host.known(other) < 1.0 and trail.look(other) == "":
			looks += 1
		if trail.looks_left() < BseRecruiting.LOOK:
			break
	check(looks == trail.host.looks() / BseRecruiting.LOOK and trail.look(trail.races[-1]) != "", "%d looks, and then the points are gone" % looks)
	var open: BseRace = trail.races.filter(func(race: BseRace) -> bool: return race.from != w.user.id and not trail.mine(race))[10]
	check([trail.set_effort(open, 1), trail.offer(open), trail.set_money(open, 10.0), trail.promise(open), trail.home_visit(open), trail.toggle_region(open.region)].all(func(wrong: String) -> bool: return wrong == BseRecruiting.CLOSED), "Before the season there is only scouting")
	check(trail.put(open, true) == "" and trail.mine(open) and trail.points_used() == 0, "But he can go on the board")
	var list := trail.races.slice(200, 203)
	var men := list.map(func(race: BseRace) -> Man: return (trail.host as RecruitDesk).who(race))
	while trail.week == 0:
		Season.step(w)
	check(open.effort == 1 and not open.listed and trail.mine(open), "When the season starts the staff keeps in touch with him")
	check(not trail.before_season() and trail.look(list[0]) != "", "No looks once the season is on")
	for i in 3:
		list[i].effort = 0
		men[i].scouted = 0
		check(trail.set_scouting(list[i], i + 1) == "", "Scouting: %s" % BseRecruiting.SCOUTING[i + 1][0])
	var week := trail.week
	while trail.week < week + 2:
		Season.step(w)
	check(men[0].scouted < men[1].scouted and men[1].scouted < men[2].scouted, "After two weeks: %s percent known" % [men.map(func(of: Man) -> int: return of.scouted)])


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
		check(w.recruits.all(func(man: Man) -> bool: return man.report().size() >= 8 and man.report().all(func(row: Array) -> bool: return man.ratings.has(row[0]) and row[1] < 0.0)), "A scouting report for every recruit, and nothing known at first")
		_scouting(w)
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
