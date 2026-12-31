extends SceneTree
## Does work on the recruiting board pay? One year with a coach who works his board, one with a coach who doesn't.

func _initialize() -> void:
	World.names()
	for sport: String in ["football", "baseball"]:
		for works: bool in [true, false]:
			var spots: Array = []
			var many: Array = []
			var stars := 0.0
			for luck in 3:
				var w := World.make(sport, true, "", luck + 3)
				var week := -1
				while w.phase in ["season", "playoffs"]:
					if works and w.today / 7 != week:
						week = w.today / 7
						_work(w)
					Season.step(w)
				while w.phase != "signing":
					Season.next(w)
				var mine := w.signed.filter(func(row: Array) -> bool: return row[1] == w.user.id)
				many.append(mine.size())
				for row: Array in mine:
					stars += float(row[2]) / maxf(mine.size(), 1) / 3.0
				var counts := {}
				for row: Array in w.signed:
					counts[row[1]] = float(counts.get(row[1], 0.0)) + pow(float(row[2]), 2)
				spots.append(1 + counts.values().filter(func(sum: float) -> bool: return sum > float(counts.get(w.user.id, 0.0))).size())
			print("%s, %s: signed %s, %.1f stars each, class rank %s" % [sport, "works the board" if works else "does nothing", many, stars, spots])
	quit()


## Ten hours on the six best men who can still be won.
func _work(w: World) -> void:
	var open: Array = (w.recruits + w.portal).filter(func(man: Man) -> bool: return man.promised == null and not man.interest.is_empty())
	for man: Man in open:
		man.effort = 0
	var worth := func(man: Man) -> float:
		var stand := w.standing_with(man)
		return man.stars * Season.fit(w, man) - (stand if stand else 7) * 0.35
	open.sort_custom(func(a: Man, b: Man) -> bool: return worth.call(a) > worth.call(b))
	for man: Man in open.slice(0, 5):
		man.wanted = true
		if w.standing_with(man) == 0:
			man.interest[-1] = {"club": w.user, "share": 8.0}
		man.effort = 12
