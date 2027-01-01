class_name PaperDesk
extends RefCounted
## Writes the front page of each game's newspaper, see data/papers.json: the story of the user's last game from its box
## score, or what the year is about between seasons, with the scores, tables and news around it. Only things that happened and
## that everybody can see are in it. Nothing touches the luck of the league, and the same day always has the same paper.

const FILE := "res://data/papers.json"
## Points that make a game close and a rout.
const CLOSE := {Sport.FOOTBALL: 4, Sport.BASEBALL: 1, Sport.BASKETBALL: 4}
const ROUT := {Sport.FOOTBALL: 20, Sport.BASEBALL: 6, Sport.BASKETBALL: 19}
const BACK := {Sport.FOOTBALL: 10, Sport.BASEBALL: 3, Sport.BASKETBALL: 10}
## Days a game stays the top story.
const FRESH := 9

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _data


static func style(w: World) -> Dictionary:
	return data()["papers"][w.edition()]


## { headline, subhead, paragraphs, caption, man, game, lines, standings, leaders, scores, briefs, strip }
static func front(w: World) -> Dictionary:
	var page := {"man": null, "game": {}, "caption": ""}
	var game := w.last_game
	if w.phase in ["season", "playoffs"] and not w.drafting and game.has("box") and (game["box"] as Dictionary).has("men") and w.today - int(game["day"]) <= FRESH:
		_story(w, game, page)
	else:
		_between(w, page)
	page["strip"] = ["%s edition" % w.user.city, w.date_text(w.today, true), {"season": "Week %d" % (w.today / 7 + 1), "playoffs": "Playoffs"}.get(w.phase, "Between seasons")]
	page["standings"] = _standings(w)
	page["leaders"] = _leaders(w)
	page["scores"] = _scores(w, game if not (page["game"] as Dictionary).is_empty() else {})
	page["briefs"] = _briefs(w, page["headline"])
	return page


## The name of a club in a sentence: its city, unless the other one is from there too.
static func called(club: Club, other: Club) -> String:
	return club.city if other == null or club.city != other.city else club.full()


# After a game

static func _story(w: World, game: Dictionary, page: Dictionary) -> void:
	var mine := 1 if game["home"] == w.user else 0
	var clubs: Array[Club] = [game["away"], game["home"]]
	var score: Array[int] = [int(game["away_score"]), int(game["home_score"])]
	var us := clubs[mine]
	var them := clubs[1 - mine]
	var won: bool = score[mine] > score[1 - mine]
	var winner := mine if won else 1 - mine
	var margin := absi(score[0] - score[1])
	var card: Dictionary = game["box"]
	var line: Array = card["line"]
	var long := _extra(w, card)
	var hole := _hole(line, winner)
	var key := "%s/%d/%d/%d" % [w.edition(), w.year, int(game["day"]), score[0] * 200 + score[1]]
	var ours := _stars(w, card, us)
	var theirs := _stars(w, card, them)
	var facts := {"us": called(us, them), "them": called(them, us), "score": "%d-%d" % [maxi(score[0], score[1]), mini(score[0], score[1])], "margin": BsePress.number(margin), "hole": BsePress.number(hole), "a_hole": BsePress.an(hole), "a_score": "%s %d-%d" % [BsePress.an(maxi(score[0], score[1])).get_slice(" ", 0), maxi(score[0], score[1]), mini(score[0], score[1])],
		"star": ours[0][0].last if not ours.is_empty() else "", "theirstar": theirs[0][0].last if not theirs.is_empty() else "", "innings": str((line[0] as Array).size()) if w.sport == Sport.BASEBALL else ""}
	var kind := "win" if won else "loss"
	var type := kind
	if long:
		type += "_extra"
	elif hole >= BACK[w.sport]:
		type += "_back"
	elif w.sport == Sport.BASEBALL and mini(score[0], score[1]) == 0:
		type += "_blank"
	elif margin >= ROUT[w.sport]:
		type += "_rout"
	elif margin <= CLOSE[w.sport]:
		type += "_close"
	var lines: Dictionary = data()["headlines"][w.sport]
	var pool: Array = (lines.get(type, lines[kind]) as Array).duplicate()
	if w.college:
		pool.append_array(data()["campus"].get(type, []))
	page["headline"] = BsePress.write(key, pool, facts)
	page["game"] = game
	page["subhead"] = _subhead(w, us, them, won, ours if won else theirs, ours)
	var text: Array[String] = []
	var where: String = {true: "at home", false: "on the road"}[mine == 1]
	var opening := BsePress.write(key + "/open", [
		"{us} {beat} {them} %s on {day}, {score}." % where,
		"It ended {score} on {day}, and {us} took the {result} back home." if mine == 0 else "It ended {score} on {day}, and the home crowd went home {mood}.",
		"{day} brought {a_score} {result} for {us} against {them}."], facts.merged({"beat": "beat" if won else "lost to", "result": "win" if won else "loss", "mood": "happy" if won else "quiet", "day": _weekday(w, int(game["day"]))}))
	text.append(opening + " " + _turn(w, card, clubs, winner, hole, long))
	var best := ours if won else theirs
	var side := called(clubs[winner], clubs[1 - winner])
	if not best.is_empty():
		# The line under the headline has his numbers already, or they come here.
		var words: String = "%s led the way for %s." % [best[0][0].last, side] if best[0][1] in page["subhead"] else "%s %s for %s." % [best[0][0].full(), best[0][1], side]
		for row: Array in best.slice(1, 3):
			words += " %s %s." % [row[0].full(), row[1]]
		text.append(words)
	var others := theirs if won else ours
	if not others.is_empty():
		text.append(BsePress.write(key + "/other", ["For {side}, {man} {did}.", "{side} got the most out of {man}, who {did}.", "{man} {did} for {side}."], {"side": called(clubs[1 - winner], clubs[winner]), "man": others[0][0].full(), "did": others[0][1]}))
	var stand := _standing(w)
	if stand != "":
		text.append(stand)
	var hurt := us.men.filter(func(man: Man) -> bool: return man.hurt != "" and man.weeks_out > 0)
	if not hurt.is_empty():
		hurt.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
		text.append("Out hurt: %s." % BsePress.list(hurt.slice(0, 3).map(func(man: Man) -> String: return "%s (%s, %s)" % [man.full(), man.hurt.to_lower(), BsePress.count(man.weeks_out, "more week")])))
	var next := _next(w)
	if next != "":
		text.append(next)
	page["paragraphs"] = text
	if not ours.is_empty():
		page["man"] = ours[0][0]
		page["caption"] = "%s %s." % [ours[0][0].full(), ours[0][1]] if not ours[0][1] in page["subhead"] else _title(w, ours[0][0])
	else:
		page["man"] = us.best()
		page["caption"] = _title(w, us.best())


static func _extra(w: World, card: Dictionary) -> bool:
	return (card["line"][0] as Array).size() > 9 if w.sport == Sport.BASEBALL else int(card.get("extra", 0)) > 0


## How far behind the winner was after one of the parts of the game.
static func _hole(line: Array, winner: int) -> int:
	var sums := [0, 0]
	var deep := 0
	for i in mini(line[0].size(), line[1].size()):
		for side in 2:
			sums[side] += int(line[side][i])
		deep = maxi(deep, sums[1 - winner] - sums[winner])
	return deep


static func _weekday(w: World, day: int) -> String:
	return w.date_text(day, true).get_slice(",", 0)


static func _subhead(w: World, us: Club, them: Club, won: bool, best: Array, ours: Array) -> String:
	var run := 0
	while run < us.results.size() and us.results[-1 - run] == us.results[-1]:
		run += 1
	if w.phase == "season" and run >= 3 and us.results[-1] == won:
		return "That makes %s %s in a row, and the record is %s" % [BsePress.number(run), "wins" if won else "losses", us.record()]
	if not best.is_empty():
		return "%s %s" % [best[0][0].full(), best[0][1]]
	return "%s is %s after the %s" % [called(us, them), us.record(), "win" if won else "loss"]


## Where the game was decided.
static func _turn(w: World, card: Dictionary, clubs: Array[Club], winner: int, hole: int, long: bool) -> String:
	var line: Array = card["line"]
	var one := called(clubs[winner], clubs[1 - winner])
	var two := called(clubs[1 - winner], clubs[winner])
	var words := ""
	if hole >= BACK[w.sport]:
		words = "%s was down by %s at one point, and still won it. " % [one, BsePress.number(hole)]
	if long:
		return words + ("It took %d innings." % line[0].size() if w.sport == Sport.BASEBALL else "Nothing was settled until overtime.")
	var at := -1
	var most := 0
	for i in line[winner].size():
		var gap := int(line[winner][i]) - (int(line[1 - winner][i]) if i < line[1 - winner].size() else 0)
		if gap > most:
			most = gap
			at = i
	if at < 0 or most < 2:
		return words.strip_edges()
	var part := BsePress.ordinal(at + 1)
	if w.sport == Sport.BASEBALL:
		return words + "%s scored %s in the %s%s." % [one, BsePress.count(int(line[winner][at]), "run"), part, ", and that was the difference" if most >= _margin(line) else ""]
	var quarter := {"one": one, "two": two, "part": part, "count": "%d-%d" % [int(line[winner][at]), int(line[1 - winner][at])]}
	return words + BsePress.write("%s/%s/%d" % [one, two, w.today], ["The big stretch was the {part} quarter, which {one} won {count}.", "{one} won the {part} quarter {count}, its best of the day.", "{two} lost the {part} quarter {count} and will want that one back."], quarter)


static func _margin(line: Array) -> int:
	var sums: Array = line.map(func(part: Array) -> int: return part.reduce(func(a: int, b: Variant) -> int: return a + int(b), 0))
	return absi(sums[0] - sums[1])


static func _title(w: World, man: Man) -> String:
	return "%s, %s" % [man.full(), (Sport.PLACES[w.sport][man.place][5] as String).to_lower()]


## Who stood out for a club: [man, what he did], the best first.
static func _stars(w: World, card: Dictionary, club: Club) -> Array:
	var found: Array = []
	var men: Dictionary = card["men"]
	var sides: Dictionary = card.get("sides", {})
	for man: Variant in men:
		# Somebody who has left the league since is no longer in the save.
		if not man is Man or sides.get(man, man.club) != club:
			continue
		var did: Dictionary = men[man]
		var row: Array = _deed(w, card, man, func(what: String) -> int: return int(did.get(what, 0)))
		if row[0] > 0.0:
			found.append([man, row[1], row[0]])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	return found.slice(0, 3)


static func _deed(w: World, card: Dictionary, man: Man, n: Callable) -> Array:
	match w.sport:
		Sport.BASKETBALL:
			var boards: int = n.call("orb") + n.call("drb")
			var parts: Array = [BsePress.count(n.call("pts"), "point")]
			if boards >= 4:
				parts.append(BsePress.count(boards, "rebound"))
			if n.call("ast") >= 3:
				parts.append(BsePress.count(n.call("ast"), "assist"))
			if n.call("blk") >= 3:
				parts.append(BsePress.count(n.call("blk"), "block"))
			if n.call("stl") >= 3:
				parts.append(BsePress.count(n.call("stl"), "steal"))
			return [n.call("pts") + boards * 0.9 + n.call("ast") * 1.2 + (n.call("stl") + n.call("blk")) * 1.5 - n.call("tov") * 1.2 if n.call("pts") > 0 else 0.0, "had " + BsePress.list(parts)]
		Sport.BASEBALL:
			if n.call("pa") > 0:
				var extras: Array = []
				if n.call("hr") > 0:
					extras.append(BsePress.count(n.call("hr"), "home run", "a"))
				if n.call("rbi") > 0:
					extras.append("an RBI" if n.call("rbi") == 1 else "%s RBI" % BsePress.number(n.call("rbi")))
				elif n.call("r") > 0:
					extras.append(BsePress.count(n.call("r"), "run", "a"))
				return [n.call("h") * 1.0 + n.call("hr") * 3.0 + n.call("rbi") * 1.4 + n.call("r") * 0.5 - 0.9 if n.call("h") > 0 else 0.0, "went %d-for-%d%s" % [n.call("h"), n.call("ab"), " with " + BsePress.list(extras) if not extras.is_empty() else ""]]
			var outs: int = n.call("outs")
			if outs < 9:
				return [0.0, ""]
			var innings := "%d.%d innings" % [outs / 3, outs % 3] if outs % 3 > 0 else "%d innings" % (outs / 3)
			return [outs / 3.0 * 0.9 - n.call("er") * 1.8 + n.call("k") * 0.35 + 1.5 * int(man == card.get("winner")), "%s %s, with %s and %s" % ["got the win in" if man == card.get("winner") else "pitched", innings, BsePress.count(n.call("er"), "earned run"), BsePress.count(n.call("k"), "strikeout")]]
	var ways: Array = []
	if n.call("att") > 4:
		ways.append([n.call("yds") / 22.0 + n.call("td") * 4.0 - n.call("int") * 3.0, "threw for %d yards%s%s" % [n.call("yds"), " and " + BsePress.count(n.call("td"), "touchdown", "a") if n.call("td") > 0 else "", ", with %s" % BsePress.count(n.call("int"), "interception") if n.call("int") > 0 else ""]])
	if n.call("ryds") > 0:
		ways.append([n.call("ryds") / 9.0 + n.call("rtd") * 5.0, "ran for %d yards%s" % [n.call("ryds"), " and " + BsePress.count(n.call("rtd"), "touchdown", "a") if n.call("rtd") > 0 else ""]])
	if n.call("rec") > 0:
		ways.append([n.call("cyds") / 9.0 + n.call("ctd") * 5.0, "caught %s for %d yards%s" % [BsePress.count(n.call("rec"), "pass", "a").replace("passs", "passes"), n.call("cyds"), " and " + BsePress.count(n.call("ctd"), "touchdown", "a") if n.call("ctd") > 0 else ""]])
	if n.call("tkl") + n.call("sack") + n.call("dint") > 0:
		var parts: Array = []
		for one: Array in [["tkl", "tackle", "a"], ["sack", "sack", "a"], ["dint", "interception", "an"]]:
			if n.call(one[0]) > 0:
				parts.append(BsePress.count(n.call(one[0]), one[1], one[2]))
		ways.append([n.call("tkl") * 0.6 + n.call("sack") * 4.0 + n.call("dint") * 5.5, "had " + BsePress.list(parts)])
	if ways.is_empty():
		return [0.0, ""]
	ways.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return ways[0]


static func _standing(w: World) -> String:
	var us := w.user
	if w.phase == "playoffs":
		for tie: Dictionary in w.bracket[-1] + w.bowls + (w.other_bracket[-1] if not w.other_bracket.is_empty() else []):
			if us in [tie["a"], tie["b"]]:
				var won: int = tie["won_a"] if tie["a"] == us else tie["won_b"]
				var lost: int = tie["won_b"] if tie["a"] == us else tie["won_a"]
				if tie["winner"] == null and int(tie.get("need", 1)) > 1 and won + lost > 0:
					return "The series stands at %d-%d %s." % [maxi(won, lost), mini(won, lost), "for " + us.city if won > lost else ("for the other side" if lost > won else "")] if won != lost else "The series is even at %d-%d." % [won, lost]
				if tie["winner"] == us:
					return "%s is through and waits for the next round." % us.city
		if not w.alive(us):
			return "That ends the season for %s, which finished %s." % [us.city, us.record()]
		return ""
	return "%s is now %s and %s%s." % [us.city, us.record(), w.place_text(us), ", ranked %s in the country" % BsePress.ordinal(us.rank) if us.rank > 0 and w.college else ""]


static func _next(w: World) -> String:
	if w.phase != "season":
		return ""
	var game := w.next_game(w.user)
	if game.is_empty():
		return ""
	var other: Club = game["away"] if game["home"] == w.user else game["home"]
	return "Next up: %s (%s) %s on %s." % [called(other, w.user), other.record(), "at home" if game["home"] == w.user else "on the road", w.date_text(int(game["day"]), true).rsplit(",", true, 1)[0]]


# Between games

static func _between(w: World, page: Dictionary) -> void:
	var us := w.user
	var phase: String = "draft" if w.drafting else ({"season": "opening", "playoffs": "opening" if w.alive(us) else "watching"}.get(w.phase, w.phase))
	var words: Dictionary = data()["phases"].get(phase, data()["phases"]["camp"])
	var facts := {"us": us.city, "year": str(w.year), "record": us.record()}
	var last: Dictionary = w.history[0] if not w.history.is_empty() else {}
	if not last.is_empty():
		var winner := w.by_id(last.get("champion_id", ""))
		facts["champion"] = winner.city if winner else last["champion"]
		facts["champion_name"] = last["champion"]
	var game := w.next_game(us) if w.phase == "season" else {}
	if not game.is_empty():
		var other: Club = game["away"] if game["home"] == us else game["home"]
		facts.merge({"them": called(other, us), "at": "at home against" if game["home"] == us else "on the road at", "date": w.date_text(int(game["day"]), true).rsplit(",", true, 1)[0]})
	var key := "%s/%d/%s/%s" % [w.edition(), w.year, phase, us.id]
	page["headline"] = BsePress.write(key, words["headlines"], facts)
	var text: Array[String] = []
	var lead := BsePress.write(key, [words["text"]], facts)
	if phase == "opening" and w.phase == "playoffs":
		page["headline"] = BsePress.write(key, ["{us} gets ready for the playoffs", "Now it counts: {us} is in", "{us} waits for its playoff start"], facts)
		lead = "%s finished %s and still has a shot at the title. From here on, losing sends people home." % [us.city, us.record()]
	elif phase == "opening" and not us.results.is_empty():
		page["headline"] = BsePress.write(key + str(w.today / 7), ["A few days off for {us}", "{us} catches its breath", "{us} rests up for {them}"], facts)
		lead = "%s is %s and has a little time before the next one." % [us.city, us.record()]
	if lead != "":
		text.append(lead)
	var best := us.best()
	page["man"] = best
	if phase == "opening":
		page["subhead"] = "%s in the standings: %s" % [us.full(), w.place_text(us)] if not us.results.is_empty() else "%s leads the %s into %d" % [best.full(), us.name, w.year]
		if us.results.is_empty():
			var peers := w.table(us.group, us.division).duplicate()
			peers.sort_custom(func(a: Club, b: Club) -> bool: return a.overall > b.overall)
			text.append("On paper %s looks like number %d of %d in its %s. The favorite is the %s." % [us.city, peers.find(us) + 1, peers.size(), "conference" if w.college else "division", peers[0].full()])
		var next := _next(w)
		if next != "" and not us.results.is_empty():
			text.append(next)
	elif phase == "watching":
		page["subhead"] = "A year of %s, and %s" % [us.record(), w.place_text(us)]
	elif not last.is_empty() and w.phase != "season" and int(last["year"]) == w.year:
		page["subhead"] = "%s finished %s" % [us.city, last["record"]]
		text.append("%s ended the year at %s. The last word on it: %s." % [us.city, last["record"], (last["finish"] as String).left(1).to_lower() + (last["finish"] as String).substr(1)])
		for award: Array in (last.get("awards", []) as Array).slice(0, 2):
			text.append("%s: %s (%s)." % [award[0], award[1], award[3]])
	else:
		page["subhead"] = "%s is %s" % [us.full(), us.record()]
	var stays: Array = us.men.duplicate()
	stays.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	if stays.size() > 3:
		text.append("The names to know in %s: %s." % [us.city, BsePress.list(stays.slice(0, 3).map(func(man: Man) -> String: return "%s (%s)" % [man.full(), man.place]))])
	page["paragraphs"] = text
	page["caption"] = _title(w, best)


# What is around the story

static func _standings(w: World) -> Dictionary:
	var own := w.table(w.user.group, w.user.division)
	var at := own.find(w.user)
	var from := clampi(at - 5, 0, maxi(own.size() - 8, 0))
	var title: String = w.groups[w.user.group] if w.user.division == "" else "%s %s" % [w.groups[w.user.group], w.user.division]
	return {"title": title, "from": from, "clubs": own.slice(from, from + 8)}


## [title, the numbers' name, the men], for the two or three things everybody looks at first.
static func _leaders(w: World) -> Array:
	var found: Array = []
	var hitters: Array = Sport.PLACES[Sport.BASEBALL].keys().filter(func(place: String) -> bool: return not place in ["SP", "RP"])
	var wanted: Array = {
		Sport.FOOTBALL: [["Passing yards", "YDS", ["QB"], false], ["Rushing yards", "YDS", ["HB"], false]],
		Sport.BASEBALL: [["Home runs", "HR", hitters, false], ["Earned run average", "ERA", ["SP"], true]],
		Sport.BASKETBALL: [["Points a game", "PTS", Sport.PLACES[Sport.BASKETBALL].keys(), false], ["Rebounds a game", "REB", Sport.PLACES[Sport.BASKETBALL].keys(), false]],
	}[w.sport]
	for one: Array in wanted:
		var men := w.leaders(one[1], one[2], 5, one[3])
		if not men.is_empty():
			found.append([one[0], one[1], men])
	return found


## The results of the last day that had any, the best clubs first, without the game the story is about.
static func _scores(w: World, told: Dictionary) -> Array:
	var day := -1
	var found: Array = []
	var all: Array = []
	for i in range(mini(w.cursor, w.games.size()) - 1, -1, -1):
		var game := w.games[i]
		if day >= 0 and int(game["day"]) < day - (6 if w.sport == Sport.FOOTBALL else 0):
			break
		day = maxi(day, int(game["day"]))
		if not is_same(game, told):
			all.append(game)
	if w.phase == "playoffs":
		all.clear()
		# The last game of every other tie of this round.
		for tie: Dictionary in w.bracket[-1] + w.bowls + (w.other_bracket[-1] if not w.other_bracket.is_empty() else []):
			if not (tie["games"] as Array).is_empty() and not w.user in [tie["a"], tie["b"]]:
				var game: Array = tie["games"][-1]
				all.append({"away": game[0], "away_score": game[1], "home": game[2], "home_score": game[3]})
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["home"].overall + a["away"].overall > b["home"].overall + b["away"].overall)
	for game: Dictionary in all.slice(0, 8):
		var home: bool = game["home_score"] > game["away_score"]
		found.append([game["home" if home else "away"], maxi(game["home_score"], game["away_score"]), game["away" if home else "home"], mini(game["home_score"], game["away_score"])])
	return found


static func _briefs(w: World, headline: String) -> Array:
	var found: Array = []
	for one: Array in w.news:
		if one[1] != headline and found.size() < 8:
			found.append([w.date_text(one[0]) if int(one[0]) <= w.today else "", one[1]])
	return found
