extends "res://tests/test_base.gd"
## Does work on recruiting pay? Only the weeks of recruiting, no games, so many leagues go quickly. It isn't a test.
## godot --headless --path . --script res://tests/measure_recruiting.gd -- <plans|careful|staff|nothing> [leagues] [team, 0 for the biggest]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var way: String = args[0]
	var many := int(args[1]) if args.size() > 1 else 4
	var place := int(args[2]) if args.size() > 2 else 90
	var all := {"players": 0.0, "stars": 0.0, "value": 0.0, "place": 0.0, "flips": 0.0, "wavers": 0.0, "week": 0.0}
	var places: Array = []
	for luck in many:
		var league := _new_league(luck + 11)
		var order := league.teams.duplicate()
		order.sort_custom(func(a: Team, b: Team) -> bool: return a.prestige > b.prestige)
		league.take_over(order[place])
		league.staff_recruits = way == "staff"
		league.start_season()
		var trail := league.trail
		var me := league.user_team.id
		var weeks := 0
		var clock := Time.get_ticks_msec()
		while league.day < league.day_of("05-18"):
			for i in 7:
				league.day += 1
				if not trail.guests(league.day).is_empty():
					trail.game_over(league.day, league.rng.randf() < 0.6, false)
			_plan(league, way)
			league._recruit()
			weeks += 1
			all["wavers"] += trail.races.filter(func(one: BseRace) -> bool: return one.wavers).size() / 20.0 / many
		all["week"] += float(Time.get_ticks_msec() - clock) / weeks / many
		all["flips"] += float(trail.flips) / many
		league._find_leavers()
		league.leaving = league.leaving.filter(func(entry: Array) -> bool: return league.rng.randf() < 0.5)
		league.open_portal()
		var mine: Array = []
		for i in 4:
			_plan(league, way)
			league.recruiting_week += 1
			(trail.host as CourtDesk).forget()
			trail.step(minf((league.recruiting_week * 2 - 1) / 8.5, 0.99))
			(trail.host as CourtDesk).forget()
			trail.step(minf(league.recruiting_week * 2 / 8.5, 0.99))
		mine = trail.class_of(me).duplicate()
		places.append(trail.class_place(me))
		all["players"] += float(mine.size()) / many
		for one: BseRace in mine:
			all["stars"] += float(one.stars) / mine.size() / many
			all["value"] += trail.host.truth(one) / mine.size() / many
	places.sort()
	print("%s, school %d: %.1f players, %.2f stars, true value %.1f, places %s; %.0f flips a year, %.0f wavering at a time, a week %.0f ms" % [way, place, all["players"], all["stars"], all["value"], places, all["flips"], all["wavers"], all["week"]])
	quit()


func _plan(league: League, way: String) -> void:
	var trail := league.trail
	var me := league.user_team.id
	if way in ["staff", "nothing"]:
		trail.hands = true
		return
	trail.fill_board()
	if way == "careful":
		# Busts and hopeless ones go, and everybody left is looked at.
		for one: BseRace in trail.board():
			if one.is_open() and (league.recruit(one.id).player.verdict == "bust" and one.from == "" or trail.knows_breaker(one) and trail.breaks(one, me)):
				if one.is_in(me) and one.sides[me]["offer"]:
					trail.offer(one)
				trail.set_effort(one, 0)
				if one.scouting:
					trail.set_scouting(one, false)
		for one: BseRace in trail.board():
			if one.is_open() and not one.scouting and trail.host.known(one) < 0.76:
				trail.set_scouting(one, true)
	for one: BseRace in trail.board():
		if one.is_open() and one.stage >= BseRace.TOP_5 and one.is_in(me) and one.sides[me]["offer"]:
			if one.sides[me]["money"] == 0.0:
				trail.set_money(one, minf(one.asks, trail.money_left(me)))
			trail.home_visit(one)
			if one.cares.get("playing_time", 0.0) > 0.2:
				trail.promise(one)
