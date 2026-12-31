extends SceneTree
## Does work on the recruiting board pay? One year with a coach who plans every week, one who leaves it to his staff, one who does nothing.
## Start: --script res://tests/recruit_tests.gd -- [football|baseball]

func _initialize() -> void:
	World.names()
	var words := OS.get_cmdline_user_args()
	for sport: String in ([words[0]] if not words.is_empty() else ["football", "baseball"]):
		for way: String in ([words[1]] if words.size() > 1 else ["plans", "staff", "nothing"]):
			var spots: Array = []
			var many: Array = []
			var stars := 0.0
			for luck in 3:
				var w := World.make(sport, true, "", luck + 3)
				w.trail.staffed = way == "staff"
				var week := -1
				while w.phase in ["season", "playoffs", "awards"]:
					if way == "plans" and w.trail.week != week:
						week = w.trail.week
						_work(w)
					if w.phase == "awards":
						Season.next(w)
					else:
						Season.step(w)
				var mine := w.signed.filter(func(row: Array) -> bool: return row[1] == w.user.id)
				many.append(mine.size())
				for row: Array in mine:
					stars += float(row[2]) / maxf(mine.size(), 1) / 3.0
				spots.append(w.trail.class_place(w.user.id))
			print("%s, %s: signed %s, %.1f stars each, class place %s" % [sport, way, many, stars, spots])
	quit()


## What the buttons of the board do, and a deal, a promise and a visit for those who are close to choosing.
func _work(w: World) -> void:
	var trail := w.trail
	var me := w.user.id
	trail.fill_board()
	for one: BseRace in trail.board():
		if one.is_open() and one.stage >= BseRace.TOP_5 and one.is_in(me) and one.sides[me]["offer"]:
			if one.sides[me]["money"] == 0.0:
				trail.set_money(one, minf(one.asks, trail.money_left(me)))
			trail.home_visit(one)
			if one.cares.get("playing_time", 0.0) > 0.2:
				trail.promise(one)
