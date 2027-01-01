extends "res://tests/test_base.gd"
## The coaches: their skills, hiring, that a good staff wins more, and that levels stay sound over the years.
## godot --headless --path . --script res://tests/test_coaches.gd -- [years] [seed]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var years := int(args[0]) if args.size() > 0 else 1
	var league := _new_league(int(args[1]) if args.size() > 1 else 5)
	var tree := Bench.tree(league)
	_check(tree.problems.is_empty() and tree.kinds.size() == 8 and tree.kinds.all(func(kind: Dictionary) -> bool: return kind["skills"].size() == 4), "eight kinds with four skills %s" % [tree.problems])
	_check(league.teams.all(func(team: Team) -> bool: return team.staff.size() == 3 and team.staff[0]["name"] == team.coach.name), "every school has a head coach and two assistants")
	var team := league.teams[150]
	league.take_over(team)
	var me: Dictionary = team.staff[0]
	_check(BseCoachTree.level(me) == Bench.YOUNG and tree.points(me) == BseCoachTree.points_at(Bench.YOUNG), "the user starts at level %d with %d points" % [Bench.YOUNG, tree.points(me)])
	_levels(league, "at the start")
	var desk: CourtDesk = league.trail.host
	print("  points %d, looks %d, visits %d, fund %d" % [desk.points(), desk.looks(), desk.visits(), desk.fund(team.id)])
	var sum := 0.0
	for one in league.teams:
		sum += Bench.gives(one, "learn")
	_check(absf(sum) < 0.02, "what counts against others adds up to nothing (%.4f)" % sum)
	_hiring(league)
	_worth(league)
	for year in years:
		while league.phase != League.LEAVING:
			league.advance()
		var goals := league.coach_goals.filter(func(goal: Array) -> bool: return goal[3] >= goal[2]).size()
		if league.is_fired:
			league.take_over(league.teams[(year * 37 + 11) % league.teams.size()])
		while league.phase != League.PRESEASON:
			league.advance()
		_levels(league, "after year %d, yours is %d, %d of 3 goals" % [year + 1, BseCoachTree.level(league.user_team.staff[0]), goals])
	_check(league.teams.all(func(one: Team) -> bool: return one.staff[0]["name"] == one.coach.name), "head coaches keep one name")
	var copy := _copy(league)
	_check(_state(copy) == _state(league) and _same_staff(copy.user_team, league.user_team), "a save keeps them all %s" % _difference(_state(copy), _state(league)))
	_finish()


## The last digit of a number may change in a save.
func _same_staff(a: Team, b: Team) -> bool:
	return range(3).all(func(i: int) -> bool: return a.staff[i].keys().all(func(key: String) -> bool:
		var one: Variant = a.staff[i][key]
		return is_equal_approx(one, b.staff[i][key]) if one is float else one == b.staff[i][key]))


func _levels(league: League, when: String) -> void:
	var heads := league.teams.map(func(team: Team) -> int: return BseCoachTree.level(team.staff[0]))
	var mean: float = heads.reduce(func(a: float, b: int) -> float: return a + b, 0.0) / heads.size()
	var rest := 0.0
	for team in league.teams:
		rest += (BseCoachTree.level(team.staff[1]) + BseCoachTree.level(team.staff[2])) / 2.0 / league.teams.size()
	_check(mean > 19.0 and mean < 31.5, "head coaches %s: average level %.1f, %d to %d, assistants %.1f" % [when, mean, heads.min(), heads.max(), rest])


func _hiring(league: League) -> void:
	var tree := Bench.tree(league)
	var market := league.coach_market
	_check(market.size() == 3 and market[1].size() >= 5 and market[2].size() >= 5, "coaches can be hired")
	print("  budget %s: %s" % [Bench.money(Bench.budget(league)), ", ".join(market[1].map(func(one: Dictionary) -> String: return "%d %s%s" % [BseCoachTree.level(one), Bench.money(tree.pay(one)), "" if Bench.refuses(league, 1, one) == "" else " (too much)"]))])
	var can: Array = market[1].filter(func(one: Dictionary) -> bool: return Bench.refuses(league, 1, one) == "")
	var old: Dictionary = league.user_team.staff[1]
	_check(can.size() >= 2 and Bench.hire(league, 1, can[0]) == "" and league.user_team.staff[1] == can[0] and old in market[1], "%d can be paid, one was hired" % can.size())


## The same team with a staff of beginners, a usual one and one of hall of famers.
func _worth(league: League) -> void:
	var tree := Bench.tree(league)
	var team := league.teams[100]
	var other := league.teams[101]
	var keep := team.staff
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var shares: Array[float] = []
	for level: int in [1, 25, 50]:
		var won := 0
		var fixture := Fixture.new()
		fixture.home = team
		fixture.away = other
		for staff in 6:
			team.staff = [0, 1, 2].map(func(job: int) -> Dictionary: return tree.grown_coach("Test Coach", 45, level, job, rng))
			Bench.measure(league)
			Bench.ready(fixture)
			for i in 400:
				won += int(GameSim.play(team, other, false, i + staff * 1000).winner() == 0)
		shares.append(won / 24.0)
	team.staff = keep
	Bench.measure(league)
	_check(shares[2] > shares[0] + 1.0 and shares[2] < shares[0] + 20.0, "a staff of level 1, 25 and 50 wins %.1f%%, %.1f%% and %.1f%% of the same games" % shares)
