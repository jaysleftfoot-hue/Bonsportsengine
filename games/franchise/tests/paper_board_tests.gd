extends SceneTree
## Checks the big board and the mock draft in the paper of one game through a whole year.
## Start: --headless --script res://tests/paper_board_tests.gd -- <edition>

var bad := 0


func _initialize() -> void:
	var edition := OS.get_cmdline_user_args()[0]
	var w := World.make(edition.get_slice("_", 0), edition.ends_with("college"), "")
	_look(w, "opening day")
	var seen := {}
	var moved := 0
	var drafted := false
	for guard in 4000:
		var stage := w.phase + ("/draft" if w.drafting else "")
		if not seen.has(stage) or w.phase == "season" and not seen.has(w.today / 35):
			seen[stage] = true
			seen[w.today / 35] = true
			moved += _look(w, "%s, day %d" % [stage, w.today])
		if PaperBoard.drafting(w):
			drafted = true
			for i in 5:
				if Season.on_clock(w) == w.user:
					Season.take(w, Season.advice(w))
				else:
					Season.pick_on(w, 1)
			_look(w, "five picks in")
			Season.finish_draft(w)
			_look(w, "after the draft")
		if w.college and w.trail:
			w.trail.fill_board()
		var before := [w.phase, w.today, w.cursor, w.year]
		Season.next(w)
		if [w.phase, w.today, w.cursor, w.year] == before:
			Season.step(w)
		if w.phase == "season" and seen.has("camp"):
			break
	_look(w, "the next year")
	check(moved > 0, "somebody moved during the season")
	check(w.college or drafted, "the draft came by")
	check(seen.has("camp"), "a whole year went by: %s" % [seen.keys().filter(func(one: Variant) -> bool: return one is String)])
	print("ALL PASSED" if bad == 0 else "%d FAILED" % bad)
	quit(bad)


func _look(w: World, when: String) -> int:
	var luck := w.rng.state
	var began := Time.get_ticks_usec()
	var ranked := PaperBoard.board(w)
	if ranked.is_empty():
		print("      %s: no board" % when)
		check(w.phase != "season" and not w.college, "%s: it may be empty now" % when)
		return 0
	var rows := PaperBoard.mock(w, ranked)
	var took := (Time.get_ticks_usec() - began) / 1000.0
	var moved := 0
	for is_mock: bool in [false, true]:
		var text := PaperBoard.words(w, is_mock, ranked, rows)
		print("      %s: %s | %s" % [when, text[0], text[1]])
		check(not ("%" in text[0] + text[1] or "  " in text[0] + text[1] or "<" in text[0] + text[1]), "%s: the words are whole" % when)
	var names := {}
	for row in rows:
		names[row["name"] + row["plays"] + str(row["man"].town if row["man"] else "")] = true
	for row in ranked:
		moved += int(row["move"] != 0)
	check(names.size() == rows.size(), "%s: nobody is picked twice" % when)
	check(rows.size() == mini(w.clubs.size() if not w.college else PaperBoard.pros(w.sport).size(), rows.size() if PaperBoard.drafting(w) and w.prospects.size() < 40 else 99), "%s: every club has its pick (%d)" % [when, rows.size()])
	check(w.rng.state == luck, "%s: looking changes nothing" % when)
	check(took < 250.0, "%s: in %.0f ms" % [when, took])
	return moved


func check(good: bool, what: String) -> void:
	bad += int(not good)
	print(("PASS  " if good else "FAIL  ") + what)
