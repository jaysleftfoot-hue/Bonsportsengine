extends SceneTree
## Sandbox mode: it stays on for good, every field does what it says, and the league still runs after all of it.
## Start: --headless --script res://tests/sandbox_tests.gd -- football|baseball|basketball[_pro]
var bad := 0
var tried := 0


func _says(good: bool, words: String) -> void:
	if not good:
		bad += 1
	print("  ", "ok    " if good else "FAIL  ", words)


func _initialize() -> void:
	var edition: String = OS.get_cmdline_user_args()[0]
	print("== sandbox, " + edition)
	var w := World.make(edition.get_slice("_", 0), not edition.ends_with("pro"), "", 31)
	_says(not w.sandbox, "a league is a normal one unless somebody asks for it")
	w.sandbox = true
	w.sandbox = false
	_says(w.sandbox, "once it is on it can't be turned off")
	_everywhere(w)
	_men(w)
	_rest(w)
	var path := "user://sandbox_test_%s.bon" % edition
	var star: Man = w.clubs[3].best()
	Sandbox.set_overall(w, star, 97)
	star.last = "Sandboxer"
	_says(Keeper.save(w, path), "saved")
	var again := Keeper.load(path)
	var him := again.clubs[3].men.filter(func(man: Man) -> bool: return man.last == "Sandboxer")
	_says(again.sandbox and him.size() == 1 and him[0].overall == star.overall, "loaded with the mode still on and the changes in it")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_year(w)
	print("sandbox_tests %s: %s" % [edition, "ALL GOOD" if bad == 0 else "%d FAILURES" % bad])
	quit(bad)


## Everything in every list can be opened, and every field takes a new value and gives it back.
func _everywhere(w: World) -> void:
	var wrong := {}
	for kind: Array in Sandbox.KINDS.filter(func(one: Array) -> bool: return one[0] != "move"):
		var teams: Array = Sandbox.groups(w, kind[0]) if kind[2] else [["", ""]]
		for team: Array in teams.slice(0, 5):
			var all := Sandbox.things(w, kind[0], team[0])
			for k in mini(all.size(), 40 if team == teams[0] else 6):
				var thing: Variant = all[k][0]
				Sandbox.title(w, kind[0], thing)
				var fields: Array = []
				for sheet: Array in Sandbox.sheets(w, kind[0], thing):
					fields.append_array(sheet[1])
				for field: Dictionary in fields:
					_field(field, wrong)
	_says(tried > 500 and wrong.is_empty(), "%d changes, every one of them holds %s" % [tried, str(wrong).left(600)])


func _field(field: Dictionary, wrong: Dictionary) -> void:
	if field["name"] in ["Overall", "Team", "Position"]:
		return
	match field["kind"]:
		"number":
			var was: float = field["now"].call()
			for to: float in [field["least"], field["most"], clampf(was, field["least"], field["most"])]:
				if field["name"] in ["True potential", "Level", "Points to spend"] and to != was:
					continue
				field["put"].call(to)
				tried += 1
				if absf(field["now"].call() - to) > 0.01 and not wrong.has(field["name"]):
					wrong[field["name"]] = [to, field["now"].call()]
		"words":
			var was: String = field["now"].call()
			if field["put"].call("   ") == "":
				wrong[field["name"] + " empty"] = true
			field["put"].call("Test")
			tried += 1
			if field["now"].call() != "Test":
				wrong[field["name"]] = field["now"].call()
			if was.strip_edges() != "":
				field["put"].call(was)
		"choice":
			var was: Variant = field["now"].call()
			for option: Array in field["options"] + [[was, ""]]:
				field["put"].call(option[0])
				tried += 1
				if field["now"].call() != option[0]:
					wrong[field["name"]] = [option[0], field["now"].call()]
		"color":
			var was: Color = field["now"].call()
			field["put"].call(Color.RED)
			if field["now"].call() != Color.RED:
				wrong[field["name"]] = true
			field["put"].call(was)


func _men(w: World) -> void:
	# As good as you like.
	var far := 0
	var odd := 0
	for k in 60:
		var man: Man = w.clubs[k % w.clubs.size()].men[(k * 7) % w.clubs[k % w.clubs.size()].men.size()]
		var want: int = [45, 60, 72, 88, 95, 99][k % 6]
		var before := man.overall
		Sandbox.set_overall(w, man, want)
		# When every rating that counts is at 99 already, there is nothing above.
		var top := want == 99 and man.overall >= 95 and man.ratings.values().count(99.0) + man.ratings.values().count(99) >= man.ratings.size() - 3
		if absi(man.overall - want) > 1 and not top:
			far += 1
			print("    %s %d instead of %d: %s" % [man.place, man.overall, want, man.ratings])
		odd += int(man.ratings.values().any(func(value: float) -> bool: return value < 0 or value > 99))
		Sandbox.set_overall(w, man, before)
	_says(far <= 2 and odd == 0, "60 players made as good as wanted (%d are not, %d with odd ratings)" % [far, odd])
	# To every kind of place and back.
	var lost := 0
	for k in 30:
		var from: Club = w.clubs[k % w.clubs.size()]
		var to: Club = w.clubs[(k * 5 + 3) % w.clubs.size()]
		if from == to:
			continue
		var man: Man = from.men[k % from.men.size()]
		Sandbox.move(w, man, to)
		lost += int(man.club != to or _count(w, man) != 1)
		if not w.college and k % 3 == 0:
			Sandbox.move(w, man, null)
			lost += int(man.club != null or _count(w, man) != 0 or not man in w.free_agents)
			Sandbox.move(w, man, from)
			lost += int(man.club != from or _count(w, man) != 1 or man in w.free_agents)
	_says(lost == 0, "players change teams, each is on one team only (%d wrong)" % lost)
	# Quick moves: several at once both ways, and back again exactly as it was.
	var a: Club = w.user
	var b: Club = w.clubs[8] if w.clubs[8] != w.user else w.clubs[9]
	var all := a.men + b.men
	var before := [all.map(func(man: Man) -> Array: return [man.club.id, man.number, man.years, man.pay, man.farm, man.forty]), a.men.size(), b.men.size(), a.pool.size(), b.pool.size()]
	var left := a.men.slice(0, 3)
	var right := b.men.slice(0, 2)
	Sandbox.quick(w, left, a.id, right, b.id)
	_says(left.all(func(man: Man) -> bool: return man.club == b and _count(w, man) == 1) and right.all(func(man: Man) -> bool: return man.club == a and _count(w, man) == 1), "three players one way and two the other, at once")
	Sandbox.take_back(w)
	var after := [all.map(func(man: Man) -> Array: return [man.club.id, man.number, man.years, man.pay, man.farm, man.forty]), a.men.size(), b.men.size(), a.pool.size(), b.pool.size()]
	_says(str(before) == str(after), "and taken back, everything is as it was" + ("" if str(before) == str(after) else " %s %s" % [before.slice(1), after.slice(1)]))
	if not w.college:
		var one: Man = a.men[1]
		var had := [one.years, one.pay, one.number]
		Sandbox.quick(w, [one], a.id, [], "free")
		var out := one.club == null and one in w.free_agents
		Sandbox.take_back(w)
		_says(out and one.club == a and [one.years, one.pay, one.number] == had and not one in w.free_agents, "to free agency and back, with the same contract")
	_says(Sandbox.take_back(w).begins_with("There"), "nothing more to take back")
	# Every position.
	var places: Array = (Sport.PLACES[w.sport] as Dictionary).keys()
	var him: Man = w.clubs[2].men[0]
	var home := him.place
	var fine := true
	for place: String in places + [home]:
		Sandbox.new_place(w, him, place)
		fine = fine and him.place == place and him.overall > 20 and not him.ratings.is_empty()
	_says(fine, "a player learns all %d positions" % places.size())
	# Nobody left at one position: the team finds somebody.
	var club: Club = w.clubs[4]
	var least := Season.fewest(w)
	for place: String in least:
		for man: Man in club.at(place).duplicate():
			Sandbox.remove(w, man)
	_says(least.keys().all(func(place: String) -> bool: return club.at(place).size() >= least[place]), "a team with nobody left still has a full side")
	var size := club.men.size() + club.pool.size()
	var new := Sandbox.add(w, club, places[0])
	_says(new.place == places[0] and _count(w, new) == 1 and club.men.size() + club.pool.size() == size + 1, "somebody new joins")


func _count(w: World, man: Man) -> int:
	var many := 0
	for club in w.clubs:
		many += club.men.count(man) + club.pool.count(man)
	return many


func _rest(w: World) -> void:
	for level: int in [50, 1, 30]:
		for coach: Dictionary in [w.user.staff[0], w.clubs[1].staff[1]]:
			Sandbox.set_level(w, coach, level)
			_says(BseCoachTree.level(coach) == level and Coaches.tree(w).points(coach) >= 0, "a coach of level %d" % level)
	var man: Man = w.clubs[1].men[0]
	man.hurt = "a knee"
	man.weeks_out = 5
	Sandbox.heal(w, w.clubs)
	_says(man.weeks_out == 0 and man.hurt == "", "everybody is healed")
	if not w.college:
		var star: Man = null
		for one: Man in w.clubs[1].men if w.clubs[1] != w.user else w.clubs[2].men:
			if star == null or one.overall > star.overall:
				star = one
		var from := star.club
		var poor: Man = w.user.men.reduce(func(a: Man, b: Man) -> Man: return a if a.overall < b.overall else b)
		var no := Season.trade(w, from, [poor], [star]) if w.phase == "season" else ""
		w.any_trade = true
		_says(not no.begins_with("Deal") and Season.trade(w, from, [poor], [star]).begins_with("Deal") and star.club == w.user, "the trade for a star: \"%s\", then accepted" % no)
		w.any_trade = false
	var next: Club = w.clubs[6] if w.clubs[6] != w.user else w.clubs[7]
	Sandbox.take_over(w, next)
	_says(w.user == next, "another team is taken over")


func _year(w: World) -> void:
	var year := w.year
	while w.phase in ["season", "playoffs"]:
		Season.step(w)
	var stuck := ""
	while w.phase != "season" and stuck == "":
		if w.phase == "camp":
			Season.tidy(w, w.user)
		if w.phase == "draft" and not Season.draft_over(w) and Season.on_clock(w) == w.user:
			Season.take(w, Season.advice(w))
		stuck = Season.next(w)
	_says(stuck == "" and w.year == year + 1, "a whole year runs afterwards %s" % stuck)
