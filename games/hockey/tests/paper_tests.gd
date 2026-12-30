extends "res://tests/test_base.gd"
## Checks the newspaper: the stories it finds, the words it writes, the AI writer's checks, and that it changes
## nothing about the games. Run from the project folder with:
##   godot --headless --path . --script res://tests/paper_tests.gd [-- part]
## Parts: stories, words, edges, same, saving, checker, variety, cup, v2. Without one, all of them run.

const BAD_MARKS: Array[String] = ["{", "}", "[", "]", "<", ">", "|", "  ", "null", "Null", " ,", " .", "..", ",,", " ;", "%", "the the ", " a a ", " an an ", "''", "()", " 's", "\t"]

var _repeat := RegEx.create_from_string("\\b(\\p{L}+) \\1\\b")
var _decimal := RegEx.create_from_string(" \\.\\d")
var _article := RegEx.create_from_string("\\b[Aa] ([aeio]\\p{L}*|8\\d*|11|18)\\b")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var only := args[0] if args.size() > 0 else ""
	var config := "user://paper.cfg"
	var kept := FileAccess.get_file_as_string(config) if FileAccess.file_exists(config) else ""
	DirAccess.remove_absolute(config)
	for part: Array in [["stories", _test_stories], ["edges", _test_edges], ["words", _test_words], ["variety", _test_variety], ["same", _test_same_results],
			["saving", _test_saving], ["checker", _test_checker], ["cup", _test_cup], ["v2", _test_v2], ["v3", _test_v3]]:
		if only == "" or only == part[0]:
			await (part[1] as Callable).call()
	Newsroom.switched_off = false
	Newsroom.collector = null
	DirAccess.remove_absolute(config)
	if kept != "":
		FileAccess.open(config, FileAccess.WRITE).store_string(kept)
	_finish()


# --- Fact sheets made by hand ---

## A game's fact sheet from a list of goals: [period, seconds, side, scorer, strength, empty net, assist...].
## Players are named by letters. `more` is laid over the sheet.
func _sheet(goals: Array, more := {}) -> Dictionary:
	var facts := {
		"kind": "game", "year": 2026, "day": int(more.get("day", 40)), "iso": "2026-11-18", "date": "Wednesday, November 18, 2026", "season": "2026-27", "league": "Test League",
		"side": 0, "periods": 3, "period_seconds": 1200, "decided": "REG", "goals": [0, 0], "playoff": false, "title": "Test Cup",
		"players": {}, "stories": [], "h2h": [1, 0], "season_games": 82, "by_period": [[0, 0, 0], [0, 0, 0]], "scoring": [],
		"shots": more.get("shots", [30, 28]),
		"teams": [_team("HOM", "Halifax", "Breakers", "W1", 6), _team("AWY", "Quebec", "Royals", "L1", 12)],
		"goalies": [["hg"], ["ag"]], "penalties": [[], []], "stars": [], "hurt": [], "back": [], "streaks": {},
		"stats": [{"pp": 3, "ppg": 0, "hits": 20, "blocks": 10, "faceoffs": 30, "pim": 6}, {"pp": 3, "ppg": 0, "hits": 20, "blocks": 10, "faceoffs": 28, "pim": 6}],
		"table": [{"place": 1, "name": "Breakers", "gp": 20, "record": "12-6-2", "points": 26, "own": true}], "table_title": "Atlantic",
		"next": {"city": "Montréal", "name": "Voyageurs", "home": false, "date": "Friday, November 20, 2026", "record": "10-8-2", "playoff": false, "days": 2},
		"last_game": false,
	}
	var players: Dictionary = facts["players"]
	for goal: Array in goals:
		var side := int(goal[2])
		facts["goals"][side] += 1
		while (facts["by_period"][0] as Array).size() < int(goal[0]):
			for each in 2:
				(facts["by_period"][each] as Array).append(0)
		facts["by_period"][side][int(goal[0]) - 1] += 1
		var helpers: Array = goal.slice(6)
		for index in helpers.size() + 1:
			var key := str(goal[3]) if index == 0 else str(helpers[index - 1])
			if not players.has(key):
				players[key] = _skater(key, side)
			players[key]["g" if index == 0 else "a"] += 1
		(facts["scoring"] as Array).append({"period": goal[0], "time": goal[1], "side": side, "scorer": str(goal[3]), "assists": helpers, "strength": goal[4], "empty": goal[5],
			"home": facts["goals"][0], "away": facts["goals"][1]})
	for key: String in players:
		for total: String in ["season_g", "career_g"]:
			players[key][total] = 15 + int(players[key]["g"])
		players[key]["career_p"] = 61 + int(players[key]["g"]) + int(players[key]["a"])
	for side in 2:
		var against := int(facts["goals"][1 - side])
		var won := int(facts["goals"][side]) > against
		players["hg" if side == 0 else "ag"] = _skater("hg" if side == 0 else "ag", side).merged({"position": "G", "sv": int(facts["shots"][1 - side]) - against, "ga": against, "w": int(won), "so": int(won and against == 0),
			"minutes": 60, "season_w": 9, "season_so": 2, "career_w": 77, "career_so": 6})
	for key: String in more:
		facts[key] = more[key]
	if more.has("decided") and more["decided"] == "SO":
		facts["goals"][int(more.get("so_winner", 0))] += 1
	facts["stars"] = players.keys().slice(0, 3)
	return facts


func _team(id: String, city: String, name: String, before: String, place: int) -> Dictionary:
	return {"id": id, "city": city, "name": name, "color": "0b5d73", "color2": "f2b134", "conference": "Eastern", "division": "Atlantic", "record": "12-6-2", "gp": 20, "points": 26,
		"place": place, "teams": 32, "overall": 75, "before": before, "after": before, "letter": "W", "diff": 5}


func _skater(key: String, side: int) -> Dictionary:
	var names := {"a": ["Antoine", "Cloutier"], "b": ["Sébastien", "Côté-Lācis"], "c": ["Graham", "Calder"], "d": ["Jesse", "Wells"], "e": ["Mats", "O'Reilly"], "f": ["Ty", "Van der Berg"],
		"hg": ["Kevin", "Hagen"], "ag": ["Nathan", "Penner"]}
	var name: Array = names.get(key, ["Player", key.to_upper() + "son"])
	return {"first": name[0], "last": name[1], "position": "C", "number": 9, "age": 26, "side": side, "rookie": false, "g": 0, "a": 0, "s": 3, "pim": 0,
		"season_g": 15, "season_a": 20, "season_gp": 20, "career_g": 15, "career_p": 61, "career_gp": 233}


func _tags(facts: Dictionary) -> Array:
	return Storylines.detect(facts).map(func(story: Dictionary) -> String: return story["tag"])


func _story(facts: Dictionary, tag: String) -> Dictionary:
	for story in Storylines.detect(facts):
		if story["tag"] == tag:
			return story
	return {}


const EV := "EV"
## Home wins 3-2 in regulation with nothing special about it.
const PLAIN: Array = [[1, 300, 0, "a", EV, false, "b"], [1, 900, 1, "d", EV, false], [2, 400, 0, "c", EV, false, "a"], [2, 700, 1, "e", EV, false, "d"], [3, 500, 0, "b", EV, false]]


func _test_stories() -> void:
	var seen := {}
	var expect := func(tag: String, facts: Dictionary, what: String) -> void:
		seen[tag] = true
		_check(tag in _tags(facts), what)
	_check(_tags(_sheet(PLAIN)) == ["rivalry", "result"], "a plain 3-2 win between division rivals has no other story (%s)" % [_tags(_sheet(PLAIN))])
	seen["rivalry"] = true
	seen["result"] = true
	var comeback := _sheet([[1, 100, 1, "d", EV, false], [1, 500, 1, "e", EV, false], [2, 300, 0, "a", EV, false], [3, 200, 0, "b", EV, false], [3, 600, 0, "c", EV, false]])
	expect.call("comeback", comeback, "two goals down and winning is a comeback")
	_check(int(_story(comeback, "comeback")["deficit"]) == 2 and int(_story(comeback, "comeback")["period"]) == 1 and _story(comeback, "comeback")["at_score"] == [0, 2], "the comeback knows how far behind and when")
	var late := _sheet([[2, 100, 1, "d", EV, false], [3, 300, 0, "a", EV, false], [3, 500, 0, "b", EV, false]])
	_check(bool(_story(late, "comeback").get("late", false)), "behind after two periods and winning is a late comeback")
	expect.call("blowout", _sheet([[1, 1, 0, "a", EV, false], [1, 200, 0, "b", EV, false], [2, 1, 0, "c", EV, false], [2, 300, 0, "a", EV, false], [3, 5, 0, "b", EV, false]]), "winning by five is a blowout")
	expect.call("shutout", _sheet([[1, 100, 0, "a", EV, false], [3, 100, 0, "b", EV, false]]), "a 2-0 win is a shutout")
	expect.call("hat_trick", _sheet(PLAIN + [[3, 800, 0, "b", EV, false], [3, 900, 0, "b", EV, false]]), "three goals are a hat trick")
	expect.call("hat_trick", _sheet([[1, 1, 1, "d", EV, false], [2, 1, 1, "d", EV, false], [3, 1, 1, "d", EV, false], [3, 100, 0, "a", EV, false], [3, 200, 0, "a", EV, false], [3, 300, 0, "b", EV, false], [3, 400, 0, "c", EV, false]]), "a hat trick in a loss is still found")
	expect.call("big_night", _sheet(PLAIN + [[3, 800, 0, "c", EV, false, "a", "b"]]), "three points are a big night")
	var overtime := _sheet(PLAIN.slice(0, 4) + [[4, 130, 0, "b", EV, false]], {"decided": "OT"})
	expect.call("overtime", overtime, "a goal in overtime")
	_check(_story(overtime, "overtime")["scorer"] == "b" and int(_story(overtime, "overtime")["time"]) == 130, "the overtime story names the scorer and the time")
	expect.call("shootout", _sheet(PLAIN.slice(0, 4), {"decided": "SO", "so_winner": 1}), "a shootout")
	_check(int(_story(_sheet(PLAIN.slice(0, 4), {"decided": "SO", "so_winner": 1}), "shootout")["side"]) == 1, "the shootout story belongs to its winner")
	expect.call("late_winner", _sheet(PLAIN.slice(0, 4) + [[3, 1150, 0, "b", EV, false]]), "a winner in the last minute")
	_check(not "late_winner" in _tags(_sheet(PLAIN)), "a winner at 8:20 of the third is not late")
	expect.call("goalie_duel", _sheet([[2, 100, 0, "a", EV, false]], {"shots": [33, 31]}), "1-0 with thirty saves each is a goaltenders' duel")
	expect.call("stolen", _sheet(PLAIN, {"shots": [22, 41]}), "winning while outshot 41-22 is a stolen game")
	var power := _sheet([[1, 300, 0, "a", "PP", false], [2, 300, 0, "b", "PP", false], [3, 1, 1, "d", EV, false]])
	power["stats"][0]["ppg"] = 2
	expect.call("special_teams", power, "two power-play goals in a one-goal win")
	_check(_story(power, "special_teams")["how"] == "power_play", "it is a power-play story")
	var short := _sheet([[1, 300, 1, "d", EV, false], [2, 300, 0, "a", EV, false], [3, 1, 0, "b", "SH", false]])
	_check(_story(short, "special_teams").get("how", "") == "short_handed", "a short-handed winner is a special-teams story")
	var kill := _sheet(PLAIN)
	kill["stats"][1]["pp"] = 6
	_check(_story(kill, "special_teams").get("how", "") == "penalty_kill", "killing six penalties in a one-goal win is one too")
	var upset := _sheet(PLAIN)
	upset["teams"][0].merge({"place": 28, "points": 14}, true)
	upset["teams"][1].merge({"place": 2, "points": 31}, true)
	expect.call("upset", upset, "28th beating 2nd is an upset")
	_check(not "upset" in _tags(_sheet(PLAIN)), "6th beating 12th is not")
	for entry: Array in [["win_streak", 0, "after", "W5"], ["streak_snapped", 0, "before", "L4"], ["streak_ended", 1, "before", "W6"], ["losing_streak", 1, "after", "L5"]]:
		var streak := _sheet(PLAIN)
		streak["teams"][entry[1]][entry[2]] = entry[3]
		expect.call(entry[0], streak, "%s: %s %s for the %s" % [entry[0], entry[3], entry[2], "winner" if entry[1] == 0 else "loser"])
		_check(int(_story(streak, entry[0])["games"]) == int(str(entry[3]).substr(1)) and int(_story(streak, entry[0])["side"]) == entry[1], "    and it knows the length and the team")
	for entry: Array in [["point_streak", {"points": 7, "goals": 1, "wins": 0}, "a"], ["goal_streak", {"points": 4, "goals": 4, "wins": 0}, "a"], ["goalie_streak", {"points": 0, "goals": 0, "wins": 5}, "hg"]]:
		expect.call(entry[0], _sheet(PLAIN, {"streaks": {entry[2]: entry[1]}}), "%s from the desk's counts" % entry[0])
	var first := _sheet(PLAIN)
	first["players"]["c"].merge({"career_g": 1, "career_p": 1, "career_gp": 3, "rookie": true, "age": 20}, true)
	var veteran := _sheet(PLAIN)
	veteran["players"]["c"].merge({"career_g": 1, "career_p": 1, "career_gp": 3, "age": 31}, true)
	_check(not "milestone" in _tags(veteran), "a veteran's first goal in a new league is not called the first of his career")
	expect.call("milestone", first, "a first career goal is a milestone")
	_check(_story(first, "milestone")["what"] == "first_goal", "    of the right kind")
	for entry: Array in [["goals", {"career_g": 100}, "b"], ["points", {"career_p": 301, "career_g": 40}, "a"], ["games", {"career_gp": 500}, "d"], ["season_goals", {"season_g": 30}, "c"],
			["first_win", {"career_w": 1, "age": 22}, "hg"], ["wins", {"career_w": 200}, "hg"], ["first_point", {"career_p": 2, "career_g": 0, "age": 20}, "d"]]:
		var mark := _sheet(PLAIN)
		mark["players"][entry[2]].merge(entry[1], true)
		_check(Storylines.detect(mark).any(func(story: Dictionary) -> bool: return story["tag"] == "milestone" and story["what"] == entry[0] and story["player"] == entry[2]), "milestone: %s" % entry[0])
	var rookie := _sheet(PLAIN)
	rookie["players"]["a"]["rookie"] = true
	expect.call("rookie_night", rookie, "a rookie with two points")
	var race := {"in": false, "out": false, "place": 8, "spots": 8, "gap": 2, "group": "Eastern", "new_in": false, "new_out": false}
	expect.call("race", _sheet(PLAIN, {"race": [race, race.merged({"place": 9, "gap": -2}, true)]}), "two teams near the playoff line")
	expect.call("clinch", _sheet(PLAIN, {"race": [race.merged({"in": true, "new_in": true}, true), race]}), "a team that just clinched")
	expect.call("eliminated", _sheet(PLAIN, {"race": [race, race.merged({"out": true, "new_out": true}, true)]}), "a team that was just eliminated")
	expect.call("injury", _sheet(PLAIN, {"hurt": [{"player": "c", "what": "knee injury", "days": 30}]}), "a player hurt for a month")
	expect.call("return", _sheet(PLAIN, {"back": [{"player": "c", "days": 21}]}), "a player back after three weeks")
	var opener := _sheet(PLAIN)
	opener["teams"][0]["gp"] = 1
	opener["teams"][1]["gp"] = 1
	expect.call("opener", opener, "the first game of the season")
	_check(not "upset" in _tags(opener) and not "win_streak" in _tags(opener), "    without streaks or standings stories")
	expect.call("finale", _sheet(PLAIN, {"last_game": true}), "the last game of the season")
	expect.call("tie", _sheet(PLAIN.slice(0, 4)), "a 2-2 tie")
	_check(_tags(_sheet(PLAIN.slice(0, 4)))[0] == "tie" and int(Storylines.summary(_sheet(PLAIN.slice(0, 4)))["winner"]) == -1, "    which leads and has no winner")
	var series := {"round": "Conference finals", "final": false, "game": 5, "best_of": 7, "wins": [3, 2], "over": false}
	var playoff := _sheet(PLAIN, {"playoff": true, "series": series})
	expect.call("series_state", playoff, "a playoff game that does not end the series")
	_check(_story(playoff, "series_state")["state"] == "brink", "3-2 after five is one win away")
	for entry: Array in [[[1, 0], 1, "opener"], [[2, 2], 4, "tied"], [[2, 1], 3, "lead"], [[1, 3], 4, "alive"], [[1, 2], 3, "closer"]]:
		_check(_story(_sheet(PLAIN, {"playoff": true, "series": series.merged({"wins": entry[0], "game": entry[1]}, true)}), "series_state")["state"] == entry[2], "series at %s is \"%s\"" % [entry[0], entry[2]])
	expect.call("series_won", _sheet(PLAIN, {"playoff": true, "series": series.merged({"wins": [4, 2], "game": 6, "over": true}, true)}), "the game that wins a series")
	_check(bool(_story(_sheet(PLAIN, {"playoff": true, "series": series.merged({"wins": [4, 0], "game": 4, "over": true}, true)}), "series_won")["sweep"]), "4-0 is a sweep")
	expect.call("champion", _sheet(PLAIN, {"playoff": true, "series": series.merged({"wins": [4, 3], "game": 7, "over": true, "final": true, "round": "Final"}, true)}), "the game that wins the final")
	_check(not "milestone" in _tags(_sheet(PLAIN, {"playoff": true, "series": series})) and not "rivalry" in _tags(playoff), "playoff games have no regular-season milestones")
	var missing := Storylines.TAGS.filter(func(tag: String) -> bool: return not seen.has(tag))
	_check(missing.is_empty(), "every story has a test (%s)" % [missing])
	var order := Storylines.detect(_sheet(PLAIN + [[3, 800, 0, "b", EV, false], [3, 900, 0, "b", EV, false]]))
	_check(order[0]["tag"] == "hat_trick" and order[-1]["tag"] == "result", "stories come biggest first")


# --- Reading what the writer wrote ---

## Everything wrong with an article's text, as short notes.
func _faults(text: Dictionary, with_notes := true) -> Array[String]:
	var faults: Array[String] = []
	var pieces: Array = [text.get("headline", ""), text.get("subhead", "")]
	pieces.append_array(text.get("paragraphs", []))
	if with_notes:
		pieces.append_array(text.get("notes", []))
		for list: Array in (text.get("briefs", {}) as Dictionary).values():
			pieces.append_array(list)
	if str(text.get("headline", "")).strip_edges() == "":
		faults.append("no headline")
	if (text.get("paragraphs", []) as Array).size() < 2:
		faults.append("fewer than two paragraphs")
	for index in pieces.size():
		var piece := str(pieces[index])
		for mark in BAD_MARKS:
			if piece.contains(mark) and not (mark == " ." and _decimal.search(piece) and piece.count(" .") == _decimal.search_all(piece).size()):
				faults.append("\"%s\" in: %s" % [mark, piece])
		if index >= 2 and piece.strip_edges() == "":
			faults.append("an empty paragraph")
		if piece != "" and piece.left(1) != piece.left(1).to_upper():
			faults.append("no capital: %s" % piece.left(40))
		if index >= 2 and index < 2 + (text.get("paragraphs", []) as Array).size() and not piece.right(1) in [".", "!", "?"] and not piece.right(2) in [".\"", "?\"", "!\""]:
			faults.append("no full stop: %s" % piece.right(40))
		var twice := _repeat.search(piece)
		if twice and not twice.get_string(1).to_lower() in ["had", "that"]:
			faults.append("\"%s\" twice in: %s" % [twice.get_string(1), piece])
		var wrong := _article.search(piece)
		if wrong and not wrong.get_string(1).begins_with("one") and not wrong.get_string(1).begins_with("eu") and not wrong.get_string(1).begins_with("uni"):
			faults.append("a/an: %s" % piece.substr(maxi(wrong.get_start() - 20, 0), 60))
	return faults


func _test_edges() -> void:
	var writer := ProceduralWriter.new()
	var show := func(facts: Dictionary) -> Dictionary:
		facts["stories"] = Storylines.detect(facts)
		return writer.write(facts)
	var cases := {
		"a plain win": _sheet(PLAIN),
		"0-0 and a shootout": _sheet([], {"decided": "SO", "so_winner": 1, "shots": [31, 29]}),
		"a 0-0 tie": _sheet([], {}),
		"a 1-0 overtime game": _sheet([[4, 200, 1, "d", EV, false]], {"decided": "OT"}),
		"triple overtime": _sheet(PLAIN.slice(0, 4) + [[6, 700, 0, "b", EV, false]], {"decided": "OT", "playoff": true, "series": {"round": "Final", "final": true, "game": 7, "best_of": 7, "wins": [4, 3], "over": true}}),
		"an empty-net goal": _sheet(PLAIN + [[3, 1170, 0, "a", EV, true]]),
		"two periods": _sheet([[1, 300, 0, "a", EV, false], [2, 900, 1, "d", EV, false], [2, 1000, 0, "b", EV, false]], {"periods": 2, "by_period": [[0, 0], [0, 0]]}),
		"a twelve-goal game": _sheet(PLAIN + PLAIN + [[3, 1100, 1, "e", EV, false], [3, 1190, 1, "e", "PP", false]]),
		"no next game": _sheet(PLAIN, {"next": {}, "last_game": true}),
	}
	var pulled := _sheet(PLAIN)
	pulled["goalies"][1] = ["ag", "f"]
	pulled["players"]["f"] = _skater("f", 1).merged({"position": "G", "sv": 5, "ga": 1, "w": 0, "so": 0, "minutes": 20, "season_w": 1, "season_so": 0, "career_w": 4, "career_so": 0})
	cases["a goalie pulled for his backup"] = pulled
	var shared := _sheet([[2, 100, 0, "a", EV, false], [3, 100, 0, "b", EV, false]], {"shots": [30, 25]})
	shared["goalies"][0] = ["hg", "f"]
	shared["players"]["f"] = pulled["players"]["f"].merged({"side": 0, "sv": 10, "ga": 0}, true)
	cases["a shutout shared by two goalies"] = shared
	var names := _sheet(PLAIN)
	names["teams"][0].merge({"city": "St. John's", "name": "Sea Dogs of the North"}, true)
	names["teams"][1].merge({"city": "Trois-Rivières", "name": "Wild"}, true)
	names["players"]["a"].merge({"first": "", "last": "Pelé"}, true)
	names["players"]["b"].merge({"first": "Jean-François", "last": "Ross"}, true)
	names["players"]["d"].merge({"first": "José", "last": "Ross"}, true)
	cases["odd names: no first name, the same last name twice, a team without an s"] = names
	var bare := _sheet(PLAIN)
	bare["teams"][0].merge({"city": "", "name": "Wanderers"}, true)
	bare["teams"][1].merge({"city": "Springfield", "name": "", "division": ""}, true)
	cases["a team without a city and one without a name"] = bare
	for what: String in cases:
		var text: Dictionary = show.call(cases[what])
		var faults := _faults(text)
		_check(faults.is_empty(), "%s reads cleanly%s" % [what, "" if faults.is_empty() else ": " + "; ".join(faults.slice(0, 3))])
	var extra: Dictionary = show.call(_sheet(PLAIN.slice(0, 4) + [[4, 130, 0, "b", EV, false]], {"decided": "OT"}))
	_check(str(extra["paragraphs"][0]).contains("Côté-Lācis") and (str(extra["headline"]) + str(extra["paragraphs"][0])).contains("overtime"), "an overtime game opens with the player who won it (%s)" % extra["headline"])
	var last_minute: Dictionary = show.call(_sheet(PLAIN.slice(0, 4) + [[3, 1150, 0, "b", EV, false]]))
	_check(str(last_minute["paragraphs"][0]).contains("Côté-Lācis"), "a late winner opens with its scorer (%s)" % last_minute["headline"])
	var blank: Dictionary = show.call(cases["0-0 and a shootout"])
	_check(str(blank["headline"]).contains("shootout") and " ".join(blank["paragraphs"]).contains("1-0"), "a scoreless shootout game says so and gives the score (%s)" % blank["headline"])
	var both: Dictionary = show.call(cases["odd names: no first name, the same last name twice, a team without an s"])
	var whole := " ".join(both["paragraphs"])
	# The winner is always told; the other Ross only when his goal mattered to its phase. Neither is ever a bare "Ross".
	_check(whole.contains("Jean-François Ross") and not whole.replace("Jean-François Ross", "").replace("José Ross", "").contains("Ross"), "two players called Ross always get their first names")
	_check(whole.contains("the Sea Dogs of the North") and whole.contains("the Wild"), "long team names and names without an s are used as they are")
	var final: Dictionary = show.call(cases["triple overtime"])
	_check((" ".join(final["paragraphs"]) + final["headline"]).contains("Test Cup") and " ".join(final["paragraphs"]).contains("triple overtime"), "a final won in triple overtime names the cup and the overtime (%s)" % final["headline"])
	var first: Dictionary = _sheet(PLAIN)
	first["teams"][0].merge({"gp": 1, "before": "", "after": "W1", "record": "1-0-0"}, true)
	first["teams"][1].merge({"gp": 1, "before": "", "after": "L1", "record": "0-1-0"}, true)
	var opening: Dictionary = show.call(first)
	_check(not " ".join(opening["paragraphs"]).contains("in the league") and _faults(opening).is_empty(), "the first game of a season leaves the standings out")
	_check(writer.write(cases["a plain win"]) == writer.write(cases["a plain win"]), "the same fact sheet gives the same article")
	var loaded: Dictionary = JSON.parse_string(JSON.stringify(cases["a twelve-goal game"]))
	_check(ProceduralWriter.new().write(loaded) == ProceduralWriter.new().write(cases["a twelve-goal game"]), "and so does a sheet that was saved and loaded")


## Plays whole seasons, writes an article for every game and every week, and reads them all.
func _test_words() -> void:
	var sheets: Array = []
	var weeks: Array = []
	Newsroom.collector = sheets
	var odd_rules := {"periods": 2, "shootout": false, "overtime_minutes": 0, "games_per_team": 30, "playoff_best_of": 3, "championship_name": "Founders' Trophy"}
	for round: Array in [[_new_league(11), 400], [_league_of(10, 12, odd_rules), 400]]:
		var league: League = round[0]
		league.user_team = league.teams[3]
		if league.teams.size() == 10:
			league.teams[0].name = "Wild"
			league.teams[1].city = "Saint-Jean-sur-Richelieu"
			league.teams[1].name = "Flying Fathers"
			league.teams[4].city = ""
		SeasonCycle.let_assistant_handle(league)
		SeasonCycle.advance(league)
		while league.has_games_left() or league.phase == League.SEASON:
			if not league.has_games_left():
				SeasonCycle.advance(league)
				continue
			league.sim_day()
			var week := league.paper.latest("week")
			if not week.is_empty() and not weeks.has(week):
				weeks.append(week)
		_check(league.paper.editions.size() <= Newsroom.GAMES_KEPT + Newsroom.WEEKS_KEPT, "a season leaves %d editions in the archive" % league.paper.editions.size())
	Newsroom.collector = null
	var desk := Newsroom.new()
	var writer := ProceduralWriter.new(desk)
	var faults := {}
	var checker := {}
	var leads := {}
	var led := {}
	var words := 0
	var longest := 0
	var start := Time.get_ticks_usec()
	var texts: Array = []
	for facts: Dictionary in sheets + weeks.map(func(edition: Dictionary) -> Dictionary: return edition["facts"]):
		texts.append(writer.write(facts))
	var spent := (Time.get_ticks_usec() - start) / 1000.0
	for index in texts.size():
		var text: Dictionary = texts[index]
		var facts: Dictionary = sheets[index] if index < sheets.size() else weeks[index - sheets.size()]["facts"]
		for fault in _faults(text):
			faults[fault if fault.contains(" in: ") else "%s (%s)" % [fault, text["headline"]]] = true
		for problem in FactCheck.problems(text, facts):
			if not problem.begins_with("It is ") and not checker.has(problem):
				checker[problem] = "%s | %s" % [text["headline"], " ".join(text["paragraphs"])]
		var count := " ".join(text["paragraphs"]).split(" ").size()
		words += count
		longest = maxi(longest, count)
		if index < sheets.size():
			var tag := str(facts["stories"][0]["tag"])
			leads[tag] = int(leads.get(tag, 0)) + 1
			if text["lead"] == tag:
				led[tag] = int(led.get(tag, 0)) + 1
	print("      %d game articles and %d weekly ones, %.2f ms each, %d words on average, %d at most" % [sheets.size(), weeks.size(), spent / texts.size(), words / texts.size(), longest])
	print("      top stories: ", leads)
	var passed_over: Array = []
	for tag: String in leads:
		if int(led.get(tag, 0)) < int(leads[tag]):
			passed_over.append("%s %d of %d" % [tag, int(leads[tag]) - int(led.get(tag, 0)), leads[tag]])
	print("      top stories the article did not open with: ", passed_over)
	# Streaks, injuries and the like are only ever told further down, so the next story opens those articles.
	_check(leads.keys().all(func(tag: String) -> bool: return not Phrasebook.PHRASES.has(tag + ".lead") or int(led.get(tag, 0)) * 10 >= int(leads[tag]) * 9),
		"the article opens with the top story at least nine times in ten, for every kind that can open one")
	_check(texts.size() > 1500, "more than 1500 articles were written (%d)" % texts.size())
	_check(faults.is_empty(), "none has an empty slot, a doubled word or broken grammar marks%s" % ["" if faults.is_empty() else " (%d kinds): %s" % [faults.size(), "\n        ".join(faults.keys().slice(0, 30))]])
	_check(checker.is_empty(), "every standard article passes the fact check made for the AI writer%s" % ["" if checker.is_empty() else " (%d kinds): %s" % [checker.size(), "\n        ".join(checker.keys().slice(0, 12).map(func(key: String) -> String: return "%s IN %s" % [key, checker[key]]))]])
	_check(longest <= 420, "no article runs past 420 words")
	var found := {}
	for facts: Dictionary in sheets:
		for story: Dictionary in facts["stories"]:
			found[story["tag"]] = true
	var never := Storylines.TAGS.filter(func(tag: String) -> bool: return not found.has(tag))
	print("      stories that never came up in these seasons: ", never)
	_check(never.size() <= 4, "nearly every kind of story came up by itself")


## The same kind of game two hundred times over must not read the same.
func _test_variety() -> void:
	var sheets: Array = []
	Newsroom.collector = sheets
	for seed: int in [21, 22]:
		var league := _new_league(seed)
		league.user_team = league.teams[0]
		SeasonCycle.let_assistant_handle(league)
		SeasonCycle.advance(league)
		while league.has_games_left():
			league.sim_day()
	Newsroom.collector = null
	for kind: String in ["result", "comeback", "overtime", "shutout"]:
		var same: Array = sheets.filter(func(facts: Dictionary) -> bool: return facts["stories"][0]["tag"] == kind).slice(0, 200)
		var desk := Newsroom.new()
		var writer := ProceduralWriter.new(desk)
		var headlines := {}
		var shapes := {}
		var sentences := {}
		var total := 0
		var openings := {}
		for facts: Dictionary in same:
			var text := writer.write(facts)
			headlines[text["headline"]] = true
			shapes[_shape(str(text["headline"]), facts)] = true
			openings[_shape(str(text["paragraphs"][0]).get_slice(". ", 0), facts)] = true
			for paragraph: String in text["paragraphs"]:
				for sentence in paragraph.split(". "):
					total += 1
					sentences[sentence] = int(sentences.get(sentence, 0)) + 1
		var repeated := 0
		var worst: Array = []
		for sentence: String in sentences:
			repeated += int(sentences[sentence]) - 1
			if int(sentences[sentence]) > 2:
				worst.append("%dx %s" % [sentences[sentence], sentence])
		if not worst.is_empty():
			print("        most repeated: ", "; ".join(worst.slice(0, 8)))
		print("      %s: %d games, %d different headlines (%d shapes once names and numbers are taken out), %d different opening shapes, %d of %d sentences word for word the same as another" % [
			kind, same.size(), headlines.size(), shapes.size(), openings.size(), repeated, total])
		_check(headlines.size() >= same.size() - same.size() / 40, "%d \"%s\" games have %d different headlines" % [same.size(), kind, headlines.size()])
		_check(shapes.size() >= mini(same.size() / 8, 12), "    in %d shapes" % shapes.size())
		# One in ten, not one in twelve as before the second writer: what people say after a game is short and comes round again.
		_check(repeated <= total / 10, "    and %d of %d sentences are repeated" % [repeated, total])


## A text with its names and numbers taken out, to compare how two are built.
func _shape(text: String, facts: Dictionary) -> String:
	for team: Dictionary in facts["teams"]:
		for word: String in [team["name"], team["city"]]:
			if word != "":
				text = text.replace(word, "T")
	for key: String in facts["players"]:
		for word: String in ["%s %s" % [facts["players"][key]["first"], facts["players"][key]["last"]], facts["players"][key]["last"]]:
			if word.strip_edges() != "":
				text = text.replace(word, "P")
	text = RegEx.create_from_string("\\d+").sub(text, "N", true)
	for word in PaperText.DAYS + PaperText.NUMBERS + PaperText.ORDINALS:
		text = text.replace(word, "N")
	return text


# --- The league must not notice ---

static func _without_paper(league: League) -> String:
	var data := league.to_dict()
	data.erase("paper")
	return JSON.stringify(data, "", true, true)


func _test_same_results() -> void:
	var with := _new_league(5)
	var without := _new_league(5)
	for league: League in [with, without]:
		league.user_team = league.teams[2]
		SeasonCycle.let_assistant_handle(league)
		SeasonCycle.advance(league)
	var times: Array[int] = []
	for league: League in [with, without]:
		Newsroom.switched_off = league == without
		var start := Time.get_ticks_msec()
		league.sim_until(45)
		times.append(Time.get_ticks_msec() - start)
		if league == with:
			for edition in league.paper.editions:
				league.paper.read(edition)
	Newsroom.switched_off = false
	print("      45 days: %d ms with the paper, %d ms without" % times)
	_check(not with.paper.editions.is_empty() and without.paper.editions.is_empty(), "one league has papers (%d) and the other has none" % with.paper.editions.size())
	_check(_without_paper(with) == _without_paper(without), "everything else is the same after 45 days: results, stats, news and the league's luck")
	_check(with.rng.state == without.rng.state and with.luck.state == without.luck.state, "    including both random streams")
	var off := _league_of(8, 6, {"newspaper": false})
	off.user_team = off.teams[0]
	SeasonCycle.let_assistant_handle(off)
	SeasonCycle.advance(off)
	off.sim_until(20)
	_check(off.paper.editions.is_empty() and off.paper.runs.is_empty(), "the rule \"newspaper\": false switches it off for a league")
	var watched := _new_league(5)
	watched.user_team = watched.teams[2]
	SeasonCycle.let_assistant_handle(watched)
	SeasonCycle.advance(watched)
	var simmed := _copy(watched)
	simmed.user_team = simmed.teams[2]
	var fixture := watched.next_fixture(watched.user_team)
	watched.sim_until(fixture.day)
	simmed.sim_until(fixture.day)
	_watch(watched, fixture)
	watched.sim_day()
	simmed.sim_day()
	_check(watched.paper.read(watched.paper.latest("game")) == simmed.paper.read(simmed.paper.latest("game")), "a watched game and the same game simulated get the same article")


func _test_saving() -> void:
	var league := _new_league(8)
	league.user_team = league.teams[1]
	SeasonCycle.let_assistant_handle(league)
	SeasonCycle.advance(league)
	league.sim_until(30)
	var first := league.paper.read(league.paper.latest("game")).duplicate(true)
	var copy := _copy(league)
	_check(copy != null and _state(copy) == _state(league), "a league with papers saves and loads to the same state")
	_check(copy.paper.editions.size() == league.paper.editions.size() and copy.paper.latest("game")["text"] == first, "the archive comes back, with the article that was already written")
	_check(copy.paper.read(copy.paper.latest("week")) == league.paper.read(league.paper.latest("week")), "an edition nobody had read yet reads the same after loading")
	league.sim_until(44)
	copy.sim_until(44)
	_check(_state(copy) == _state(league), "both go on to the same state, papers included")
	var paper_size := JSON.stringify(league.paper.to_dict()).length()
	var whole := JSON.stringify(league.to_dict()).length()
	print("      the paper takes %d KB of a %d KB save" % [paper_size / 1024, whole / 1024])
	_check(paper_size < whole / 12, "the paper is a small part of the save")
	var old := league.to_dict()
	old.erase("paper")
	var path := "user://test_old_save_%d.json" % OS.get_process_id()
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(old, "", false, true))
	var loaded := League.load_save(path)
	DirAccess.remove_absolute(path)
	_check(loaded != null and loaded.paper != null and loaded.paper.editions.is_empty(), "a save from before the newspaper loads, with an empty archive")
	loaded.luck.seed = 4
	loaded.sim_until(loaded.day + 8)
	_check(not loaded.paper.latest("game").is_empty() and not loaded.paper.latest("week").is_empty(), "and papers come out again as the season goes on")
	_check(_faults(loaded.paper.read(loaded.paper.latest("game"))).is_empty() and _faults(loaded.paper.read(loaded.paper.latest("week"))).is_empty(), "    which read cleanly although the streaks start from nothing")
	_check(Newsroom.from_dict(null).editions.is_empty() and Newsroom.from_dict({"editions": []}).runs.is_empty(), "missing or empty paper data gives an empty desk")


# --- The playoffs and the cup ---

func _to_the_cup(league: League) -> void:
	var steps := 0
	while not (league.phase == League.PLAYOFFS and league.playoffs != null and league.playoffs.is_over()) and steps < 400:
		steps += 1
		if league.has_games_left():
			league.sim_day()
		else:
			SeasonCycle.let_assistant_handle(league)
			SeasonCycle.advance(league)


func _test_cup() -> void:
	var rules := {"games_per_team": 14, "playoff_best_of": 5}
	var with := _league_of(8, 9, rules)
	var without := _league_of(8, 9, rules)
	var sheets: Array = []
	for league: League in [with, without]:
		league.user_team = league.teams[0]
		SeasonCycle.let_assistant_handle(league)
		SeasonCycle.advance(league)
		Newsroom.switched_off = league == without
		Newsroom.collector = sheets if league == with else null
		_to_the_cup(league)
	Newsroom.switched_off = false
	Newsroom.collector = null
	_check(with.playoffs != null and with.playoffs.is_over() and without.playoffs.is_over(), "both leagues played to a champion")
	_check(_without_paper(with) == _without_paper(without), "the season, the playoffs and the champion are the same with the paper on and off")
	_check(with.rng.state == without.rng.state and with.luck.state == without.luck.state, "    including both random streams")
	_check(with.paper.cups.size() == 1 and without.paper.cups.is_empty(), "the desk kept one champion")
	var cup: Dictionary = with.paper.cups[-1]
	var champion := with.playoffs.champion()
	_check(str(cup["team"]) == champion.id and str(cup["title"]) == "BonsterCup", "it is the %s, and the cup has its name (%s)" % [champion.name, cup["title"]])
	_check(CupDesk.cup_name(_league_of(8, 9, {"championship_name": "Granite Bowl"})) == "Granite Bowl", "a league that renames its cup is taken at its word")
	# The final counted again from the box scores, without the desk.
	var final: Playoffs.Series = with.playoffs.rounds[-1][0]
	var lines := {}
	var games := 0
	for fixture in with.fixtures:
		if fixture.is_playoff() and fixture.result and fixture.involves(final.high) and fixture.involves(final.low):
			games += 1
			for id: int in fixture.result.box:
				var line: Dictionary = fixture.result.box[id]
				var total: Dictionary = lines.get(id, {"g": 0, "a": 0, "sv": 0, "ga": 0, "gp": 0})
				for key: String in ["g", "a", "sv", "ga"]:
					total[key] = int(total[key]) + int(line.get(key, 0))
				total["gp"] = int(total["gp"]) + 1
				lines[id] = total
	var best := -1
	var best_worth := -100.0
	var best_goals := -1
	var ids: Array = lines.keys()
	ids.sort()
	for id: int in ids:
		var player := with.player_by_id(id)
		if not champion.has_player(player):
			continue
		var line: Dictionary = lines[id]
		var worth := float(int(line["g"]) + int(line["a"]))
		if player.is_goalie():
			worth = (float(int(line["sv"])) / maxi(int(line["sv"]) + int(line["ga"]), 1) - 0.815) * 9.0 * int(line["gp"])
		if worth > best_worth or (worth == best_worth and int(line["g"]) > best_goals):
			best = id
			best_worth = worth
			best_goals = int(line["g"])
	var mvp: Dictionary = cup["mvp"]
	_check(games == final.wins[0] + final.wins[1] and games >= 3, "the final had %d games" % games)
	_check(int(mvp["id"]) == best, "the final MVP is the champion who did most in the final: %s %s, %s" % [mvp["first"], mvp["last"], mvp["line"]])
	_check(int(mvp["g"]) == int(lines[best]["g"]) and int(mvp["a"]) == int(lines[best]["a"]) and int(mvp["gp"]) == int(lines[best]["gp"]), "    and his line matches the box scores")
	var again := CupDesk.mvp(with, champion, with.paper.final_lines)
	var turned := {}
	var backwards: Array = with.paper.final_lines.keys()
	backwards.reverse()
	for id: int in backwards:
		turned[id] = with.paper.final_lines[id]
	_check(again == mvp and CupDesk.mvp(with, champion, turned) == mvp, "the rule gives the same answer every time, in whatever order the lines come")
	_check((cup["skaters"] as Array).size() + (cup["goalies"] as Array).size() == champion.roster.size() and int(cup["captain"]) in (cup["skaters"] as Array), "the record lists the active roster (%d) and its senior skater" % champion.roster.size())
	# The pages.
	var kinds := {}
	var wrong := 0
	var last := {}
	for sheet: Dictionary in sheets:
		var what := PaperCup.kind(sheet, false)
		if not bool(sheet["playoff"]) and what != "":
			wrong += 1
		if what != "":
			kinds[what] = int(kinds.get(what, 0)) + 1
			var shot := PaperCup.shot(with, sheet, what, Vector2i(600, 360))
			if shot.is_empty() or (shot["plan"]["people"] as Array).is_empty() or BAD_MARKS.any(func(mark: String) -> bool: return str(shot["caption"]).contains(mark)):
				wrong += 1
				print("      bad picture: ", what, " ", shot.get("caption", "nothing"))
		if sheet.has("cup"):
			last = sheet
	_check(wrong == 0 and sheets.size() > 50, "regular-season pages keep their usual picture, and every playoff picture has people and a clean caption (%s)" % [kinds])
	# Which series the paper covers from the losing side depends on how the playoffs went.
	var lost := sheets.any(func(sheet: Dictionary) -> bool: return bool(sheet["playoff"]) and not sheet.has("cup") and bool(sheet.get("series", {}).get("over", false)) and int(sheet["goals"][int(sheet.get("side", 0))]) < int(sheet["goals"][1 - int(sheet.get("side", 0))]))
	# So does whether it won one before the final. Then the winners' paper would have shown the goal of a series that was lost.
	var won := sheets.filter(func(sheet: Dictionary) -> bool: return PaperCup.kind(sheet, false) in ["handshake", "series_goal"])
	if not won.is_empty():
		var theirs: Dictionary = (won[0] as Dictionary).duplicate(true)
		theirs["side"] = 0 if int(theirs["goals"][0]) > int(theirs["goals"][1]) else 1
		_check(PaperCup.kind(theirs, false) == "series_goal" and not PaperCup.shot(with, theirs, "series_goal", Vector2i(600, 360)).is_empty(), "the paper of a team that wins a series shows the goal that did it")
	_check(kinds.has("team_photo") and kinds.has("handshake") == lost, "the playoffs gave a team photo and, for a lost series, a handshake line")
	_check(not last.is_empty() and last["cup"] == cup, "the game that decided it carries the champions' record")
	last["stories"] = Storylines.detect(last)
	var edition := {"key": "game/test/cup", "kind": "game", "year": with.year, "day": int(last["day"]), "facts": last, "text": {}}
	var words := with.paper.read(edition)
	_check(str(words["headline"]).contains("BonsterCup") or str(words["paragraphs"][0]).contains("BonsterCup"), "the champion article names the cup: %s" % words["headline"])
	if UiKit.head_font == null:
		UiKit._make_fonts()
	var page := PaperSheet.make(with, edition, words, 1100.0)
	var photos: Array = page.find_children("*", "PaperPhoto", true, false)
	var team_photos: Array = photos.filter(func(photo: PaperPhoto) -> bool: return photo.scene.begins_with("team/"))
	_check(team_photos.size() == 1 and (team_photos[0] as PaperPhoto).people == champion.roster.size() + (1 if champion.coach else 0), "the champion page holds one team photo with the whole roster%s (%d people)" % [" and the coach" if champion.coach else "", (team_photos[0] as PaperPhoto).people if not team_photos.is_empty() else 0])
	var in_photo: int = (team_photos[0] as PaperPhoto).people if not team_photos.is_empty() else -1
	_check(photos.size() == 2 and page.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.text.contains(str(mvp["last"])) and label.text.contains("most valuable player")), "    and the final MVP's portrait with his line beside it")
	page.free()
	if champion.coach:
		var prints := JerseyPrints.new()
		root.add_child(prints)
		var coach := CoachFigure.new()
		root.add_child(coach)
		coach.dress_coach(CoachFigure.person_for(champion.coach.name, champion.coach.age, champion), champion, prints)
		coach.stand_at(Vector3(2.0, 0.5, 1.0))
		var bones := coach._skeleton
		var hand := bones.get_bone_global_pose(bones.find_bone("hand_R")).origin
		var hip := bones.get_bone_global_pose(bones.find_bone("pelvis")).origin
		var shown: Array = []
		for surface in coach._body.mesh.get_surface_count():
			var made_of := coach._body.mesh.surface_get_material(surface).resource_name
			var worn := coach._body.get_surface_override_material(surface)
			if made_of in CoachFigure.NOT_WORN and not (worn is StandardMaterial3D and (worn as StandardMaterial3D).albedo_color.a == 0.0):
				shown.append(made_of)
		_check(shown.is_empty() and coach._body.get_parent().has_node("Skirt") and absf(hand.y - hip.y) < 0.35, "his coach stands beside them in a suit, arms down, without helmet, visor or skates %s" % [shown])
		coach.free()
		prints.free()
	var week := with.paper.latest("week")
	_check(week["facts"].has("cup") and week["facts"]["cup"] == cup and week["facts"].has("bracket"), "the last weekly carries the champions and the bracket")
	var bracket: Dictionary = week["facts"]["bracket"]
	_check((bracket["rounds"] as Array).size() == with.playoffs.round_count() and str(bracket["rounds"][-1]["series"][0]["winner"]) == champion.id, "the bracket has every round and ends with the champion")
	var week_page := PaperSheet.make(with, week, with.paper.read(week), 1100.0)
	_check(week_page.find_children("*", "PaperBracket", true, false).size() == 1 and week_page.find_children("*", "PaperPhoto", true, false).any(func(photo: PaperPhoto) -> bool: return photo.scene.begins_with("hoist/")), "the weekly page shows the bracket and the cup being lifted")
	week_page.free()
	# The trophy.
	var box := BonCup.mesh(1).get_aabb()
	_check(absf(box.size.y - 0.90) < 0.01 and absf(box.size.x - 0.476) < 0.01 and absf(box.position.y) < 0.001 and BonCup.mesh(1).get_surface_count() == 1 and BonCup.mesh(0).get_aabb().size.is_equal_approx(BonCup.mesh(2).get_aabb().size),
		"the trophy's mesh builds at every detail: %.2f m tall, %.2f m across the base" % [box.size.y, box.size.x])
	var outline := BonCup.profile()
	var widest_bowl := 0.0
	var barrel := 0.0
	for point in outline:
		if point.y > 0.73:
			widest_bowl = maxf(widest_bowl, point.x * 2.0)
		elif point.y > 0.1 and point.y < 0.45:
			barrel = maxf(barrel, point.x * 2.0)
	_check(absf(barrel - 0.457) < 0.01 and absf(widest_bowl - 0.308) < 0.01 and BonCup.BARREL_ACROSS == 0.44 and BonCup.BOWL_ACROSS == 0.29, "    barrel %.2f m across with its ribs, bowl %.2f m across the lip" % [barrel, widest_bowl])
	var team_shot := PaperCup.shot(with, last, "team_photo", Vector2i(600, 360))
	var hoist_shot := PaperCup.shot(with, week["facts"], "hoist", Vector2i(600, 336))
	_check(team_shot["plan"].has("cup") and hoist_shot["plan"].has("cup") and str(hoist_shot["key"]).begins_with("hoist/") and str(hoist_shot["caption"]).contains(str(cup["title"])) and (hoist_shot["plan"]["people"] as Array).size() >= 3,
		"the team photo and the picture of the cup being lifted both hold the trophy: %s" % hoist_shot["caption"])
	var silver := BonCup.make(2, team_shot["plan"]["cup"])
	var said := BonCup.words(silver)
	var allowed: Array = [str(cup["title"]).to_upper()]
	for past: Dictionary in with.paper.cups:
		allowed.append(("%s %s %s" % [past["season"], past["city"], past["name"]]).strip_edges().to_upper())
	var foreign: Array = Array(said).filter(func(text: String) -> bool: return not text in allowed or ["NHL", "STANLEY", "NATIONAL HOCKEY", "LORD"].any(func(mark: String) -> bool: return text.contains(mark)))
	_check(said.size() == 1 + with.paper.cups.size() and foreign.is_empty() and silver.find_children("*", "MeshInstance3D", true, false).size() >= 3, "the only words on it are the cup's name and this save's champions: %s" % [said])
	silver.free()
	var lead := (hoist_shot["plan"]["people"] as Array)[0] as Dictionary
	var grip: Transform3D = hoist_shot["plan"]["cup"]["pose"]
	_check((lead["player"] as Player).id == int(cup["captain"]) and (grip * Vector3(0, 0.45, 0)).y > 1.9 and lead.has("hands"), "    it is the captain who lifts it, over his head")
	# Nobody stands like the man next to him, and the same picture comes out the same.
	var posed: Array = (team_shot["plan"]["people"] as Array).filter(func(one: Dictionary) -> bool: return not one.has("coach"))
	var posed_again: Array = (PaperCup.shot(with, last, "team_photo", Vector2i(600, 360))["plan"]["people"] as Array).filter(func(one: Dictionary) -> bool: return not one.has("coach"))
	var same := 0
	for index in range(1, posed.size()):
		if is_equal_approx((posed[index]["at"] as Vector3).y, (posed[index - 1]["at"] as Vector3).y) and posed[index]["style"] == posed[index - 1]["style"] and absf((posed[index]["at"] as Vector3).x - (posed[index - 1]["at"] as Vector3).x) < 1.2:
			same += 1
	var ways := {}
	for one: Dictionary in posed:
		ways[one["style"]] = true
	_check(same == 0 and ways.size() >= 4 and str(posed_again) == str(posed), "    nobody holds himself like the man beside him: %s" % [ways.keys()])
	# Both hands of whoever holds the cup are on it. Nothing has a place in the world before the first frame.
	await process_frame
	for held: Dictionary in [team_shot, hoist_shot]:
		for one: Dictionary in held["plan"]["people"]:
			if not one.has("hands"):
				continue
			var figure := SkaterFigure.new()
			var prints := JerseyPrints.new()
			root.add_child(prints)
			figure.setup(one["team"], true, false, prints)
			root.add_child(figure)
			figure.become(one["player"])
			figure.position = one["at"]
			figure.rotation_degrees.y = float(one.get("turn", 0.0))
			var missed: Dictionary = PhotoPose.new().pose(figure, one)
			_check(missed.size() == 2 and float(missed["L"]) < 0.05 and float(missed["R"]) < 0.05, "    both his hands are on the cup (%.0f and %.0f mm off)" % [float(missed["L"]) * 1000.0, float(missed["R"]) * 1000.0])
			figure.free()
			prints.free()
	# Saving.
	var copy := _copy(with)
	_check(copy.paper.cups.size() == 1 and JSON.stringify(copy.paper.cups[0]) == JSON.stringify(JSON.parse_string(JSON.stringify(cup))), "the champion comes back from a save")
	var copied := PaperCup.shot(copy, copy.paper.latest("week")["facts"], "team_photo", Vector2i(600, 260))
	_check(not copied.is_empty() and (copied["plan"]["people"] as Array).size() == in_photo, "    and the team photo can be taken again from it")
	var old := with.paper.to_dict().duplicate(true)
	old.erase("cups")
	old.erase("final_lines")
	for kept: Dictionary in old["editions"]:
		(kept["facts"] as Dictionary).erase("cup")
		(kept["facts"] as Dictionary).erase("bracket")
	var desk := Newsroom.from_dict(JSON.parse_string(JSON.stringify(old)))
	_check(desk.cups.is_empty() and desk.final_lines.is_empty() and desk.editions.size() == with.paper.editions.size(), "an archive from before the cup pictures loads")
	var old_page := PaperSheet.make(with, desk.latest("week"), desk.read(desk.latest("week")), 1100.0)
	_check(old_page.find_children("*", "PaperBracket", true, false).is_empty() and not old_page.find_children("*", "PaperPhoto", true, false).any(func(photo: PaperPhoto) -> bool: return photo.scene != ""), "    and its pages are built the old way")
	old_page.free()


# --- The fact checker, a tool of these tests ---

func _test_checker() -> void:
	var facts := _sheet(PLAIN + [[3, 800, 0, "b", EV, false], [3, 900, 0, "b", EV, false]])
	facts["stories"] = Storylines.detect(facts)
	var standard := ProceduralWriter.new().write(facts)
	_check(FactCheck.problems(standard, facts).is_empty(), "the article passes the fact check (%s)" % [FactCheck.problems(standard, facts)])
	var bad := {
		"a player who is not on the sheet": ["paragraphs", 1, "Graham Calder set up Wayne Bobrovsky for the goal that mattered. The Breakers never looked back."],
		"a number that is not on the sheet": ["paragraphs", 1, "The Breakers scored 9 times on 47 shots in front of a happy crowd."],
		"an arena it made up": ["paragraphs", 1, "The crowd at Harbour Centre saw the Breakers take control."],
		"a headline that goes on and on": ["headline", -1, "Breakers win ".repeat(12)],
	}
	for what: String in bad:
		var text := standard.duplicate(true)
		if int(bad[what][1]) >= 0:
			text[bad[what][0]][bad[what][1]] = bad[what][2]
		else:
			text[bad[what][0]] = bad[what][2]
		_check(not FactCheck.problems(text, facts).is_empty(), "rejected: %s (%s)" % [what, FactCheck.problems(text, facts).slice(0, 1)])
	var plain := _sheet(PLAIN)
	for key: String in ["hg", "ag"]:
		plain["players"][key]["season_w"] = 14
	var worded := ProceduralWriter.new().write(plain)
	_check(FactCheck.problems(worded, plain).is_empty(), "a second article passes (%s)" % [FactCheck.problems(worded, plain)])
	worded["paragraphs"][1] = "The Breakers have now won nine games in a row, and it was their ninth win at home."
	_check(not FactCheck.problems(worded, plain).is_empty(), "rejected: a number written as a word that is not on the sheet (%s)" % [FactCheck.problems(worded, plain).slice(0, 1)])
	var no_score := standard.duplicate(true)
	no_score["headline"] = "Breakers win"
	no_score["subhead"] = ""
	no_score["paragraphs"] = (no_score["paragraphs"] as Array).map(func(paragraph: String) -> String: return paragraph.replace("5-2", "big"))
	_check(FactCheck.problems(no_score, facts).any(func(problem: String) -> bool: return problem.contains("final score")), "rejected: an article without the final score")
	# Nothing of the AI writers is left.
	var left: Array[String] = []
	for path: String in ["res://addons", "res://core/paper/ai_writer.gd", "res://core/paper/paper_transport.gd", "res://.godot/extension_list.cfg"]:
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
			left.append(path)
	for file: String in ["res://project.godot", "res://ui/paper/paper_options.gd", "res://core/paper/paper_settings.gd", "res://core/paper/newsroom.gd", "res://ui/paper/paper_tab.gd", "res://ui/settings_screen.gd"]:
		var code := FileAccess.get_file_as_string(file).to_lower()
		for word: String in ["nobodywho", "gdextension", "local ai", "online ai", "transport", "aiwriter"]:
			if code.contains(word):
				left.append("%s in %s" % [word, file])
	_check(left.is_empty(), "no add-on, AI writer or Writer setting is left (%s)" % [left])
	var box := VBoxContainer.new()
	PaperOptions.build(box, func() -> void: pass)
	var labels: Array = box.find_children("*", "OptionRow", true, false).map(func(row: OptionRow) -> String: return row.title)
	_check(labels.has("Paper after games") and not labels.has("Writer"), "Settings keeps \"Paper after games\" and has no Writer choice")
	box.free()


# --- The second writer: what it remembers, what it quotes, how it words things ---

func _test_v2() -> void:
	var league := _new_league(12)
	league.user_team = league.teams[3]
	SeasonCycle.let_assistant_handle(league)
	SeasonCycle.advance(league)
	# The user's team's fact sheets, as the desk filed them.
	var own: Array = []
	var week := {}
	var weeks: Array = []
	var runs_off: Array[String] = []
	var race_off: Array[String] = []
	while league.has_games_left() and league.phase == League.SEASON:
		league.sim_day()
		# The desk's cheap bookkeeping against the slow way: each team's run of results, and who is in or out.
		if league.day % 7 == 0:
			var form := TeamForm.everyone(league)
			var left := {}
			for fixture in league.fixtures:
				if fixture.result == null and not fixture.is_playoff():
					left[fixture.home.id] = int(left.get(fixture.home.id, 0)) + 1
					left[fixture.away.id] = int(left.get(fixture.away.id, 0)) + 1
			var race := GameFacts.race_of(league, left)
			var late := league.fixtures.filter(func(fixture: Fixture) -> bool: return fixture.result == null).size() <= league.fixtures.size() * (1.0 - GameFacts.RACE_FROM)
			for team in league.teams:
				var run: Array = league.paper.form.get(team.id, ["", 0, 0])
				if int(run[2]) != team.games_played() or (int(run[2]) > 0 and "%s%d" % [run[0], int(run[1])] != TeamForm.streak(form[team.id])):
					runs_off.append("day %d %s: %s, the schedule says %s" % [league.day, team.name, run, TeamForm.streak(form[team.id])])
				if late and (bool(race[team.id]["in"]) != league.paper.clinched.has(team.id) or bool(race[team.id]["out"]) != league.paper.eliminated.has(team.id)):
					race_off.append("day %d %s" % [league.day, team.name])
		var newest := league.paper.latest("game")
		if not newest.is_empty() and (own.is_empty() or not is_same(own[-1], newest["facts"])):
			own.append(newest["facts"])
		var latest_week := league.paper.latest("week")
		if not latest_week.is_empty() and (weeks.is_empty() or not is_same(weeks[-1], latest_week)):
			weeks.append(latest_week)
		# The rankings are one of the column's formats; the checks further down are about a week that has them.
		if not latest_week.is_empty() and latest_week["facts"].has("column") and str(latest_week["facts"]["column"].get("format", "")) == "power":
			week = latest_week
	_check(own.size() > 30 and own.all(func(facts: Dictionary) -> bool: return facts.has("context")), "every game of the user's team gets a context (%d games)" % own.size())
	# A player's first mention in an article carries his first name.
	var unnamed: Array[String] = []
	for facts: Dictionary in own:
		var article := ProceduralWriter.new().write(facts)
		var text := "\n".join(article["paragraphs"])
		for key: String in facts["players"]:
			var first := str(facts["players"][key]["first"])
			var last := str(facts["players"][key]["last"])
			var others := 0
			for other: String in facts["players"]:
				others += int(("%s %s" % [facts["players"][other]["first"], facts["players"][other]["last"]]).contains(last))
			var at := text.find(last)
			if others != 1 or at < 0 or (facts["context"]["coach"] as Array).any(func(name: String) -> bool: return name.contains(last)) or facts["teams"].any(func(team: Dictionary) -> bool: return ("%s %s" % [team["city"], team["name"]]).contains(last)):
				continue
			if text.substr(maxi(at - first.length() - 1, 0), first.length() + 1) != first + " ":
				unnamed.append("%s: %s" % [facts["date"], last])
	if not unnamed.is_empty():
		print("      ", unnamed.slice(0, 6))
	_check(unnamed.is_empty(), "a player's first mention in an article carries his first name")
	if not runs_off.is_empty():
		print("      ", runs_off.slice(0, 5))
	_check(runs_off.is_empty(), "the desk's count of every team's run of results matches the schedule, week after week")
	if not race_off.is_empty():
		print("      ", race_off.slice(0, 5))
	_check(race_off.is_empty() and league.paper.clinched.size() > 0 and league.paper.eliminated.size() > 0, "who is in and who is out, kept without walking the schedule, matches the slow count (%d in, %d out)" % [league.paper.clinched.size(), league.paper.eliminated.size()])
	# What the context says, counted again from the schedule.
	var wrong: Array[String] = []
	var told := {"meetings": 0, "streaks": 0, "former": 0, "draft": 0, "past": 0, "from": 0}
	for facts: Dictionary in own:
		var context: Dictionary = facts["context"]
		var side := int(facts["side"])
		var team := league.user_team
		var rival := league.team_by_id(str(facts["teams"][1 - side]["id"]))
		var day := int(facts["day"])
		var earlier: Array[Fixture] = []
		var letters: Array = []
		var at_home: Array = []
		for fixture in league.fixtures:
			if fixture.result == null or fixture.is_playoff() or fixture.day > day or not fixture.involves(team):
				continue
			letters.append(TeamForm.letter(fixture, team))
			if fixture.home == team:
				at_home.append(letters[-1])
			if fixture.involves(rival) and fixture.day < day:
				earlier.append(fixture)
		var meetings: Array = context["meetings"]
		told["meetings"] += meetings.size()
		if meetings.size() != earlier.size() or int(context["series"]["no"]) != earlier.size() + 1:
			wrong.append("day %d: %d earlier meetings, the context has %d" % [day, earlier.size(), meetings.size()])
		elif not earlier.is_empty():
			var last := earlier[-1]
			var mine := 0 if last.home == team else 1
			if int(meetings[-1]["for"]) != last.result.goals[mine] or int(meetings[-1]["against"]) != last.result.goals[1 - mine] or str(meetings[-1]["date"]) != PaperText.short_date(league.date_text(last.day)):
				wrong.append("day %d: the last meeting is not as the schedule has it" % day)
		if str(context["home"]["record"]) != TeamForm.record_text(at_home) or str(context["last10"]["record"]) != TeamForm.record_text(letters.slice(-10)):
			wrong.append("day %d: home record or last 10" % day)
		var streak: Dictionary = context["streaks"][side]
		var run := 0
		for index in range(letters.size() - 1, -1, -1):
			if (letters[index] == "W") != (letters[-1] == "W"):
				break
			run += 1
		if int(streak.get("games", 0)) != run:
			wrong.append("day %d: a run of %d, the context says %d" % [day, run, int(streak.get("games", 0))])
		if streak.has("since"):
			told["streaks"] += 1
			var before: Fixture = null
			var count := 0
			for fixture in league.fixtures:
				if fixture.result and not fixture.is_playoff() and fixture.day <= day and fixture.involves(team):
					count += 1
					if count == letters.size() - run:
						before = fixture
			if before == null or str(streak["since"]) != PaperText.short_date(league.date_text(before.day)) or (TeamForm.letter(before, team) == "W") == (letters[-1] == "W"):
				wrong.append("day %d: the game before the run" % day)
		for key: String in context["people"]:
			var player := league.player_by_id(int(key))
			var about: Dictionary = context["people"][key]
			var club := team if int(facts["players"][key]["side"]) == side else rival
			var other := rival if club == team else team
			if about.has("draft"):
				told["draft"] += 1
				if int(about["draft"]["number"]) != int(player.drafted["number"]) or int(about["draft"]["year"]) != int(player.drafted["year"]) or bool(about["draft"]["own"]) != (str(player.drafted["team"]) == club.id):
					wrong.append("day %d: the draft of %s" % [day, player.full_name()])
			if about.has("former"):
				told["former"] += 1
				if int(about["former"]) != player.career.filter(func(season: Dictionary) -> bool: return str(season["team"]) == other.id).size():
					wrong.append("day %d: %s and his former club" % [day, player.full_name()])
			if about.has("from"):
				told["from"] += 1
				if player.career.is_empty() or str(player.career[-1]["team"]) == club.id or league.team_by_id(str(player.career[-1]["team"])) == null:
					wrong.append("day %d: where %s came from" % [day, player.full_name()])
		for past: Dictionary in context["past"]:
			told["past"] += 1
			var then: Array = own.filter(func(sheet: Dictionary) -> bool: return int(sheet["day"]) == int(past["day"]))
			if then.size() != 1 or int(past["day"]) >= day or str(then[0]["stories"][0]["tag"]) != str(past["tag"]) or not str(past["rival"]).contains(str(then[0]["teams"][1 - int(then[0]["side"])]["name"])):
				wrong.append("day %d: the paper remembers a story it did not run (%s, found %d: %s)" % [day, past, then.size(), then.map(func(sheet: Dictionary) -> Array: return [sheet["stories"][0]["tag"], sheet["teams"][1 - side]["name"]])])
	_check(wrong.is_empty(), "what the paper remembers is true: earlier meetings, runs and where they began, records, drafts, former clubs, its own stories (%s)" % [wrong.slice(0, 3)])
	_check(told["meetings"] > 20 and told["streaks"] > 3 and told["draft"] > 20 and told["past"] > 100 and told["former"] + told["from"] >= 0, "and there was plenty to check (%s)" % [told])
	# Every article, in all three voices.
	var number_word := RegEx.create_from_string("(?i)\\b(two|three|four|five|six|seven|eight|nine|ten|twice|[0-9]+)\\b")
	var name_inside := RegEx.create_from_string("[a-z,] [A-Z][a-z]+")
	var harsh := RegEx.create_from_string("(?i)\\b(rout|routed|hammer|hammered|thump|thumped|overwhelm|overwhelmed|ran away from|run away from|breezed|breeze past|rolled past)\\b")
	var faults := {}
	var counts := {"quotes": 0, "articles": 0, "hooks": 0, "context": 0, "by": {}}
	for style: String in ProceduralWriter.STYLES:
		ProceduralWriter.style_override = style
		var desk := Newsroom.new()
		var writer := ProceduralWriter.new(desk)
		for facts: Dictionary in own:
			var text := writer.write(facts)
			counts["articles"] += 1
			counts["by"][text["by"]] = true
			counts["hooks"] += int(text["shape"] != "result")
			var seen := {}
			for id: int in writer.said:
				if seen.has(id):
					faults["a phrasing twice in one article: %s" % text["headline"]] = true
				seen[id] = true
			for problem in FactCheck.problems(text, facts):
				if not problem.begins_with("It is "):
					faults["%s: %s" % [problem, text["headline"]]] = true
			for fault in _faults(text):
				faults[fault] = true
			var whole := " ".join(text["paragraphs"])
			for paragraph: String in text["paragraphs"]:
				var parts := paragraph.split("\"")
				for index in range(1, parts.size(), 2):
					counts["quotes"] += 1
					if number_word.search(parts[index]) or name_inside.search(parts[index].replace(" I ", " i ")):
						faults["a fact inside a quote: %s" % parts[index]] = true
			if (whole.count("\"") / 2) > 3:
				faults["too many quotes: %s" % text["headline"]] = true
			for team: Dictionary in facts["teams"]:
				var at := ProceduralWriter._find_word(whole, str(team["name"]))
				if at >= 0 and whole.substr(at - str(team["city"]).length() - 1, str(team["city"]).length()) != str(team["city"]):
					faults["%s are not introduced by their full name: %s" % [team["name"], whole.left(160)]] = true
			if absi(int(facts["goals"][0]) - int(facts["goals"][1])) < 4 and harsh.search(str(text["headline"]) + " " + whole):
				faults["a big word for a small margin (%s): %s" % [harsh.search(str(text["headline"]) + " " + whole).get_string(0), text["headline"]]] = true
	ProceduralWriter.style_override = ""
	_check(faults.is_empty(), "%d articles in three voices: facts hold, no phrasing twice in an article, quotes carry no names or numbers, teams are introduced in full, big words only for big margins (%s)" % [
		counts["articles"], faults.keys().slice(0, 4)])
	_check((counts["by"] as Dictionary).size() == 3 and counts["quotes"] > 20 and counts["quotes"] < counts["articles"] * 2 and counts["hooks"] > counts["articles"] / 4,
		"three named writers, %d quotes in %d articles, %d openings that are not the result" % [counts["quotes"], counts["articles"], counts["hooks"]])
	# The same sheet and the same memory give the same article; a sheet from before the context still gets one.
	var one := ProceduralWriter.new(Newsroom.new()).write(own[20])
	var two := ProceduralWriter.new(Newsroom.new()).write(own[20])
	_check(one == two, "the same sheet with the same memory gives the same article")
	var old: Dictionary = (own[20] as Dictionary).duplicate(true)
	old.erase("context")
	var plain := ProceduralWriter.new().write(old)
	_check((plain["paragraphs"] as Array).size() >= 3 and plain["shape"] == "result" and FactCheck.problems(plain, old).filter(func(problem: String) -> bool: return not problem.begins_with("It is ")).is_empty(),
		"a fact sheet from an older save, without a context, is still written")
	var desk_data: Dictionary = league.paper.to_dict()
	for key: String in ["pairs", "pairs_last", "angles"]:
		desk_data.erase(key)
	var old_desk := Newsroom.from_dict(JSON.parse_string(JSON.stringify(desk_data)))
	_check(old_desk.editions.size() == league.paper.editions.size() and old_desk.angles.is_empty() and not old_desk.read(old_desk.latest("game")).is_empty(), "a desk saved before the second writer loads and reads")
	# The weekly column.
	var words := league.paper.read(week) if not week.is_empty() else {}
	_check(words.has("column") and (words["column"]["paragraphs"] as Array).size() >= 6, "the weekly edition has a column (%d paragraphs)" % (words.get("column", {}).get("paragraphs", []) as Array).size())
	if words.has("column"):
		var column: Dictionary = words["column"]
		var power: Array = week["facts"]["column"]["power"]
		var all := " ".join(column["paragraphs"])
		_check(all.contains("1. %s" % power[0]["bare"]) and all.contains("5. %s" % power[4]["bare"]), "it ranks the five teams the fact sheet ranks, in that order")
		_check(all.contains(" I ") or all.contains(" my ") or all.contains("this chair"), "and speaks as one person's opinion")
		var problems := FactCheck.problems({"headline": column["headline"], "subhead": "", "paragraphs": column["paragraphs"]}, week["facts"]).filter(func(problem: String) -> bool: return not problem.begins_with("It is "))
		_check(problems.is_empty(), "with no name or number the fact sheet does not hold (%s)" % [problems])
		var best := league.standings()
		var order: Array = power.map(func(row: Dictionary) -> int: return int(row["place"]))
		_check(order.all(func(place: int) -> bool: return place >= 1 and place <= best.size()) and float(power[0]["worth"]) >= float(power[4]["worth"]), "the ranking follows its own numbers")
	# --- The third writer, on the same season ---
	ProceduralWriter.style_override = ""
	var desk3 := Newsroom.new()
	var writer3 := ProceduralWriter.new(desk3)
	var early: Array[String] = []
	var loose: Array[String] = []
	var orders := {}
	var closes := {}
	var told_goals := 0
	var all_goals := 0
	var short := 0
	var caused := 0
	for facts: Dictionary in own:
		var spoken: Dictionary = desk3.spoken.duplicate()
		var text3 := writer3.write(facts)
		for id: int in writer3.said:
			if desk3.spoken.has(id) and spoken.has(id) and desk3.written - int(spoken[id]) < Newsroom.QUIET:
				early.append("%s: after %d articles" % [text3["headline"], desk3.written - int(spoken[id])])
		var allowed: Array = GameStory.links(facts).map(func(link: Dictionary) -> String: return link["rule"])
		for rule: String in text3["links"]:
			caused += 1
			if not rule in allowed:
				loose.append("%s: %s" % [text3["headline"], rule])
		orders[" ".join(text3["order"])] = int(orders.get(" ".join(text3["order"]), 0)) + 1
		closes[str(text3["close"])] = true
		told_goals += int(text3["goals_told"])
		all_goals += (facts["scoring"] as Array).size()
		short += int(" ".join(text3["paragraphs"]).split(" ", false).size() < FactCheck.GAME_WORDS[0])
	_check(early.is_empty() and desk3.spoken.size() > 20, "no quote and no look back at the paper's own pages comes back within %d articles (%d kept track of; %s)" % [Newsroom.QUIET, desk3.spoken.size(), early.slice(0, 3)])
	_check(loose.is_empty() and caused > 10, "every cause an article gives is one the rules allow for that game (%d causes; %s)" % [caused, loose.slice(0, 3)])
	var most := 0
	for order: String in orders:
		most = maxi(most, int(orders[order]))
	_check(most * 4 < own.size() and orders.size() > 12, "the paragraphs do not come in one fixed order: %d orders in %d articles, the most common in %d" % [orders.size(), own.size(), most])
	_check(closes.size() >= 5, "and the articles end in different ways (%s)" % [closes.keys()])
	_check(told_goals * 2 < all_goals + own.size(), "goals told one by one: %d of %d" % [told_goals, all_goals])
	_check(short == 0, "no article is shorter than %d words" % FactCheck.GAME_WORDS[0])
	# What the causes lean on, counted again the slow way: days of rest, the road trip, every team's special teams.
	var off: Array[String] = []
	for facts: Dictionary in own:
		var day := int(facts["day"])
		var sides: Array = [league.team_by_id(str(facts["teams"][0]["id"])), league.team_by_id(str(facts["teams"][1]["id"]))]
		var last := [-1, -1]
		var away_run := 1
		for fixture in league.fixtures:
			if fixture.result == null or fixture.day >= day:
				continue
			for i in 2:
				if fixture.involves(sides[i]):
					last[i] = fixture.day
					if i == 1:
						away_run = 1 if fixture.home == sides[1] else away_run + 1
		var rest: Array = facts["context"]["rest"]
		if int(rest[0]) != (day - last[0] if last[0] >= 0 else 0) or int(rest[1]) != (day - last[1] if last[1] >= 0 else 0) or int(facts["context"]["trip"][1]) != away_run:
			off.append("day %d: rest %s, trip %s; the schedule says rest %s and a trip of %d" % [day, rest, facts["context"]["trip"], last.map(func(then: int) -> int: return day - then), away_run])
	_check(off.is_empty(), "days of rest and the length of the road trip match the schedule (%s)" % [off.slice(0, 3)])
	var miscounted := league.teams.filter(func(team: Team) -> bool: return int(league.paper.special.get(team.id, [0, 0, 0, 0, 0])[4]) != team.games_played())
	_check(miscounted.is_empty(), "the desk has counted the power plays of every game of every team")
	var desk3_data: Dictionary = league.paper.to_dict()
	for key: String in ["special", "written", "spoken", "claims"]:
		desk3_data.erase(key)
	var older := Newsroom.from_dict(JSON.parse_string(JSON.stringify(desk3_data)))
	_check(older.written == 0 and older.spoken.is_empty() and not older.read(older.latest("game")).is_empty(), "a desk saved before the third writer loads and reads")
	var again := Newsroom.from_dict(JSON.parse_string(JSON.stringify(league.paper.to_dict())))
	_check(again.written == league.paper.written and again.spoken.size() == league.paper.spoken.size() and again.special.size() == league.paper.special.size() and again.claims.size() == league.paper.claims.size(),
		"what the third writer keeps on the desk is saved and loaded")
	# The column takes turns.
	var formats: Array = []
	var column_faults: Array[String] = []
	var back_to_back := 0
	for edition: Dictionary in weeks:
		if not edition["facts"].has("column"):
			continue
		var page: Dictionary = league.paper.read(edition)
		if not page.has("column"):
			column_faults.append("week %d has the numbers for a column and no column" % int(edition["facts"]["week"]))
			continue
		var format := str(page["column"]["format"])
		back_to_back += int(not formats.is_empty() and formats[-1] == format)
		formats.append(format)
		for problem in FactCheck.problems({"headline": page["column"]["headline"], "subhead": "", "paragraphs": page["column"]["paragraphs"]}, edition["facts"]):
			if not problem.begins_with("It "):
				column_faults.append("week %d (%s): %s" % [int(edition["facts"]["week"]), format, problem])
		for checked: Dictionary in edition["facts"]["column"].get("checked", []):
			var right := int(checked["now"]) > int(checked["then"]) if checked["kind"] == "worry" else (int(checked["now"]) >= int(checked["then"]) if checked["kind"] == "under" else int(checked["now"]) <= int(checked["then"]))
			if right != bool(checked["right"]):
				column_faults.append("week %d: a call marked wrongly (%s)" % [int(edition["facts"]["week"]), checked])
	var kinds := {}
	for format: String in formats:
		kinds[format] = true
	_check(column_faults.is_empty(), "every column of the season holds only what its fact sheet holds (%d columns; %s)" % [formats.size(), column_faults.slice(0, 3)])
	_check(kinds.size() >= 5 and back_to_back == 0, "the column takes turns: %s" % " ".join(formats))
	# The opening paragraph is the first thing on the page, above the picture.
	if UiKit.head_font == null:
		UiKit._make_fonts()
	var edition := league.paper.latest("game")
	var page := PaperSheet.make(league, edition, league.paper.read(edition), 1180.0)
	var nodes := page.find_children("*", "", true, false)
	var lede := -1
	var photo := -1
	var by_line := false
	for index in nodes.size():
		if nodes[index] is Label and str((nodes[index] as Label).text).contains(" — ") and lede < 0:
			lede = index
		if nodes[index] is PaperPhoto and photo < 0:
			photo = index
		if nodes[index] is Label and str((nodes[index] as Label).text).begins_with("By "):
			by_line = true
	_check(lede >= 0 and photo > lede, "on the page, the opening paragraph comes before the picture")
	_check(by_line, "and the writer is named under the headline")
	page.free()


# --- The third writer: phases, causes, endings ---

func _test_v3() -> void:
	# A game cut into phases.
	var comeback := _sheet([[1, 100, 1, "d", EV, false], [1, 500, 1, "e", EV, false], [2, 300, 0, "a", EV, false], [3, 200, 0, "b", EV, false], [3, 600, 0, "c", EV, false]])
	var told := GameStory.phases(comeback)
	var phases: Array = told["phases"]
	_check(phases.size() == 2 and phases[0]["kind"] == "run" and phases[0]["effect"] == "open" and int(phases[0]["side"]) == 1 and phases[1]["effect"] == "turn" and int(phases[1]["n"]) == 3 and int(phases[1]["side"]) == 0,
		"two goals down, then three in a row: a start and a turn (%s)" % [phases.map(func(phase: Dictionary) -> Array: return [phase["kind"], phase["effect"], phase["n"]])])
	var wild := _sheet([[1, 100, 0, "a", EV, false], [1, 300, 1, "d", EV, false], [1, 500, 0, "b", EV, false], [1, 900, 0, "c", EV, false], [2, 100, 1, "e", EV, false], [2, 400, 1, "d", EV, false],
		[2, 800, 0, "a", EV, false], [3, 100, 1, "f", EV, false], [3, 400, 0, "b", EV, false], [3, 900, 0, "c", EV, false], [3, 1150, 0, "a", EV, true]])
	told = GameStory.phases(wild)
	phases = told["phases"]
	var whole := phases.size() <= 3 and int(phases[0]["from"]) == 0 and int(phases[-1]["to"]) == 9
	for index in range(1, phases.size()):
		whole = whole and int(phases[index]["from"]) == int(phases[index - 1]["to"]) + 1
	_check(whole and told["seal"] == [10], "a wild game is three phases at most, with no goal left out and the empty-net goal kept apart (%s)" % [phases.map(func(phase: Dictionary) -> Array: return [phase["kind"], phase["from"], phase["to"]])])
	var counted := true
	for phase: Dictionary in phases:
		counted = counted and int(phase["goals"][0]) + int(phase["goals"][1]) == int(phase["n"]) and phase["after"] == [int(wild["scoring"][int(phase["to"])]["home"]), int(wild["scoring"][int(phase["to"])]["away"])]
	_check(counted, "each phase knows its goals and the score it ended at")
	# What may be called a cause.
	var rules := func(facts: Dictionary) -> Array: return GameStory.links(facts).map(func(link: Dictionary) -> String: return link["rule"])
	var stolen := _sheet([[2, 300, 0, "a", EV, false]], {"shots": [21, 40]})
	_check("stolen" in rules.call(stolen), "outshot 40-21 and winning 1-0 behind 40 saves: the goalie is the cause")
	_check(not "stolen" in rules.call(_sheet([[2, 300, 0, "a", EV, false]], {"shots": [27, 31]})), "outshot by four: he is not")
	var power := _sheet([[1, 100, 0, "a", "PP", false], [2, 300, 1, "d", EV, false], [3, 200, 0, "b", "PP", false]])
	power["stats"][0]["ppg"] = 2
	_check("power" in rules.call(power), "two power-play goals in a one-goal win: the power play is the cause")
	var wide := _sheet([[1, 100, 0, "a", "PP", false], [2, 300, 0, "c", EV, false], [3, 200, 0, "b", EV, false], [3, 500, 0, "b", EV, false]])
	wide["stats"][0]["ppg"] = 1
	_check(not "power" in rules.call(wide), "one power-play goal in a 4-0 win: it is not")
	var rough := _sheet(PLAIN)
	rough["stats"][1]["pim"] = 18
	rough["stats"][0]["ppg"] = 1
	_check("discipline" in rules.call(rough) and int(GameStory.links(rough).filter(func(link: Dictionary) -> bool: return link["rule"] == "discipline")[0]["side"]) == 1, "18 penalty minutes to 6 and a power-play goal against: the penalties are the losers' cause")
	var tired := _sheet([[1, 100, 0, "a", EV, false], [3, 300, 0, "b", EV, false], [3, 900, 0, "c", EV, false]], {"context": {"rest": [3, 1], "trip": [0, 1]}})
	_check("tired" in rules.call(tired), "the second night of a back-to-back against a rested team, two goals against in the third: tired legs")
	tired["context"]["rest"] = [1, 1]
	_check(not "tired" in rules.call(tired), "both teams played the night before: no such cause")
	var flattered := _sheet([[1, 100, 0, "a", EV, false], [2, 300, 1, "d", EV, false], [3, 200, 0, "b", EV, false], [3, 1150, 0, "c", EV, true]])
	_check("flattered" in rules.call(flattered) and not "flattered" in rules.call(_sheet(PLAIN)), "an empty-net goal that turned 2-1 into 3-1 is known as that")
	# The articles: the phases are told, a goal by itself only when it mattered, and nothing the sheet lacks.
	var faults: Array[String] = []
	for facts: Dictionary in [comeback, wild, stolen, power, wide, rough, tired, flattered]:
		for style: String in ProceduralWriter.STYLES:
			ProceduralWriter.style_override = style
			var text := ProceduralWriter.new().write(facts)
			for problem in FactCheck.problems(text, facts):
				faults.append("%s: %s" % [problem, text["headline"]])
			faults.append_array(_faults(text))
			if not (text["order"] as Array).has("phase") or (text["order"] as Array).size() != (text["paragraphs"] as Array).size():
				faults.append("no phase paragraph, or the order does not match the paragraphs: %s" % [text["order"]])
			for rule: String in text["links"]:
				if not rule in rules.call(facts):
					faults.append("a cause the rules do not give: %s" % rule)
	ProceduralWriter.style_override = ""
	_check(faults.is_empty(), "these games are written in all three voices with their facts intact, phase paragraphs, and only causes the rules give (%s)" % [faults.slice(0, 4)])
	var text := ProceduralWriter.new().write(wild)
	_check(int(text["goals_told"]) <= 5 and not " ".join(text["paragraphs"]).contains("more goals"), "an eleven-goal game names %d goals one by one and has no \"more goals\" bridge" % int(text["goals_told"]))
