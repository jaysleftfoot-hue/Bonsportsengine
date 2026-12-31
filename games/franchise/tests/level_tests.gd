extends SceneTree
## Do the players stay as good as they are over the years? Skips the games, so ten years go quickly.
## Start: --script res://tests/level_tests.gd -- <edition> [years]
func _initialize() -> void:
	World.names()
	var e := OS.get_cmdline_user_args()[0]
	var w := World.make(e.get_slice("_", 0), e.ends_with("college"), "", 4)
	for year in int(OS.get_cmdline_user_args()[1]) + 1:
		var by: Array = [[], [], [], []]
		var all: Array = []
		for club in w.clubs:
			for man in club.men:
				all.append(man.overall)
				by[clampi(man.year, 0, 3)].append(man.overall)
		all.sort()
		var mean := func(list: Array) -> float: return list.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxf(list.size(), 1)
		print("%d: mean %.1f, top 1%% %.0f, by year %s, teams %.1f" % [w.year, mean.call(all), all[int(all.size() * 0.99)], " ".join(by.map(func(list: Array) -> String: return "%.1f (%d)" % [mean.call(list), list.size()])), mean.call(w.clubs.map(func(club: Club) -> float: return club.overall))])
		while w.phase in ["season", "playoffs"]:
			Season.step(w)
		for i in 90:
			if w.phase == "season":
				break
			if w.phase == "camp":
				Season.tidy(w, w.user)
			if w.phase == "draft" and not Season.draft_over(w) and Season.on_clock(w) == w.user:
				Season.take(w, Season.advice(w))
			Season.next(w)
	quit()
