extends "res://tests/test_base.gd"
## Recruiting over several years: every class fills, tiers keep to the rule, the best schools win but not always, and work pays.
## godot --headless --path . --script res://tests/test_recruiting.gd -- [years] [seed] [plans, staff or nothing] [old save]

var _slowest := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var years := int(args[0]) if args.size() > 0 else 2
	var luck := int(args[1]) if args.size() > 1 else 1
	var way: String = args[2] if args.size() > 2 else "staff"
	var league: League
	if args.size() > 3:
		league = League.load_save(args[3])
		_check(league != null and league.trail != null, "a save from before opens, in %s" % (league.phase_name() if league.has_method("phase_name") else str(league.phase)))
		_check(league.recruits.all(func(one: Recruit) -> bool: return one.race != null and one.player.tier >= 0), "every recruit has a race and a tier")
		_check(league.teams.all(func(team: Team) -> bool: return team.roster.all(func(player: Player) -> bool: return player.tier >= 0)), "and every player a tier")
		_check(_state(_copy(league)) == _state(league), "and it saves the same")
	else:
		league = _new_league(luck)
		league.take_over(league.teams[90])
	league.staff_recruits = way == "staff"
	for i in years:
		_year(league, way)
	print("slowest week of recruiting: %d ms" % _slowest)
	_finish()


func _year(league: League, way: String) -> void:
	var trail := league.trail
	if league.phase == League.PRESEASON:
		league.start_season()
	var flips := 0
	var before := {}
	var signed := {}
	var week := -1
	var in_season := 0
	var best := 0
	var this_year := league.year
	while league.year == this_year:
		if way == "plans" and trail.week != week:
			week = trail.week
			_work(league)
		for one in league.recruits:
			if before.get(one.player.id, "") != "" and one.committed != before[one.player.id]:
				flips += 1
			before[one.player.id] = one.committed
		if league.phase == League.SEASON:
			in_season = league.recruits.filter(func(one: Recruit) -> bool: return one.committed != "").size()
		var was := trail.week
		var clock := Time.get_ticks_msec()
		if league.phase == League.PORTAL and league.recruiting_week == int(league.rules.get("portal_weeks", 4)) - 1:
			best = trail.class_place(league.user_team.id)
			for team in league.teams:
				signed[team.id] = league.commits_of(team).duplicate()
		if not league.advance():
			break
		if trail.week != was and league.phase == League.PORTAL:
			_slowest = maxi(_slowest, Time.get_ticks_msec() - clock)
	if signed.is_empty():
		print("  the year ended early")
		return
	var top: Array = []
	var stars_at := [0.0, 0.0, 0.0]
	var many_at := [0, 0, 0]
	var tiers := [0, 0, 0, 0]
	var wrong := 0
	for team in league.teams:
		for one: Recruit in signed[team.id]:
			if one.from != "":
				continue
			top.append(one)
			var third := 0 if league.prestige_place(team) > 0.67 else (1 if league.prestige_place(team) > 0.33 else 2)
			stars_at[third] += one.race.stars
			many_at[third] += 1
			tiers[one.player.tier] += 1
			var truth := Recruiting.truth(one.player)
			wrong += int(truth == "gem" and one.player.tier < 1 or truth == "bust" and one.player.tier > 1)
	top.sort_custom(func(a: Recruit, b: Recruit) -> bool: return a.place < b.place)
	var five := top.filter(func(one: Recruit) -> bool: return one.race.stars == 5)
	var not_blue := five.filter(func(one: Recruit) -> bool: return league.prestige_place(league.team_by_id(one.committed)) < 0.85).size()
	print("%d: %d recruits said yes in the season, %d changed their mind, %d signed; stars by thirds %.2f %.2f %.2f; five stars %d, %d outside the top 15%%; tiers %s; user: class place %d, %d players; record %s" % [this_year, in_season, flips, top.size(), stars_at[0] / maxf(many_at[0], 1), stars_at[1] / maxf(many_at[1], 1), stars_at[2] / maxf(many_at[2], 1), five.size(), not_blue, tiers, best, signed[league.user_team.id].size(), league.user_team.record() if league.user_team.has_method("record") else ""])
	var sizes := league.teams.map(func(team: Team) -> int: return team.roster.size())
	print("  rosters %d to %d, prestige of user %d" % [sizes.min(), sizes.max(), league.user_team.prestige])
	_check(wrong == 0, "gems are Impact or better, busts Impact at most")
	_check(stars_at[0] / maxf(many_at[0], 1) > stars_at[2] / maxf(many_at[2], 1) + 0.4, "bigger schools get better recruits")
	_check(_broken_rules(league).is_empty(), "nothing is wrong with the rosters %s" % [_broken_rules(league).slice(0, 4)])
	_check(league.recruits.size() > 1000 and league.recruits.all(func(one: Recruit) -> bool: return one.is_open()), "a new class is there")


func _work(league: League) -> void:
	var trail := league.trail
	var me := league.user_team.id
	trail.fill_board()
	for one: BseRace in trail.board():
		if one.is_open() and one.stage >= BseRace.TOP_5 and one.is_in(me) and one.sides[me]["offer"]:
			if one.sides[me]["money"] == 0.0:
				trail.set_money(one, minf(one.asks, trail.money_left(me)))
			trail.home_visit(one)
			if one.cares.get("playing_time", 0.0) > 0.2:
				trail.promise(one)
