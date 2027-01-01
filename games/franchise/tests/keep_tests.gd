extends SceneTree
## Talking to players who want to leave, in college football and baseball: who it is, how often it works, that the time for
## it runs out, that a save keeps it, and that those who stay never turn up in the portal.
## Start: --script res://tests/keep_tests.gd -- <football|baseball> [picture folder]
var bad := 0


func check(good: bool, words: String) -> void:
	print("  %s  %s" % ["PASS" if good else "FAIL", words])
	bad += int(not good)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	World.names()
	var w := World.make(args[0], true, "", 11)
	while w.phase != "signing":
		if w.phase in ["season", "playoffs"]:
			Season.step(w)
		else:
			Season.next(w)
	# The rules of the save: nobody, a limit for every school, and many.
	w.transfers = 0.0
	w.find_leavers([])
	check(w.leavers.is_empty(), "nobody leaves when it is off")
	w.transfers = 4.0
	w.find_leavers([])
	var wild := w.leavers.size()
	w.transfer_most = 2
	w.find_leavers([])
	var counts := {}
	for man in w.leavers:
		counts[man.club] = int(counts.get(man.club, 0)) + 1
	check(counts.values().max() == 2 and w.leavers.size() < wild, "no school loses more than the limit (%d instead of %d)" % [w.leavers.size(), wild])
	w.transfers = 1.0
	w.transfer_most = 0
	w.find_leavers([])
	check(wild > w.leavers.size() * 2.5, "wild is far more than normal (%d and %d)" % [wild, w.leavers.size()])
	var all := w.leavers.duplicate()
	var per := all.size() / float(w.clubs.size())
	check(per > 0.3 and per < 9.0, "%.1f players a school want to leave" % per)
	var sum := 0.0
	var spread := [0, 0, 0]
	for man: Man in all:
		var chance := w.would_stay(man)
		sum += chance
		spread[2 if chance >= 0.55 else (1 if chance >= 0.35 else 0)] += 1
	check(sum / all.size() > 0.3 and sum / all.size() < 0.65, "a talk works %.0f%% of the time; hard %d, open %d, easy %d" % [sum / all.size() * 100.0, spread[0], spread[1], spread[2]])
	check(spread.min() > 0, "some are easy to keep and some are not")
	# The user gets the school with the most of them, so that the time runs out.
	var many := {}
	for man: Man in all:
		many[man.club] = int(many.get(man.club, 0)) + 1
	var most: Club = many.keys()[0]
	for club: Club in many:
		if many[club] > many[most]:
			most = club
	w.user = most
	while w.unhappy().size() <= World.TALKS[w.sport]:
		var extra: Man = most.men.filter(func(man: Man) -> bool: return not man in w.leavers)[0]
		extra.note = "Closer to home"
		w.leavers.append(extra)
	if args.size() > 1:
		var app: Control = load("res://main.tscn").instantiate()
		root.add_child(app)
		await process_frame
		app.show_world(w)
		app.visit("Home")
		for i in 90:
			await process_frame
		root.get_texture().get_image().save_png("%s/keep_%s.png" % [args[1], args[0]])
		app.visit("Transfers")
		for i in 60:
			await process_frame
		root.get_texture().get_image().save_png("%s/rules_%s.png" % [args[1], args[0]])
		var bars := app.find_children("*", "HSlider", true, false)
		check(bars.size() == 2, "two sliders for the rules")
		bars[0].value = 2.5
		bars[1].value = 3
		check(is_equal_approx(w.transfers, 2.5) and w.transfer_most == 3, "the sliders change the rules")
		for i in 10:
			await process_frame
		root.get_texture().get_image().save_png("%s/rules_%s_moved.png" % [args[1], args[0]])
		bars[1].value = bars[1].max_value
		check(w.transfer_most == 0, "all the way to the right is no limit")
		bars[0].value = 1.0
		app.play()
		for i in 60:
			await process_frame
		check(w.phase == "signing", "the first press on the button only asks")
		root.get_texture().get_image().save_png("%s/keep_%s_asked.png" % [args[1], args[0]])
		app.queue_free()
		await process_frame
	var path := "user://franchises/keep_test.bon"
	check(Keeper.save(w, path), "it can be saved")
	var back := Keeper.load(path)
	check(back.unhappy().size() == w.unhappy().size() and back.talks_left == w.talks_left and back.unhappy()[0].club == back.user, "the save keeps who wants to leave and the talks left")
	DirAccess.remove_absolute(path)
	var stays: Array = []
	var goes: Array = []
	for man in w.unhappy():
		var left := w.talks_left
		var words := w.talk(man)
		if left == 0:
			check(words == "You have no time for more talks." and man in w.leavers, "the time runs out")
		elif man in w.leavers:
			goes.append(man)
			check(w.talk(man).contains("already") and w.talks_left == left - 1, "nobody is asked twice")
		else:
			stays.append(man)
	check(stays.size() + goes.size() == World.TALKS[w.sport], "%d stay, %d go" % [stays.size(), goes.size()])
	Season.next(w)
	check(w.phase == "portal" and stays.all(func(man: Man) -> bool: return not man in w.portal and man in w.user.men), "those who stay aren't in the portal")
	check(goes.all(func(man: Man) -> bool: return man in w.portal), "those who said no are")
	check(w.portal.size() == all.size() + w.portal.filter(func(man: Man) -> bool: return not man in all).size() - stays.filter(func(man: Man) -> bool: return man in all).size(), "and everybody else too (%d)" % w.portal.size())
	while w.phase != "season":
		var wrong := Season.next(w)
		if wrong != "":
			Season.tidy(w, w.user)
	check(w.leavers.is_empty() and w.portal.is_empty(), "the next year starts clean")
	# A save from before this was made has nobody on the list, and the portal still fills.
	while w.phase != "signing":
		if w.phase in ["season", "playoffs"]:
			Season.step(w)
		else:
			Season.next(w)
	w.leavers.clear()
	w.leavers_year = 0
	w.transfers = 4.0
	var began := Time.get_ticks_msec()
	Season.next(w)
	print("      the wild portal opened in %d ms" % (Time.get_ticks_msec() - began))
	check(w.portal.size() > 0, "an older save still gets its portal (%d)" % w.portal.size())
	while w.phase != "season":
		if Season.next(w) != "":
			Season.tidy(w, w.user)
	check(w.clubs.all(func(club: Club) -> bool: return club == w.user or Season.trouble(w, club) == ""), "every school can field a team after a wild summer")
	print("ALL PASSED" if bad == 0 else "%d FAILED" % bad)
	quit(mini(bad, 1))
