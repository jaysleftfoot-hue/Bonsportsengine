extends SceneTree
## Plays like a person: starts a franchise, sims, makes moves, leaves, comes back. Presses every button it can find too.
## Start: --script res://tests/play_tests.gd -- <edition> [part/parts]
## Parts share the button pressing, so they can run at the same time.

var bad := 0
var app: Control
var part := 0
var parts := 1
var turn := 0


func check(good: bool, words: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", words])
	bad += int(not good)


func rest() -> void:
	await process_frame
	while not app._playing.is_empty():
		await process_frame
	await process_frame


func _initialize() -> void:
	var edition := OS.get_cmdline_user_args()[0]
	if OS.get_cmdline_user_args().size() > 1:
		part = int(OS.get_cmdline_user_args()[1].get_slice("/", 0))
		parts = int(OS.get_cmdline_user_args()[1].get_slice("/", 1))
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	check(app.world == null, "The game starts on the title screen")
	app.begin(edition.get_slice("_", 0), edition.ends_with("college"), "")
	var w: World = app.world
	var path: String = app.path
	check(FileAccess.file_exists(path), "A new franchise is saved at once")
	app.play()
	await rest()
	check(w.user_played() == 1 and app._shown_name == "Box score", "Play next game plays one game and shows the box score")
	app.back()
	var day := w.today
	app.play("week")
	await rest()
	check(w.today >= day + 6, "Sim one week (%d days)" % (w.today - day))
	await _press_all(edition)
	# Moves.
	if w.college:
		var man: Man = w.recruits[30]
		man.wanted = false
		var before := Season.hours_left(w)
		app.visit("My board")
		man.wanted = true
		man.effort = 10
		check(Season.hours_left(w) == before - 10, "Hours on a recruit count")
	else:
		var man: Man = null
		for one: Man in w.free_agents:
			if one.pay < w.user.budget - w.user.payroll():
				man = one
				break
		var gone: Man = w.user.men.filter(func(one: Man) -> bool: return one != w.user.best())[-1]
		Season.release(w, gone)
		check(not w.user.men.has(gone) and w.free_agents.has(gone), "Releasing a player")
		if man:
			var said := Season.sign_him(w, man)
			check(w.user.men.has(man) and not w.free_agents.has(man), "Signing: " + said)
		var best: Man = w.user.best()
		var other: Club = w.clubs.filter(func(one: Club) -> bool: return one != w.user and not Season._crowded(w, one, best, [best], []))[0]
		var get: Man = other.men.filter(func(one: Man) -> bool: return Shared.worth(one) < Shared.worth(best) * 0.7 and one.pay <= best.pay)[0]
		var answer := Season.trade(w, other, [best], [get])
		check(w.user.men.has(get) and other.men.has(best), "Trade: " + answer)
		check("no" in Season.trade(w, other, [get], [best]).to_lower() or "budget" in Season.trade(w, other, [get], [best]), "They turn down a bad offer")
		Season.tidy(w, w.user)
	app.keep()
	var record := w.user.record()
	var names := w.user.men.map(func(man: Man) -> String: return man.full())
	names.sort()
	app.title()
	await process_frame
	check(app.world == null, "Back to the title screen")
	app.open_file(path)
	w = app.world
	var again := w.user.men.map(func(man: Man) -> String: return man.full())
	again.sort()
	check(w.user.record() == record and names == again, "Continue brings back the same record and players")
	app.play("end")
	await rest()
	check(w.phase == "playoffs", "Sim to the playoffs")
	app.play("end")
	await rest()
	check(w.phase == "awards", "Sim the playoffs")
	var start := w.year
	var seen := {}
	for i in 90:
		if w.phase == "season":
			break
		if not seen.has(w.phase):
			seen[w.phase] = true
			await _press_all(w.phase)
		if w.phase == "draft" and Season.on_clock(w) == w.user:
			Season.take(w, Season.advice(w))
		elif w.phase == "camp":
			Season.tidy(w, w.user)
		app.play()
		await rest()
	check(w.phase == "season" and w.year == start + 1, "The summer ends and %d starts (%s)" % [w.year, ", ".join(seen.keys())])
	# A team may have the first week off.
	for i in 2:
		if w.user_played() == 0:
			app.play()
			await rest()
	check(w.user_played() == 1, "The first game of the new year is played")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	print("%s: %s" % [edition, "ALL GOOD" if bad == 0 else "%d BAD" % bad])
	quit(mini(bad, 1))


## Presses every button of every page once, except the ones that move time or leave.
func _press_all(called: String) -> void:
	turn += 1
	if turn % parts != part:
		return
	var count := 0
	for section in app.sections.size():
		for page in app.sections[section][2].size():
			var number := 0
			while number < 60:
				app.trail.clear()
				app.go(section, page)
				await process_frame
				var all := app.find_children("*", "Button", true, false).filter(func(one: Button) -> bool: return one is Press and one.is_visible_in_tree() and one.title not in ["Save and leave", "Release", "Release him", "Open the folder", "Finish the draft", "Sim ahead", Season.button(app.world)])
				if number >= all.size():
					break
				(all[number] as Press).pressed.emit()
				await process_frame
				number += 1
				count += 1
	check(count > 60, "%s: pressed %d buttons" % [called, count])
