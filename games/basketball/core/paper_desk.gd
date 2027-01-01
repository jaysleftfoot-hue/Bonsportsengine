class_name PaperDesk
extends RefCounted
## Writes the front page of The Bracket Bugle (ui/paper.json): the story of the user's last game from its box score, or what
## the year is about when no game was played lately. Only things that happened and that everybody can see are in it. The same
## day always has the same paper, and the league's luck is never touched.

const FILE := "res://ui/paper.json"
const CLOSE := 4
const ROUT := 20
## Points behind at half-time that make a comeback.
const BACK := 6
const FRESH := 8

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _data


## { headline, subhead, paragraphs, caption, player, fixture, strip, briefs, scores, leaders, table, top }
static func front(league: League) -> Dictionary:
	var us := league.user_team
	var page := {"player": null, "fixture": null, "caption": ""}
	var last: Fixture = null
	for fixture in league.fixtures:
		if fixture.result and fixture.involves(us):
			last = fixture
	if last and league.phase in [League.SEASON, League.CONFERENCE_WEEK, League.PLAYOFFS] and not last.result.box.is_empty() and league.day - last.day <= FRESH:
		_story(league, last, page)
	else:
		_between(league, page)
	var when := "Week %d" % (league.day / 7 + 1)
	if league.phase != League.SEASON:
		when = {League.PRESEASON: "Preseason", League.CONFERENCE_WEEK: "Conference week", League.PLAYOFFS: "Tournament time"}.get(league.phase, "Summer edition")
	page["strip"] = ["%s edition" % us.school, league.date_text(league.day, true), when]
	page["briefs"] = _briefs(league)
	page["scores"] = _scores(league, page["fixture"])
	page["leaders"] = _leaders(league)
	page["table"] = league.table(us.conference)
	var ranked := league.teams.filter(func(team: Team) -> bool: return team.rank > 0)
	ranked.sort_custom(func(a: Team, b: Team) -> bool: return a.rank < b.rank)
	page["top"] = ranked.slice(0, 10)
	return page


static func _story(league: League, game: Fixture, page: Dictionary) -> void:
	var us := league.user_team
	var mine := 0 if game.home == us else 1
	var them := game.other(us)
	var score := game.result.score
	var won := score[mine] > score[1 - mine]
	var winner := us if won else them
	var loser := them if won else us
	var side := mine if won else 1 - mine
	var margin := absi(score[0] - score[1])
	var half: Array = game.result.periods[0]
	var hole := maxi(int(half[1 - side]) - int(half[side]), 0)
	var ours := _stars(league, game, mine)
	var theirs := _stars(league, game, 1 - mine)
	var best := ours if won else theirs
	var key := "%d/%d/%d" % [league.year, game.id, score[0] * 200 + score[1]]
	var text_score := "%d-%d" % [score.max(), score.min()]
	var facts := {"us": us.school, "them": them.school, "score": text_score, "margin": BsePress.number(margin), "hole": BsePress.number(hole), "theirrank": str(them.rank) if them.rank > 0 else "",
		"star": ours[0][0].last_name if not ours.is_empty() else "", "theirstar": theirs[0][0].last_name if not theirs.is_empty() else ""}
	var type := "win" if won else "loss"
	if game.kind == Fixture.Kind.TOURNAMENT and won and league.national and league.national.champion == us.id:
		type = "title"
	elif game.kind == Fixture.Kind.TOURNAMENT and not won:
		type = "out"
	elif game.result.overtimes() > 0:
		type += "_extra"
	elif won and them.rank > 0 and them.rank <= 15 and us.rank == 0:
		type = "win_upset"
	elif hole >= BACK:
		type += "_back"
	elif margin >= ROUT:
		type += "_rout"
	elif margin <= CLOSE:
		type += "_close"
	page["fixture"] = game
	page["headline"] = BsePress.write(key, data()["headlines"][type], facts)
	var run := 0
	while run < us.results.size() and us.results[-1 - run] == us.results[-1]:
		run += 1
	if run >= 3:
		page["subhead"] = "That makes %s %s in a row, and the record is %s" % [BsePress.number(run), "wins" if won else "losses", us.record_text()]
	elif not best.is_empty():
		page["subhead"] = "%s %s" % [best[0][0].full_name(), best[0][1]]
	else:
		page["subhead"] = "%s is %s" % [us.school, us.record_text()]
	var text: Array[String] = []
	var number := BsePress.an(score.max()).get_slice(" ", 0) + " " + text_score
	text.append(BsePress.write(key + "/open", [
		"%s %s %s %s on {day}, %s." % [us.school, "beat" if won else "lost to", them.school, "on a neutral floor" if game.neutral else ("at home" if mine == 0 else "on the road"), text_score],
		"{day} brought %s %s for %s against %s." % [number, "win" if won else "loss", us.school, them.school],
		"It ended %s on {day}, and %s had the last word." % [text_score, winner.school]], {"day": _weekday(league, game.day)}) + " " + _turn(game, side, winner, loser, hole))
	if not best.is_empty():
		var words: String = "%s led the way for %s." % [best[0][0].last_name, winner.school] if best[0][1] in page["subhead"] else "%s %s for %s." % [best[0][0].full_name(), best[0][1], winner.school]
		for row: Array in best.slice(1, 3):
			words += " %s %s." % [row[0].full_name(), row[1]]
		text.append(words)
	var others := theirs if won else ours
	if not others.is_empty():
		text.append("%s got the most out of %s, who %s." % [loser.school, others[0][0].full_name(), others[0][1]])
	var shots: Array = game.result.totals
	if not (shots[mine] as Dictionary).is_empty():
		text.append("%s made %d of %d shots and %d of %d threes. %s made %d of %d." % [us.school, shots[mine]["fgm"], shots[mine]["fga"], shots[mine]["tpm"], shots[mine]["tpa"], them.school, shots[1 - mine]["fgm"], shots[1 - mine]["fga"]])
	if type == "title":
		text.append("%s is the champion of the country and finishes %s." % [us.school, us.record_text()])
	elif type == "out":
		text.append("That ends the season for %s, which finished %s." % [us.school, us.record_text()])
	else:
		text.append(_standing(league))
	var hurt := us.roster.filter(func(player: Player) -> bool: return player.injury_days > 0 and player.injury != "")
	if not hurt.is_empty():
		hurt.sort_custom(func(a: Player, b: Player) -> bool: return a.overall() > b.overall())
		text.append("Out hurt: %s." % BsePress.list(hurt.slice(0, 3).map(func(player: Player) -> String: return "%s (%s, %s)" % [player.full_name(), player.injury.to_lower(), BsePress.count(player.injury_days, "more day")])))
	_add_next(league, text)
	page["paragraphs"] = text
	if ours.is_empty():
		page["player"] = _best(us)
		page["caption"] = _title(page["player"])
	else:
		page["player"] = ours[0][0]
		page["caption"] = "%s %s." % [ours[0][0].full_name(), ours[0][1]] if not ours[0][1] in page["subhead"] else _title(ours[0][0])


static func _turn(game: Fixture, side: int, winner: Team, loser: Team, hole: int) -> String:
	var halves := game.result.periods
	if game.result.overtimes() > 0:
		return "Forty minutes were not enough to settle it."
	var second := "%d-%d" % [int(halves[1][side]), int(halves[1][1 - side])]
	if hole > 0:
		return "%s was down by %s at the half and won the second %s." % [winner.school, BsePress.number(hole), second]
	var lead := int(halves[0][side]) - int(halves[0][1 - side])
	if lead == 0:
		return "It was even at the half, and %s won the second %s." % [winner.school, second]
	return "%s led by %s at the half%s." % [winner.school, BsePress.number(lead), ", and %s never got all the way back" % loser.school if int(halves[1][1 - side]) >= int(halves[1][side]) else (" and kept adding to it" if lead >= 10 else " and pulled away after it")]


## Who stood out on one side: [player, what he did], the best first.
static func _stars(league: League, game: Fixture, side: int) -> Array:
	var found: Array = []
	for id: String in game.result.box:
		var line: Dictionary = game.result.box[id]
		if int(line["side"]) != side or int(line["pts"]) <= 0:
			continue
		var player := league.find_player(int(id))
		if player == null:
			continue
		var boards := int(line["orb"]) + int(line["drb"])
		var parts: Array = [BsePress.count(int(line["pts"]), "point")]
		for one: Array in [[boards, "rebound", 4], [int(line["ast"]), "assist", 3], [int(line["blk"]), "block", 3], [int(line["stl"]), "steal", 3]]:
			if one[0] >= one[2]:
				parts.append(BsePress.count(one[0], one[1]))
		found.append([player, "had " + BsePress.list(parts), int(line["pts"]) + boards * 0.9 + int(line["ast"]) * 1.2 + (int(line["stl"]) + int(line["blk"])) * 1.5 - int(line["tov"])])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	return found.slice(0, 3)


static func _weekday(league: League, day: int) -> String:
	return ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][league.weekday(day)]


static func _standing(league: League) -> String:
	var us := league.user_team
	return "%s is now %s and %s in the %s%s." % [us.school, us.record_text(), BsePress.ordinal(league.table(us.conference).find(us) + 1), league.conference(us.conference)["name"], ", ranked %s in the country" % BsePress.ordinal(us.rank) if us.rank > 0 else ""]


static func _add_next(league: League, text: Array[String]) -> void:
	var next := league.next_game()
	if next:
		var other := next.other(league.user_team)
		text.append("Next up: %s (%s) %s on %s." % [other.ranked_name(), other.record_text(), "on a neutral floor" if next.neutral else ("at home" if next.home == league.user_team else "on the road"), league.date_text(next.day)])


static func _best(team: Team) -> Player:
	var men := team.roster.duplicate()
	men.sort_custom(func(a: Player, b: Player) -> bool: return a.overall() > b.overall())
	return men[0] if not men.is_empty() else null


static func _title(player: Player) -> String:
	return "%s, %s" % [player.full_name(), DraftBoard.JOBS.get(player.position, player.position)]


static func _between(league: League, page: Dictionary) -> void:
	var us := league.user_team
	var next := league.next_game()
	var phase := "rest"
	match league.phase:
		League.PRESEASON: phase = "preseason"
		League.LEAVING: phase = "leaving"
		League.PORTAL: phase = "portal"
		League.CONFERENCE_WEEK: phase = "waiting"
		League.PLAYOFFS: phase = "waiting" if next else "watching"
		_: phase = "opening" if us.games() == 0 else "rest"
	var facts := {"us": us.school, "season": league.season_text(), "record": us.record_text(), "place": str(league.preseason_place(us))}
	if next:
		facts["them"] = next.other(us).school
		facts["date"] = league.date_text(next.day)
	var last: Dictionary = league.history[-1] if not league.history.is_empty() else {}
	if not last.is_empty():
		var champion := league.team_by_id(str(last["champion_id"]))
		facts.merge({"championfull": last["champion"], "champion": champion.school if champion else last["champion"], "loser": last["runner_up"], "finalscore": last["score"], "event": league.playoffs_nickname()})
	var words: Dictionary = data()["phases"][phase]
	var key := "%d/%s/%s/%d" % [league.year, phase, us.id, league.day / 7]
	page["headline"] = BsePress.write(key, words["headlines"], facts)
	var text: Array[String] = [BsePress.write(key, [words["text"]], facts)]
	page["subhead"] = "%s %s %s" % [us.school, "finished" if phase in ["watching", "leaving", "portal"] else "is", us.record_text()] if us.games() > 0 else "%s gets ready for %s" % [us.school, league.season_text()]
	if phase == "leaving" and last.has("awards"):
		var honored: Dictionary = last["awards"].get("player", {})
		if not honored.is_empty():
			text.append("%s of %s is the player of the year." % [honored["name"], league.team_by_id(str(honored["team_id"])).school])
		text.append("%s ended the year at %s." % [us.school, us.record_text()])
	elif us.games() > 0 and phase in ["rest", "waiting"]:
		text.append(_standing(league))
	var men := us.roster.duplicate()
	men.sort_custom(func(a: Player, b: Player) -> bool: return a.overall() > b.overall())
	if men.size() > 3 and not phase in ["leaving", "portal"]:
		text.append("The names to know in %s: %s." % [us.school, BsePress.list(men.slice(0, 3).map(func(player: Player) -> String: return "%s (%s)" % [player.full_name(), player.position]))])
	if phase != "opening":
		_add_next(league, text)
	page["paragraphs"] = text.filter(func(one: String) -> bool: return one != "")
	page["player"] = _best(us)
	page["caption"] = _title(page["player"]) if page["player"] else ""


static func _briefs(league: League) -> Array:
	var found: Array = []
	for i in range(league.news.size() - 1, -1, -1):
		var one: Dictionary = league.news[i]
		if found.size() < 7:
			found.append([league.date_text(int(one["day"])) if int(one["year"]) == league.year else "", one["text"]])
	return found


## The last day that had games, the best teams first, without the one the story is about.
static func _scores(league: League, told: Fixture) -> Array:
	var played := league.fixtures.filter(func(fixture: Fixture) -> bool: return fixture.result != null and fixture != told)
	if played.is_empty():
		return []
	var day: int = played.map(func(fixture: Fixture) -> int: return fixture.day).max()
	var found := played.filter(func(fixture: Fixture) -> bool: return fixture.day == day)
	found.sort_custom(func(a: Fixture, b: Fixture) -> bool: return a.home.power + a.away.power > b.home.power + b.away.power)
	return found.slice(0, 6)


## [title, key, players] for points and rebounds a game.
static func _leaders(league: League) -> Array:
	var found: Array = []
	for one: Array in [["Points a game", "pts"], ["Rebounds a game", "reb"]]:
		# Only the best five are kept on the way: sorting every player of the country would take long.
		var rows: Array = []
		for team in league.teams:
			var least := maxf(team.games() * 0.6, 1.0)
			for player in team.roster:
				if int(player.stats.get("gp", 0)) < least:
					continue
				var value := Player.average(player.stats, one[1])
				if rows.size() == 5 and value <= float(rows[-1][1]):
					continue
				var at := 0
				while at < rows.size() and float(rows[at][1]) >= value:
					at += 1
				rows.insert(at, [player, value, team])
				rows.resize(mini(rows.size(), 5))
		if not rows.is_empty():
			found.append([one[0], one[1], rows])
	return found
