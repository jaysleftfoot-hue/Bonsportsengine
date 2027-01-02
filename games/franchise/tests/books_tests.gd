extends SceneTree
## Is any style of play better than the others? Every style plays the most balanced one with the same ordinary players.
## Start: --script res://tests/books_tests.gd -- <pro|college> [games for each style] [only these styles, with commas]

func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var college := words[0] == "college"
	var many := int(words[1]) if words.size() > 1 else 3000
	World.names()
	Playbook.warm()
	var list := {}
	for one: Dictionary in Playbook.all(college):
		if not list.has(one["style"]):
			list[one["style"]] = []
		list[one["style"]].append(one["id"])
	var styles := list.keys()
	if words.size() > 2:
		styles = Array(words[2].split(","))
	var found: Array = []
	found.resize(styles.size())
	var group := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var w := World.make(Sport.FOOTBALL, college, "", 100)
		w.user = Club.new()
		# Every style gets the same two clubs, and they take turns with the book, so that only the book can make a difference.
		var a := w.clubs[1]
		var b := w.clubs[2]
		# No coaches: only the book may differ.
		a.gives = {}
		b.gives = {}
		# And nobody makes more mistakes than the others.
		for man: Man in a.men + b.men:
			man.ratings["Discipline"] = 72
		var u := {}
		for name: String in w.unit_z(a):
			u[name] = 0.0
		var wins := 0.0
		var points := Vector2.ZERO
		var runs := Vector3.ZERO
		for number in many:
			if number % 2 == 0:
				var was := a
				a = b
				b = was
			a.book = list[styles[i]][number % list[styles[i]].size()]
			b.book = Playbook.with_style(college, "Pro Style")["id"]
			a.known = 90
			b.known = 90
			b.id = "x%d" % (number % 9)
			a.id = "y%d" % (number / 9 % 9)
			w._units = {a: u, b: u}
			for man in a.men:
				man.raw = {}
			var at_home := number / 2 % 2 == 1
			var game := {"home": a if at_home else b, "away": b if at_home else a, "day": 0}
			GridSim.play(w, game)
			var mine: int = game["home_score"] if at_home else game["away_score"]
			var their: int = game["away_score"] if at_home else game["home_score"]
			wins += 1.0 if mine > their else (0.5 if mine == their else 0.0)
			points += Vector2(mine, their) / many
			for man in a.men:
				runs += Vector3(float(man.raw.get("ryds", 0)), float(man.raw.get("yds", 0)), float(man.raw.get("car", 0))) / many
		found[i] = [wins / many, styles[i], points, runs], styles.size(), 6)
	WorkerThreadPool.wait_for_group_task_completion(group)
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	const FAIR := 0.5
	var bad := 0
	for row: Array in found:
		bad += int(absf(row[0] - FAIR) > 0.045)
		print("  %.3f %-16s %.1f to %.1f points, %.0f rushing on %.0f, %.0f passing" % [row[0], row[1], row[2].x, row[2].y, row[3].x, row[3].z, row[3].y])
	print("BOOKS %s: %s" % [words[0], "ALL GOOD" if bad == 0 else "%d OUT OF LINE" % bad])
	quit()
