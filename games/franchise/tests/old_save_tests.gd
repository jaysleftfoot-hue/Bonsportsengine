extends SceneTree
## Opens a save made by an earlier version and plays on until the next season.
## Start: --script res://tests/old_save_tests.gd -- <file>

func _initialize() -> void:
	World.names()
	var bad := 0
	var w := Keeper.load(OS.get_cmdline_user_args()[0])
	if not w:
		print("FAIL it doesn't open")
		quit(1)
		return
	print("%s: %d teams, %d men, day %d" % [w.edition(), w.clubs.size(), w.everybody().size(), w.today])
	var year := w.year
	while w.phase in ["season", "playoffs"]:
		Season.step(w)
	print("  %d awards, %s" % [w.awards.size(), w.awards[0][0]])
	for i in 90:
		if w.phase == "season":
			break
		if w.phase == "camp":
			Season.tidy(w, w.user)
		if w.phase == "draft" and not Season.draft_over(w) and Season.on_clock(w) == w.user:
			Season.take(w, Season.advice(w))
		Season.next(w)
	bad += int(w.phase != "season" or w.year != year + 1)
	for i in 5:
		Season.step(w)
	if w.college:
		bad += w.recruits.filter(func(man: Man) -> bool: return man.tier < 0).size()
	var path := OS.get_cmdline_user_args()[0] + ".again"
	Keeper.save(w, path)
	bad += int(Keeper.load(path) == null)
	DirAccess.remove_absolute(path)
	print("  %d starts in %s, %s" % [w.year, w.phase, "ALL GOOD" if bad == 0 else "%d BAD" % bad])
	quit(mini(bad, 1))
