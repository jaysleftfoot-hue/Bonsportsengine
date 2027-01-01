class_name SeasonRun
extends RefCounted
## Plays whole years of one edition and checks the numbers. Started by season_tests.gd.

var bad := 0
var lines: Array[String] = []


func say(words: String) -> void:
	lines.append(words)


func check(good: bool, words: String) -> void:
	say("  %s  %s" % ["ok  " if good else "FAIL", words])
	bad += int(not good)


func run(edition: String, years: int, luck: int) -> void:
	var t := Time.get_ticks_msec()
	var w := World.make(edition.get_slice("_", 0), edition.ends_with("college"), "", luck)
	say("%s: made in %d ms, %d clubs, %d games" % [edition, Time.get_ticks_msec() - t, w.clubs.size(), w.games.size()])
	var champions: Array = []
	for number in years:
		_year(w, number)
		champions.append(w.history[0]["champion"])
	check(champions.size() == years, "Champions: %s" % ", ".join(champions))
	say("%s: %s" % [edition, "ALL GOOD" if bad == 0 else "%d BAD" % bad])


func _year(w: World, number: int) -> void:
	var t := Time.get_ticks_msec()
	var steps := 0
	var saved := false
	while w.phase == "season":
		Season.step(w)
		steps += 1
		if number == 0 and not saved and w.cursor > w.games.size() / 2:
			saved = true
			_keeps(w)
	var took := Time.get_ticks_msec() - t
	_numbers(w, took)
	while w.phase == "playoffs":
		Season.step(w)
	if w.college:
		say("  %d in the playoffs, %d in the other, %d bowls, rounds %d and %d, %d recruits" % [w.seeding.size(), w.other_seeding.size(), w.bowls.size(), w.bracket.size(), w.other_bracket.size(), w.recruits.size()])
	var start := w.year
	var guard := 0
	while w.phase != "season" and guard < 120:
		guard += 1
		if w.phase == "contracts":
			for man: Man in w.user.men.filter(func(one: Man) -> bool: return one.years <= 0 and one.overall > 74):
				Season.resign(w, man, 2)
		elif w.phase == "draft" and Season.on_clock(w) == w.user:
			Season.take(w, Season.advice(w))
			continue
		elif w.phase == "camp":
			Season.tidy(w, w.user)
		var said := Season.next(w)
		if said != "":
			check(false, "stuck in %s: %s" % [w.phase, said])
			break
	check(w.phase == "season" and w.year == start + 1, "The summer leads to %d" % w.year)
	var wrong := w.clubs.filter(func(club: Club) -> bool: return Season.trouble(w, club) != "" or club.men.any(func(man: Man) -> bool: return man.club != club))
	check(wrong.is_empty(), "Every roster is whole (%d wrong)" % wrong.size())
	var twice := {}
	var doubles := 0
	for man in w.everybody():
		doubles += int(twice.has(man))
		twice[man] = true
	check(doubles == 0, "Nobody is in two places (%d)" % doubles)


func _numbers(w: World, took: int) -> void:
	var played := 0.0
	var points := 0.0
	var home := 0.0
	for game in w.games:
		played += int(game["played"])
		if game.has("friendly"):
			continue
		points += game["home_score"] + game["away_score"]
		home += int(game["home_score"] > game["away_score"])
	check(played == w.games.size(), "%d: all %d games played in %.1f s" % [w.year, w.games.size(), took / 1000.0])
	if w.college:
		_schools(w)
	var shares := w.clubs.map(func(club: Club) -> float: return club.share())
	shares.sort()
	var strong := 0.0
	var levels := 0.0
	var x := 0.0
	var xx := 0.0
	var y := 0.0
	var yy := 0.0
	var xy := 0.0
	for club in w.clubs:
		var n := float(w.clubs.size())
		levels += club.overall / n
		x += club.overall / n
		xx += club.overall * club.overall / n
		y += club.share() / n
		yy += club.share() * club.share() / n
		xy += club.overall * club.share() / n
	strong = (xy - x * y) / sqrt(maxf((xx - x * x) * (yy - y * y), 0.000001))
	var each := points / played / 2.0
	say("  %.2f points a team a game, home wins %.3f, records %.3f to %.3f, overall against record %.2f, mean overall %.1f" % [each, home / played, shares[0], shares[-1], strong, levels])
	var sum := {}
	var men := 0
	for club in w.clubs:
		for man in club.men:
			men += 1
			for key: String in man.raw:
				if key != "long":
					sum[key] = float(sum.get(key, 0)) + man.raw[key]
	var g := played * 2.0
	if w.sport == Sport.BASKETBALL:
		_court(w, sum, each, played - w.games.filter(func(game: Dictionary) -> bool: return game.has("friendly")).size())
	elif w.sport == Sport.BASEBALL:
		var avg: float = sum["h"] / 1.0
		var hits := 0.0
		var ab := 0.0
		for club in w.clubs:
			for man in club.men:
				if not man.place in ["SP", "RP"]:
					hits += float(man.raw.get("h", 0))
					ab += float(man.raw.get("ab", 0))
		say("  average %.3f, homers %.2f, strikeouts %.2f, walks %.2f, steals %.2f, saves %.2f, ERA %.2f" % [hits / ab, sum["hr"] / g, sum["k"] / g, sum["bb"] / g / 2.0, sum.get("sb", 0) / g, sum.get("sv", 0) / g * 2.0, sum["er"] * 27.0 / sum["outs"]])
		for kind: Array in [["HR", ["1B", "LF", "RF", "3B", "CF", "DH", "C", "2B", "SS"], false], ["AVG", ["1B", "LF", "RF", "3B", "CF", "DH", "C", "2B", "SS"], false], ["K", ["SP"], false], ["ERA", ["SP"], true], ["SV", ["RP"], false], ["IP", ["SP"], false], ["SB", ["CF", "SS", "2B", "LF", "RF"], false]]:
			var top := w.leaders(kind[0], kind[1], 1, kind[2])
			if not top.is_empty():
				say("  leads %s: %s (%d) %s" % [kind[0], top[0].full(), top[0].overall, top[0].stats[kind[0]]])
		var good := each > 4.0 and each < 5.2 if not w.college else each > 4.0 and each < 7.0
		check(good, "Runs are like real life")
	elif w.sport == Sport.FOOTBALL:
		var passes: float = sum["att"]
		say("  passing %.0f yards on %.1f tries, %.1f%% caught, %.2f picked, %.2f sacks, running %.0f on %.1f, %.2f yards a carry, field goals %.2f of %.2f" % [sum["yds"] / g, passes / g, sum["cmp"] / passes * 100, sum["int"] / g, sum["sk"] / g, sum["ryds"] / g, sum["car"] / g, sum["ryds"] / sum["car"], sum["fgm"] / g, sum["fga"] / g])
		for kind: Array in [["YDS", ["QB"]], ["TD", ["QB"]], ["RTG", ["QB"]], ["YDS", ["HB"]], ["YDS", ["WR", "TE"]], ["SACK", Sport.DEFENSE], ["TKL", Sport.DEFENSE], ["INT", ["CB", "FS", "SS"]]]:
			var top := w.leaders(kind[0], kind[1], 1)
			if not top.is_empty():
				say("  leads %s %s: %s (%d) %s" % [kind[1][0], kind[0], top[0].full(), top[0].overall, top[0].stats[kind[0]]])
		check(each > 19 and each < 26 if not w.college else each > 22 and each < 32, "Points are like real life")
	check(strong > 0.45 and strong < 0.97, "Better teams win more, not always")
	check(home / played > 0.53 - 1.2 / sqrt(played) and home / played < (0.57 if not w.college or w.sport == Sport.BASEBALL else 0.63) + 1.2 / sqrt(played), "Home teams win a little more")


## Every school has a full schedule, nobody meets twice in football, and the small ones stay smaller.
func _schools(w: World) -> void:
	var many := {}
	var met := {}
	var again := 0
	var weeks := {}
	var clash := 0
	var titles := 0
	for game in w.games:
		if game.has("title"):
			titles += 1
			continue
		for club: Club in [game["home"], game["away"]]:
			many[club] = int(many.get(club, 0)) + 1
			var key := "%s%d" % [club.id, game["day"]]
			clash += int(weeks.has(key))
			weeks[key] = true
		var pair := w._key(game["home"], game["away"])
		again += int(met.has(pair))
		met[pair] = true
	var counts: Array = many.values()
	check(clash == 0 and (w.sport == Sport.BASEBALL or again < 8) and counts.min() >= (11 if w.sport == Sport.FOOTBALL else 50) and many.size() == w.clubs.size(), "Schedules: %d to %d games a school, %d pairs twice, %d clashes, %d short" % [counts.min(), counts.max(), again, clash, counts.count(11)])
	check(titles > 0 and w.crowned.size() == w.finals.size(), "%d games for %d conference titles" % [titles, w.crowned.size()])
	var by: Array = []
	for i in w.groups.size():
		var own := w.table(i)
		by.append("%s %d" % [w.groups[i].trim_prefix("The "), roundi(own.reduce(func(sum: float, club: Club) -> float: return sum + club.overall, 0.0) / own.size())])
	say("  overall: " + ", ".join(by))


## A saved franchise comes back the same.
func _keeps(w: World) -> void:
	var path := "user://test_%s.bon" % w.edition()
	var t := Time.get_ticks_msec()
	var good := Keeper.save(w, path)
	var saving := Time.get_ticks_msec() - t
	t = Time.get_ticks_msec()
	var back := Keeper.load(path)
	var loading := Time.get_ticks_msec() - t
	check(good and back != null and back.user.full() == w.user.full() and back.user.record() == w.user.record() and back.today == w.today and back.clubs.size() == w.clubs.size() and back.user.men.size() == w.user.men.size() and str(back.user.best().raw) == str(w.user.best().raw) and back.cursor == w.cursor and back.games.size() == w.games.size(), "Saving (%d ms, %d KB) and loading (%d ms) give the same franchise" % [saving, FileAccess.get_file_as_bytes(path).size() / 1024, loading])
	var a := back.today
	for i in 3:
		Season.step(back)
	check(back.today > a, "The loaded franchise plays on")
	DirAccess.remove_absolute(path)


## Basketball's numbers, the cup, and everybody's 82 games.
func _court(w: World, sum: Dictionary, each: float, games: float) -> void:
	var g := games * 2.0
	var part := func(one: String, two: String) -> float: return sum[one] * 100.0 / sum[two]
	say("  shots %.1f of %.1f (%.1f%%), threes %.1f of %.1f (%.1f%%), free throws %.1f of %.1f (%.1f%%), rebounds %.1f + %.1f, assists %.1f, steals %.1f, blocks %.1f, turnovers %.1f, fouls %.1f" % [sum["fgm"] / g, sum["fga"] / g, part.call("fgm", "fga"), sum["tpm"] / g, sum["tpa"] / g, part.call("tpm", "tpa"), sum["ftm"] / g, sum["fta"] / g, part.call("ftm", "fta"), sum["orb"] / g, sum["drb"] / g, sum["ast"] / g, sum["stl"] / g, sum["blk"] / g, sum["tov"] / g, sum["pf"] / g])
	var gap := 0.0
	var close := 0
	for game in w.games:
		var more: int = absi(game["home_score"] - game["away_score"])
		gap += more / games
		close += int(more <= 5)
	say("  won by %.1f on average, %.0f%% within five" % [gap, close * 100.0 / games])
	for stat: String in ["PTS", "REB", "AST", "STL", "BLK", "3PM", "MIN", "FG%", "3P%", "FT%", "PM"]:
		var top := w.leaders(stat, Hoops.PLACES, 5)
		say("  leads %s: %s" % [stat, ", ".join(top.map(func(man: Man) -> String: return "%s %s %d %s" % [man.last, man.place, man.overall, man.stats[stat]]))])
	for row: Array in w.awards:
		say("  %s: %s, %s" % [row[0], row[1], row[3]])
	var out := 0
	for club in w.clubs:
		out += int(club.results.size() != 82)
		var home := w.games.filter(func(game: Dictionary) -> bool: return game["home"] == club and not game.has("friendly")).size()
		out += int(home < 40 or home > 42)
	check(out == 0, "82 games for everybody, about 41 at home (%d wrong)" % out)
	check(w.finals.get("winner") != null and w.seeding.size() == 16, "The cup has a winner and 16 are in the playoffs")
	check(each > 109 and each < 119, "Points are like real life")
