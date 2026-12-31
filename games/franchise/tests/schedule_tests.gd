extends SceneTree
## Do the schedules follow the rules of the real leagues? Makes a few years of each without playing them.
## Start: --script res://tests/schedule_tests.gd -- <edition> [years] [seed]

var bad := 0


func check(good: bool, words: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", words])
	bad += int(not good)


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var edition := words[0]
	var w := World.make(edition.get_slice("_", 0), edition.ends_with("college"), "", int(words[2]) if words.size() > 2 else 3)
	for number in int(words[1]) if words.size() > 1 else 4:
		w.year += int(number > 0)
		for club in w.clubs:
			w.places[club] = w.rng.randi_range(0, 3)
		if not w.college:
			for group in 2:
				for division in w.divisions(group):
					var own := Calendar.mixed(w, w.clubs.filter(func(club: Club) -> bool: return club.group == group and club.division == division))
					for i in own.size():
						w.places[own[i]] = i
		var t := Time.get_ticks_usec()
		w.plan_season()
		look(w, (Time.get_ticks_usec() - t) / 1000)
	print("SCHEDULE %s: %s" % [edition, "ALL GOOD" if bad == 0 else "%d BAD" % bad])
	quit()


func look(w: World, took: int) -> void:
	var by := {}
	for club in w.clubs:
		by[club] = w.club_games(club)
	var ball := w.sport == Sport.BASEBALL
	var many: Array = by.values().map(func(list: Array) -> int: return list.size())
	var last := int(w.games[-1]["day"])
	print("%d: %d games made in %d ms, %s to %s" % [w.year, w.games.size(), took, w.date_text(w.games[0]["day"]), w.date_text(last)])
	var wanted: int = {"football_pro": 17, "football_college": 12, "baseball_pro": 162, "baseball_college": 56, "basketball_pro": 80}[w.edition()]
	if w.edition() == "baseball_college":
		check(many.max() <= 56 and many.min() >= 50, "%d to %d games, 56 at most" % [many.min(), many.max()])
	else:
		check(many.min() == wanted and many.max() == wanted, "Everybody has %d games (%d to %d, %d short)" % [wanted, many.min(), many.max(), many.filter(func(one: int) -> bool: return one < wanted).size()])
	var clash := 0
	var least := 99
	var most := 0
	var again := 0
	var row := 0
	var away := 0
	var doubles := 0
	for club: Club in by:
		var home := 0
		var before := -99
		var foe: Club = null
		var streak := 0
		var same := 0
		var was := false
		var seen := {}
		var free := 0
		for game: Dictionary in by[club]:
			var here: bool = game["home"] == club
			var other: Club = game["away"] if here else game["home"]
			home += int(here)
			clash += int(game["day"] == before)
			streak = streak + int(game["day"] != before) if int(game["day"]) - before <= 1 else 1
			row = maxi(row, streak)
			if not ball:
				same = same + 1 if here == was and before > -99 else 1
				was = here
				away = maxi(away, same)
				again += int(other == foe)
				if seen.has(other):
					doubles += 1
			foe = other
			seen[other] = true
			before = game["day"]
		least = mini(least, home)
		most = maxi(most, home)
	check(clash <= (2 if ball and not w.college else 0), "%d times two games on one day, %d days in a row at most" % [clash, row])
	print("        home games %d to %d, %d in a row home or away at most, %d the same club again right away, %d met twice" % [least, most, away, again / 2, doubles / 2])
	match w.edition():
		"football_pro": _nfl(w, by, least, most)
		"baseball_pro": _mlb(w, by, least, most, row)
		"football_college": _ncaa(w, by, least, most, doubles)
		"basketball_pro": _nba(w, by, least, most, row)


func _nfl(w: World, by: Dictionary, least: int, most: int) -> void:
	check(least == 8 and most == 9, "Eight or nine at home")
	var wrong := 0
	var rests := []
	rests.resize(18)
	rests.fill(0)
	for club: Club in by:
		var meets := {}
		var weeks := {}
		for game: Dictionary in by[club]:
			var other: Club = game["away"] if game["home"] == club else game["home"]
			var key := "%d%s" % [other.group, other.division]
			meets[key] = int(meets.get(key, 0)) + 1
			weeks[game["day"] / 7] = true
			if game["day"] / 7 == 17 and key != "%d%s" % [club.group, club.division]:
				wrong += 1
		var counts: Array = meets.values()
		counts.sort()
		wrong += int(counts != [1, 1, 1, 4, 4, 6])
		for week in 18:
			if not weeks.has(week):
				rests[week] += 1
	check(wrong == 0, "6 in the division, 4 and 4 against two others, 3 by last year's place, and the division in week 18 (%d wrong)" % wrong)
	check(rests.slice(0, 4).max() == 0 and rests.slice(14).max() == 0 and rests.max() <= 6, "Clubs resting by week: %s" % str(rests))


func _mlb(w: World, by: Dictionary, least: int, most: int, row: int) -> void:
	check(least == 81 and most == 81, "81 at home")
	check(row <= 20, "Never more than 20 days in a row")
	var wrong := 0
	var span := {}
	for club: Club in by:
		var meets := {}
		for game: Dictionary in by[club]:
			var other: Club = game["away"] if game["home"] == club else game["home"]
			meets[other] = int(meets.get(other, 0)) + 1
		var kinds := [[], [], []]
		for other: Club in meets:
			kinds[0 if other.group == club.group and other.division == club.division else (1 if other.group == club.group else 2)].append(meets[other])
		for kind: Array in kinds:
			kind.sort()
		wrong += int(kinds[0] != [13, 13, 13, 13] or kinds[1] != [6, 6, 6, 6, 6, 6, 6, 6, 7, 7] or kinds[2] != [3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 6])
	check(wrong == 0, "13 in the division, 6 or 7 in the league, 3 in the other one and 6 against the rival (%d wrong)" % wrong)
	for game in w.games:
		span[w.date_of(game["day"])["weekday"]] = int(span.get(w.date_of(game["day"])["weekday"], 0)) + 1
	print("        games by weekday from Sunday: %s" % str(range(7).map(func(i: int) -> int: return span.get(i, 0))))


func _ncaa(w: World, by: Dictionary, least: int, most: int, doubles: int) -> void:
	check(least >= 5 or by.keys().filter(func(club: Club) -> bool: return Campus.series_of(w, club) == 0 and by[club].filter(func(game: Dictionary) -> bool: return game["home"] == club).size() < 5).is_empty(), "Every big school has five games at home or more")
	check(doubles == 0, "Nobody meets twice")
	var wrong := 0
	var alone := 0
	var inside := {}
	for club: Club in by:
		var mates := 0
		var other_series := 0
		var strong := 0
		for game: Dictionary in by[club]:
			var other: Club = game["away"] if game["home"] == club else game["home"]
			mates += int(other.group == club.group)
			other_series += int(Campus.series_of(w, other) != Campus.series_of(w, club))
			strong += int(other.group != club.group and (w.conference_games[other.group] >= 9 or Campus.own_way(w, other)))
		if not inside.has(club.group):
			inside[club.group] = {}
		inside[club.group][mates] = int(inside[club.group].get(mates, 0)) + 1
		wrong += int(other_series > 1 + Campus.series_of(w, club))
		alone += int(w.conference_games[club.group] >= 9 and strong == 0)
	check(wrong == 0, "One game against the small series at most")
	check(alone <= 1, "Schools of the four big conferences without another big opponent: %d" % alone)
	print("        conference games: " + ", ".join(inside.keys().map(func(i: int) -> String: return "%s %s" % [w.groups[i], str(inside[i])])))


## The 80 games made in summer. The last two come out of the cup, season_tests looks at the whole 82.
func _nba(w: World, by: Dictionary, least: int, most: int, row: int) -> void:
	check(least == 40 and most == 40, "40 at home")
	check(row <= 2, "Never three days in a row")
	var wrong := 0
	var halves := 0
	var tight: Array = []
	var four := 0
	var cup := 0
	var gaps := 0
	for club: Club in by:
		var meets := {}
		var hosts := {}
		var days: Array = by[club].map(func(game: Dictionary) -> int: return game["day"])
		var pairs := 0
		var own := 0
		for i in days.size():
			pairs += int(i > 0 and days[i] - days[i - 1] == 1)
			four += int(i > 2 and days[i] - days[i - 3] < 5)
			gaps = maxi(gaps, days[i] - days[i - 1] if i > 0 else 0)
			var game: Dictionary = by[club][i]
			own += int(game.has("cup"))
			var here: bool = game["home"] == club
			var other: Club = game["away"] if here else game["home"]
			meets[other] = int(meets.get(other, 0)) + 1
			hosts[other] = int(hosts.get(other, 0)) + (1 if here else -1)
		tight.append(pairs)
		cup += int(own != 4)
		var kinds := [[], [], []]
		for other: Club in meets:
			kinds[0 if other.group == club.group and other.division == club.division else (1 if other.group == club.group else 2)].append(meets[other])
			halves += int(absi(hosts[other]) > meets[other] % 2)
		for kind: Array in kinds:
			kind.sort()
		wrong += int(kinds[0] != [4, 4, 4, 4] or kinds[1] != [3, 3, 3, 3, 3, 3, 4, 4, 4, 4] or kinds[2] != [2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2])
	check(wrong == 0, "4 in the division, 3 or 4 in the conference, 2 against the other one (%d wrong)" % wrong)
	check(halves == 0, "Home and away are shared with every club (%d not)" % (halves / 2))
	check(cup == 0, "Everybody has four cup games in the groups (%d not)" % cup)
	check(tight.max() <= 16 and four == 0, "%d to %d games on the day after another, never four in five days (%d)" % [tight.min(), tight.max(), four])
	var span := {}
	var busy := {}
	for game in w.games:
		var date := w.date_of(game["day"])
		span[date["weekday"]] = int(span.get(date["weekday"], 0)) + 1
		busy[game["day"]] = int(busy.get(game["day"], 0)) + 1
	print("        games by weekday from Sunday: %s, %d on the fullest day, %d days without a game at most" % [str(range(7).map(func(i: int) -> int: return span.get(i, 0))), busy.values().max(), gaps - 1])
