extends SceneTree
## A pro basketball game that is watched: the college game really plays it, and everything must add up in the books here.
## After "--": [whole=1] plays it on the floor and not by the odds, which takes a minute or two. [out=<folder> many=N] only writes
## N games for basketball/tests/measure_guest.gd.

var _bad := 0


func check(what: String, fine: bool, more := "") -> void:
	if not fine:
		_bad += 1
	print("%s %s %s" % ["ok  " if fine else "FAIL", what, more])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var said := {"whole": "0", "out": "", "many": "8"}
	for text in OS.get_cmdline_user_args():
		var two := text.split("=")
		if two.size() == 2: said[two[0]] = two[1]
	var w := World.make(Sport.BASKETBALL, false, "", 23)
	w.user = w.clubs[4]
	Look.now = Look.other(w.edition(), w.user)
	if said["out"] != "":
		for i in int(said["many"]):
			var game := w.games[i * 7]
			var to := FileAccess.open("%s/game_%d.bin" % [said["out"], i], FileAccess.WRITE)
			to.store_var(HoopGuest.pack(w, game))
		quit()
		return
	check("the college game is next to this one", HoopGuest.folder() != "")
	# What goes over.
	var all: Array = []
	for club in w.clubs:
		for man in club.men:
			all.append(HoopGuest.ratings(w, man))
	check("every rating of the other game is filled", all.all(func(one: Dictionary) -> bool: return one.size() == 26 and one.values().min() >= 25 and one.values().max() <= 99), str(all.size()))
	while Season.todays_game(w).is_empty():
		Season.step(w)
	# A game that is watched, one that is left, and one whose window crashes.
	for way: String in ["watched", "left", "crashed"]:
		while Season.todays_game(w).is_empty():
			Season.step(w)
		await _one(w, way, said["whole"] == "1")
	print("ALL GOOD" if _bad == 0 else "%d BAD" % _bad)
	quit(_bad)


func _one(w: World, way: String, whole: bool) -> void:
	var game := Season.todays_game(w)
	var before: int = w.user.won + w.user.lost
	w.live = w.open_play(game, true)
	var sent := HoopGuest.pack(w, game)
	check("%s: both sides come with their crest" % way, sent["sides"].all(func(side: Dictionary) -> bool: return side.has("crest") and side["men"].size() >= 8 and side["men"].size() <= 13))
	for side: Dictionary in sent["sides"]:
		var minutes: float = side["men"].reduce(func(sum: float, man: Dictionary) -> float: return sum + man["minutes"], 0.0)
		check("%s: all the minutes are given" % way, absf(minutes - 240.0) < 6.0, str(minutes))
	var watch := HoopWatch.make(w, game)
	watch.by_odds = way != "left" and not whole
	var told := [false]
	watch.over.connect(func() -> void: told[0] = true)
	root.add_child(watch)
	if way == "left":
		for i in 30:
			await process_frame
	elif way == "crashed":
		for i in 5:
			await process_frame
		OS.kill(watch._its)
	var since := Time.get_ticks_msec()
	while way != "left" and not told[0] and Time.get_ticks_msec() - since < 220000:
		await process_frame
	if way == "watched":
		check("watched: the other game wrote how it ended", FileAccess.file_exists(HoopGuest.FILE + HoopGuest.OUT), "%d ms" % (Time.get_ticks_msec() - since))
	watch.finish_game()
	watch.free()
	w.live["watched"] = true
	Season.step(w)
	check("%s: it counts once" % way, game["played"] and w.user.won + w.user.lost == before + 1)
	check("%s: there is a winner" % way, game["home_score"] != game["away_score"], "%d:%d" % [game["away_score"], game["home_score"]])
	check("%s: nothing is left open" % way, w.live.is_empty() and not FileAccess.file_exists(HoopGuest.FILE) and not FileAccess.file_exists(HoopGuest.FILE + HoopGuest.OUT))
	var box: Dictionary = game.get("box", {})
	check("%s: there is a box score" % way, box.has("men") and box["line"][0].size() == 4 + int(box["extra"]))
	for k in 2:
		var club: Club = game[["away", "home"][k]]
		var points := 0
		for part: int in box["line"][k]:
			points += part
		var own := 0
		var time := 0
		for man in club.men:
			own += int(box["men"].get(man, {}).get("pts", 0))
			time += int(box["men"].get(man, {}).get("sec", 0))
		var score: int = game[["away_score", "home_score"][k]]
		check("%s: quarters and players add up" % way, points == score and own == score, "%d %d %d" % [points, own, score])
		check("%s: five men at a time" % way, absi(time - 5 * (2880 + 300 * int(box["extra"]))) < 40, str(time))
