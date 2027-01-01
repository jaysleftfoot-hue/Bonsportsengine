extends SceneTree
## Reads the front page of one game's newspaper on every day of a whole year and checks that it is right and makes sense.
## Start: --headless --script res://tests/front_page_tests.gd -- <edition>

var bad := 0
var headlines := {}
var stories := 0
var slowest := 0.0


func _initialize() -> void:
	var edition := OS.get_cmdline_user_args()[0]
	var w := World.make(edition.get_slice("_", 0), edition.ends_with("college"), "")
	var phases := {}
	var fresh := w.year
	_read(w, "opening day")
	for guard in 4000:
		var before := [w.phase, w.today, w.cursor, w.year]
		phases["draft" if w.drafting else w.phase] = true
		if PaperBoard.drafting(w):
			Season.finish_draft(w)
		Season.next(w) if w.phase != "season" and w.phase != "playoffs" or w.drafting else Season.step(w)
		if [w.phase, w.today, w.cursor, w.year] == before:
			Season.step(w)
		_read(w, "%s, day %d" % [w.phase, w.today])
		if w.phase == "season" and w.year > fresh and w.today > 10:
			break
	check(phases.size() >= 5, "every part of the year had a paper: %s" % [phases.keys()])
	check(headlines.size() > stories * 0.45, "%d different headlines for %d games" % [headlines.size(), stories])
	check(slowest < 120.0, "the slowest page was written in %.0f ms" % slowest)
	# An old save comes back with the same story.
	var path := "user://front_page_test.bon"
	var page := PaperDesk.front(w)
	Keeper.save(w, path)
	var again := Keeper.load(path)
	check(PaperDesk.front(again)["headline"] == page["headline"], "the paper is the same after loading")
	DirAccess.remove_absolute(path)
	print("ALL PASSED" if bad == 0 else "%d FAILED" % bad)
	quit(bad)


func _read(w: World, when: String) -> void:
	var luck := w.rng.state
	var began := Time.get_ticks_usec()
	var page := PaperDesk.front(w)
	var took := (Time.get_ticks_usec() - began) / 1000.0
	if took > slowest:
		slowest = took
		began = Time.get_ticks_usec()
		PaperDesk._leaders(w)
		print("      %s: %.0f ms, leaders %.0f ms" % [when, took, (Time.get_ticks_usec() - began) / 1000.0])
	if w.rng.state != luck:
		check(false, "%s: looking changed the luck" % when)
	var text: Array = [page["headline"], page["subhead"], page["caption"]] + page["paragraphs"] + page["strip"]
	for one: String in text:
		for wrong: String in ["{", "}", "%", "  ", "<", "..", " ,", " a eight", "(1 more weeks", "null"]:
			if wrong in one:
				check(false, "%s: '%s' in: %s" % [when, wrong, one])
		if _eleven.search(one):
			check(false, "%s: 'a 11' in: %s" % [when, one])
		if one.strip_edges() == "" and one != page["caption"]:
			check(false, "%s: an empty line in %s" % [when, text])
	if page["man"] == null:
		check(false, "%s: nobody in the picture" % when)
	var game: Dictionary = page["game"]
	if not game.is_empty():
		var key := "%d/%d" % [w.year, int(game["day"])]
		if not headlines.values().has(key) and not _told.has(key):
			_told[key] = true
			stories += 1
			headlines[page["headline"]] = key
			if stories % 12 == 1:
				print("      %s\n        %s\n        %s" % [page["headline"], page["subhead"], "\n        ".join(page["paragraphs"])])
	elif _told.get("last", "") != page["headline"]:
		_told["last"] = page["headline"]
		print("      [%s] %s\n        %s\n        %s" % [when, page["headline"], page["subhead"], "\n        ".join(page["paragraphs"])])


var _told := {}
## "a 11-2 win" is wrong, "a 118-105 win" is right.
var _eleven := RegEx.create_from_string(" a (11|18|8\\d?)\\b")


func check(good: bool, what: String) -> void:
	bad += int(not good)
	if good or bad < 15:
		print(("PASS  " if good else "FAIL  ") + what)
