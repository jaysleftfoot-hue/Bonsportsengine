extends SceneTree
## Checks the coaches of the college games: their skills, that a good staff wins more, and that levels stay sound over years.
##   --headless --script res://tests/coach_tests.gd -- football|baseball [years]

var bad := 0


func check(fine: bool, words: String) -> void:
	print("  %s %s" % ["ok  " if fine else "BAD ", words])
	bad += int(not fine)


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var sport: String = words[0]
	var years := int(words[1]) if words.size() > 1 else 3
	var w := World.make(sport, true, "", 21)
	var tree := Coaches.tree(w)
	print("== coaches, " + sport)
	check(tree.problems.is_empty() and tree.kinds.size() == 8 and tree.kinds.all(func(kind: Dictionary) -> bool: return kind["skills"].size() == 4), "Eight kinds with four skills %s" % [tree.problems])
	check(w.clubs.all(func(club: Club) -> bool: return club.staff.size() == 3), "Every school has three coaches")
	_levels(w, "at the start")
	var me: Dictionary = w.user.staff[0]
	check(BseCoachTree.level(me) == Coaches.YOUNG and tree.points(me) == BseCoachTree.points_at(Coaches.YOUNG), "The user starts with %d points" % tree.points(me))
	var id: String = tree.kinds[0]["skills"][0]["id"]
	check(tree.learn(me, id) and tree.learn(me, id) and tree.learn(me, id) and not tree.learn(me, id), "A skill has three steps")
	check(tree.points(me) == BseCoachTree.points_at(Coaches.YOUNG) - 12 and not tree.perk(me).is_empty(), "They cost 12 points and bring the perk")
	Coaches.measure(w)
	var sum := 0.0
	for club in w.clubs:
		sum += Coaches.gives(club, "learn")
	check(absf(sum) < 0.01, "What counts against others adds up to nothing (%.4f)" % sum)
	check((w.trail.host as RecruitDesk).points_of(w.user.id) == w.trail.host.points(), "Recruiting points: %d, looks %d" % [w.trail.host.points(), w.trail.host.looks()])
	tree.start_over(me)
	check(tree.points(me) == BseCoachTree.points_at(Coaches.YOUNG), "Starting over is free once")
	tree.start_over(me)
	check(tree.points(me) == BseCoachTree.points_at(Coaches.YOUNG) - BseCoachTree.RESTART, "And costs %d points after that" % BseCoachTree.RESTART)
	for one in tree.kinds:
		if one.has("needs"):
			check(not tree.open(me, one["id"]), "%s is locked: %s" % [one["name"], tree.shut(me, one["id"])])
	_hiring(w)
	_worth(w)
	# Years.
	var path := "user://coach_test.bon"
	for year in years:
		var began := Time.get_ticks_msec()
		while w.phase in ["season", "playoffs"]:
			Season.step(w)
		var best := w.clubs.duplicate()
		best.sort_custom(func(a: Club, b: Club) -> bool: return BseCoachTree.level(a.staff[0]) > BseCoachTree.level(b.staff[0]))
		var goals := w.coach_goals.filter(func(goal: Array) -> bool: return goal[3] >= goal[2]).size()
		while w.phase != "season":
			if w.phase == "camp":
				Season.tidy(w, w.user)
			if Season.next(w) != "":
				print("  stuck in " + w.phase)
				break
		_levels(w, "after year %d (%.0f s), yours is %d, %d of 3 goals" % [year + 1, (Time.get_ticks_msec() - began) / 1000.0, BseCoachTree.level(w.user.staff[0]), goals])
	check(Keeper.save(w, path), "Saved")
	var again := Keeper.load(path)
	check(again.user.staff[0]["name"] == w.user.staff[0]["name"] and again.coach_goals == w.coach_goals and again.clubs[5].staff == w.clubs[5].staff, "And loaded with the same coaches")
	print("ALL GOOD" if bad == 0 else "%d BAD" % bad)
	quit(bad)


func _levels(w: World, when: String) -> void:
	var heads := w.clubs.map(func(club: Club) -> int: return BseCoachTree.level(club.staff[0]))
	var mean: float = heads.reduce(func(a: float, b: int) -> float: return a + b, 0.0) / heads.size()
	var rest := 0.0
	for club in w.clubs:
		rest += (BseCoachTree.level(club.staff[1]) + BseCoachTree.level(club.staff[2])) / 2.0 / w.clubs.size()
	check(mean > 20.0 and mean < 31.0, "Head coaches %s: average level %.1f, %d to %d, assistants %.1f" % [when, mean, heads.min(), heads.max(), rest])


func _hiring(w: World) -> void:
	var tree := Coaches.tree(w)
	check(w.coach_market.size() == 3 and w.coach_market[1].size() >= 6, "%d and %d coaches can be hired" % [w.coach_market[1].size(), w.coach_market[2].size()])
	for club: Club in [w.user, w.clubs[0], w.clubs[-1]]:
		print("  %s (level %d): %s" % [club.city, club.level, ", ".join(club.staff.map(func(one: Dictionary) -> String: return "%s %d %s %s" % [one["name"], BseCoachTree.level(one), tree.main_kind(one), one["nature"]]))])
	print("  Budget %s: %s" % [Coaches.money(Coaches.budget(w)), ", ".join(w.coach_market[1].map(func(one: Dictionary) -> String: return "%d %s%s" % [BseCoachTree.level(one), Coaches.money(tree.pay(one)), "" if Coaches.refuses(w, 1, one) == "" else " (too much)"]))])
	var can: Array = w.coach_market[1].filter(func(one: Dictionary) -> bool: return Coaches.refuses(w, 1, one) == "")
	check(can.size() >= 2 and can.size() < w.coach_market[1].size() + 1, "%d of them can be paid" % can.size())
	var old: Dictionary = w.user.staff[1]
	check(Coaches.hire(w, 1, can[0]) == "" and w.user.staff[1] == can[0] and old in w.coach_market[1], "Hired %s for %s" % [can[0]["name"], old["name"]])
	# Two coaches of the same kind and level are not the same.
	var webs := {}
	for i in 60:
		var one := tree.grown_coach("Coach %d" % i, 45, 25, 1, w.rng)
		webs[str(one["owned"])] = true
	check(webs.size() > 52, "%d of 60 coaches of level 25 know different things" % webs.size())


## The same two schools many times: once with the best staff there is, once with one that knows nothing.
func _worth(w: World) -> void:
	var a := w.clubs[20]
	var b := w.clubs[21]
	var tree := Coaches.tree(w)
	var kept := [a.gives, b.gives]
	var games := 3000 if w.sport == Sport.FOOTBALL else 1500
	var staffs := {}
	for club in w.clubs:
		staffs[club.id] = club.staff
	for at: int in [0, 25, 50]:
		var staff: Array = []
		for job in 3:
			staff.append(tree.grown_coach("Test", 50, maxi(at, 1), job, w.rng))
			if at == 0:
				staff[-1]["owned"] = {}
			elif job == 0:
				staff[-1] = tree.new_coach("Test", 50, at, 0, w.rng)
				staff[-1]["kind"] = "caller" if w.sport == Sport.FOOTBALL else "swing"
				staff[-1]["second"] = "stopper" if w.sport == Sport.FOOTBALL else "arm"
				tree.spend_own(staff[-1], w.rng)
		staffs[a.id] = staff
		a.gives = tree.compare(staffs)[a.id]
		var won := 0
		for i in games:
			var game := {"day": 0, "home": a if i % 2 == 0 else b, "away": b if i % 2 == 0 else a, "home_score": 0, "away_score": 0, "played": false}
			w.play(game, false)
			won += int((game["home_score"] > game["away_score"]) == (game["home"] == a))
		print("  A staff of level %d on game day: %.1f%% of %d games won" % [at, won * 100.0 / games, games])
	a.gives = kept[0]
	b.gives = kept[1]
