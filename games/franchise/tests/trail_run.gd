extends SceneTree
## Years of recruiting, measured: how long a week takes, who gets whom, when they decide, flips, money and balance.
## Start: --script res://tests/trail_run.gd -- <baseball|football> <years> <seed> [staff]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	World.names()
	var w := World.make(args[0], true, "", int(args[2]))
	w.trail.staffed = args.has("staff")
	var champions := {}
	for turn in int(args[1]):
		var slow := 0.0
		var sum := 0.0
		var weeks := 0
		var spread: Array = []
		var stars := {}
		for one in w.trail.races:
			stars[one.id] = one.stars
		while w.phase in ["season", "playoffs"]:
			var before := w.trail.week
			var from := Time.get_ticks_usec()
			Season.step(w)
			if w.trail.week != before:
				var took := (Time.get_ticks_usec() - from) / 1000.0
				slow = maxf(slow, took)
				sum += took
				weeks += 1
				spread.append(w.trail.races.filter(func(one: BseRace) -> bool: return not one.is_open()).size())
		print("== %d: %d weeks, a week %.0f ms, the slowest %.0f. Said yes by week %s of %d" % [w.year, weeks, sum / weeks, slow, spread, w.trail.races.size()])
		var flips := w.trail.flips
		var races := w.trail.races
		var from := Time.get_ticks_usec()
		var payroll := w.clubs.map(func(club: Club) -> float: return club.payroll())
		while w.phase != "signing":
			Season.next(w)
		print("   signing day %.0f ms, %d of %d signed, %d flips before it, class place %d of the user, reach %.2f" % [(Time.get_ticks_usec() - from) / 1000.0, w.signed.size(), races.size(), flips, w.trail.class_place(w.user.id), w.trail.host.reach(w.user.id)])
		var order := w.trail.host.schools().duplicate()
		order.sort_custom(func(a: String, b: String) -> bool: return w.trail.host.reach(a) > w.trail.host.reach(b))
		for part in 5:
			var here := order.slice(part * order.size() / 5, (part + 1) * order.size() / 5)
			var counts := [0, 0, 0, 0, 0, 0]
			var many := 0
			var money := 0.0
			var fund := 0.0
			for school: String in here:
				for one: BseRace in w.trail.class_of(school):
					counts[one.stars] += 1
					many += 1
					money += one.sides[school]["money"]
				fund += (w.trail.host as RecruitDesk).school(school).budget
			print("   schools %d: %.1f each, stars 5-2 %s, deals $%.0f K a school of a budget of %.0f" % [part + 1, many / float(here.size()), [counts[5], counts[4], counts[3], counts[2]], money / here.size(), fund / here.size()])
		var beaten := 0
		var told := 0
		for one in races:
			if one.school != "":
				var best := w.trail.leaders(one, 2)
				if best.size() > 1:
					told += 1
					beaten += int(one.sides[best[1]]["like"] > one.sides[one.school]["like"])
		print("   not the one he liked most by calls: %d of %d. Top classes: %s" % [beaten, told, w.trail.class_ranking().slice(0, 6).map(func(row: Array) -> String: return "%s %d" % [w.trail.host.school_name(row[0]), row[2]])])
		var gone := 0
		while w.phase != "camp":
			Season.next(w)
			if w.phase == "portal":
				gone = maxi(gone, w.portal.size())
		var moved := w.signed.filter(func(row: Array) -> bool: return str(row[3]).begins_with("From ")).size()
		var levels := w.clubs.map(func(club: Club) -> float: return club.level)
		levels.sort()
		print("   portal %d, %d found a school. Mean overall %.1f, budget %.0f, payroll %.0f, levels %.0f to %.0f. Champion %s" % [gone, moved, _mean(w), w.clubs.reduce(func(total: float, club: Club) -> float: return total + club.budget, 0.0) / w.clubs.size(), payroll.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / payroll.size(), levels[0], levels[-1], w.history[0]["champion"]])
		if args.has("staff"):
			print("   the user: %s, record %s, %s" % [w.user.city, w.user.record(), w.trail.record[0]])
		Season.tidy(w, w.user)
		Season.next(w)
	quit()


func _mean(w: World) -> float:
	var sum := 0.0
	var many := 0
	for club in w.clubs:
		for man in club.men:
			sum += man.overall
			many += 1
	return sum / many
