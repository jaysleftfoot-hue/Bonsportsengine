extends SceneTree
## Football games that are watched: a few real snaps, the rest by the odds, and everything must add up in the books.
## After "--": [college=1] [plays=N] [pace=N]

var _bad := 0


func check(what: String, fine: bool, more := "") -> void:
	if not fine:
		_bad += 1
	print("%s %s %s" % ["ok  " if fine else "FAIL", what, more])


func _initialize() -> void:
	var said := {"college": "0", "plays": "5", "pace": "0"}
	for text in OS.get_cmdline_user_args():
		var two := text.split("=")
		if two.size() == 2: said[two[0]] = two[1]
	var w := World.make(Sport.FOOTBALL, said["college"] == "1", "", 23)
	w.user = w.clubs[4]
	while Season.todays_game(w).is_empty():
		Season.step(w)
	var game := Season.todays_game(w)
	check("the game of the week is the user's", w.user in [game["home"], game["away"]])
	var won: int = w.user.won + w.user.lost
	w.live = w.open_play(game, true)
	var on := GridGame.new(w, game, true)
	var director := GridDirector.new(on)
	director.begins = w.live["before"]
	director.wanted = func(_its: Dictionary, odds: Dictionary) -> bool: return said["pace"] == "0" or odds.get("lost", false) or odds.get("gain", 0) >= 30
	var seen := 0
	var last: Array = [0, 0]
	var spot_before: Array = []
	var follows := true
	var began := Time.get_ticks_msec()
	while seen < int(said["plays"]) and not on.over and Time.get_ticks_msec() - began < 75000:
		director.go_on()
		var told := director.take()
		if told.is_empty():
			OS.delay_msec(5)
			continue
		var its: Dictionary = told["now"]
		follows = follows and its["score"] == last and (spot_before.is_empty() or [its["side"], its["spot"], its["down"], its["need"]] == spot_before)
		last = told["score"]
		spot_before = told["next"]
		if told["play"]:
			seen += 1
			check("play %d has its film" % seen, told["play"].film.size() > 60)
	check("plays were shown", seen > 0, str(seen))
	check("every play starts where the last one ended", follows)
	director.finish()
	check("the game is over", on.over and not director.busy())
	w.live["watched"] = true
	Season.step(w)
	check("it counts once", game["played"] and w.user.won + w.user.lost == won + 1)
	check("there is a winner", game["home_score"] != game["away_score"], "%d:%d" % [game["away_score"], game["home_score"]])
	check("nothing is left open", w.live.is_empty())
	var box: Dictionary = w.last_game.get("box", {})
	check("the box score is the same game", is_same(w.last_game, game) and box.has("men"))
	for k in 2:
		var sum := 0
		for points: int in box["line"][k]:
			sum += points
		check("quarters add up", sum == game[["away_score", "home_score"][k]])
	print("ALL GOOD" if _bad == 0 else "%d BAD" % _bad)
	quit(_bad)
