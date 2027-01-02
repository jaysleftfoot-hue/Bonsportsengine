class_name Season
extends RefCounted
## The calendar: game days, the playoffs, and everything between two seasons.
## Pro summers go awards, contracts, market, draft, camp. Pro baseball has arbitration too, and drafts in July. College ones go awards, signing, camp.

## Weeks in which players can change schools, after signing day.
const PORTAL_WEEKS := 4
const DRAFT_ROUNDS := {"baseball": 20, "football": 7, "basketball": 2}
const MARKET_DAYS := 5


## A new season with everybody at 0-0.
static func start(w: World) -> void:
	if Farm.on(w):
		Farm.open(w)
		Farm.open_year(w)
	for club in w.clubs:
		club.won = 0
		club.lost = 0
		club.group_won = 0
		club.group_lost = 0
		club.scored = 0
		club.allowed = 0
		club.turn = 0
		club.dead = 0.0
		if w.college:
			club.budget = maxi(club.budget, roundi(club.payroll()))
		club.results.clear()
		for man in club.men + club.pool:
			man.raw = {}
			man.last_day = -9
			man.hurt = ""
			man.weeks_out = 0
		if club == w.user:
			club.refresh()
		else:
			club.forget_orders()
	w.bracket.clear()
	w.other_bracket.clear()
	w.other_seeding.clear()
	w.bowls.clear()
	w.finals.clear()
	w.crowned.clear()
	w.awards.clear()
	w.first_team.clear()
	w.picked.clear()
	w.calls.clear()
	w.old_book.clear()
	w.last_game = {}
	w.news.clear()
	w.today = 0
	w.week = 1
	w.cursor = 0
	w.phase = "season"
	w.plan_season()
	w.measure()
	w.rank_clubs()
	if not w.college:
		Coaches._goals(w)
	if Farm.on(w):
		w.drafting = false
		w.draft_day = july(w)
		if w.slots.is_empty():
			_set_order(w, true)
	for words: String in w.later:
		w.tell(words)
	w.later.clear()
	w.tell("The %d season starts. Everybody is 0-0." % w.year)


## One step forward: a day in baseball and basketball, a week in football.
static func step(w: World) -> void:
	w.changed()
	if w.drafting:
		finish_draft(w)
	if w.phase == "season":
		var span := 1 if w.sport != Sport.FOOTBALL else 7
		while w.cursor < w.games.size() and w.games[w.cursor]["day"] < w.today + span:
			var game := w.games[w.cursor]
			w.play(game, not game.has("friendly"))
			_injuries(w, game)
			if not game.has("friendly"):
				Coaches.after_game(w, game, false)
			if w.college and game["home"] == w.user:
				w.trail.game_over(game["day"], w.user.results[-1] if not w.user.results.is_empty() else true, (game["away"] as Club).rank > 0)
			w.cursor += 1
		if w.sport == Sport.BASKETBALL:
			Hoops.cup(w)
		_pass(w, span)
		if w.cursor >= w.games.size() and not (w.college and Campus.finals(w)) and not (w.sport == Sport.BASKETBALL and Hoops.play_in(w)):
			_open_playoffs(w)
	elif w.phase == "playoffs":
		for bowl: Dictionary in w.bowls:
			if bowl["winner"] == null:
				_one(w, bowl)
		for tie: Dictionary in w.bracket[-1] + (w.other_bracket[-1] if not w.other_bracket.is_empty() else []):
			if tie["winner"] == null:
				_one(w, tie)
		_pass(w, {Sport.BASEBALL: 1, Sport.BASKETBALL: 2}.get(w.sport, 7))
		_next_round(w)


static func _pass(w: World, days: int) -> void:
	var before := w.today / 7
	w.today += days
	if w.today / 7 != before:
		w.week = w.today / 7 + 1
		_weekly(w)
	Farm.day(w)
	if Farm.on(w) and w.phase == "season" and w.drafted != w.year:
		if w.draft_day == 0:
			w.draft_day = july(w)
		if w.today >= w.draft_day:
			_open_draft(w)


## True when what the user asked for has been played. how: game, week, month, end.
static func done(w: World, how: String, since: int, played: int, phase: String) -> bool:
	if w.phase != phase or w.drafting:
		return true
	match how:
		"game": return w.sport == Sport.FOOTBALL and w.today > since or w.user_played() > played or w.today - since >= 14 or w.phase == "playoffs" and not w.alive(w.user) and w.today > since
		# Up to the morning of the next game.
		"eve": return not todays_game(w).is_empty() or w.phase == "playoffs" and not w.alive(w.user)
		"week": return w.today - since >= 7
		"month": return w.today - since >= 28
	return false


static func _injuries(w: World, game: Dictionary) -> void:
	var chance: float = {Sport.BASEBALL: 0.11, Sport.BASKETBALL: 0.14}.get(w.sport, 0.92)
	for club: Club in [game["home"], game["away"]]:
		if w.rng.randf() >= chance * clampf(1.0 - Coaches.gives(club, "hurt"), 0.4, 1.4):
			continue
		var man: Man = club.men[w.rng.randi_range(0, club.men.size() - 1)]
		# Only somebody who plays gets hurt in a game.
		if man.weeks_out > 0 or int(man.raw.get("g", 0)) == 0:
			continue
		# A durable man walks it off.
		if w.rng.randf() < clampf(((float(man.ratings.get("Injury", 80)) - 8.0 if w.sport == Sport.FOOTBALL else float(man.ratings.get("Durability", man.ratings.get("Stamina", 72)))) - 45.0) / 80.0, 0.05, 0.65):
			continue
		man.hurt = w._pick(["Hamstring", "Shoulder", "Ankle", "Wrist", "Knee", "Back"] if w.sport != Sport.FOOTBALL else ["Hamstring", "Shoulder", "Ankle", "Knee", "Concussion", "Foot"])
		man.weeks_out = clampi(roundi(-log(maxf(w.rng.randf(), 0.001)) * 3.6 * (1.4 - float(man.ratings.get("Toughness", 80)) / 200.0) * clampf(1.0 - Coaches.gives(club, "heal"), 0.4, 1.4)), 1, 20)
		if club == w.user:
			w.tell("%s is hurt: %s, about %d week%s." % [man.full(), man.hurt.to_lower(), man.weeks_out, "" if man.weeks_out == 1 else "s"])


static func _weekly(w: World) -> void:
	for club in w.clubs:
		for man in club.men:
			if man.weeks_out > 0:
				man.weeks_out -= 1
				if man.weeks_out == 0:
					man.hurt = ""
					if club == w.user:
						w.tell("%s is healthy again." % man.full())
			# Winning helps, and a good player who never plays gets unhappy.
			var aim := 48.0 + club.share() * 38.0 + (0.0 if w.college else Coaches.gives(club, "mood") * 60.0)
			if man.overall >= club.overall and int(man.raw.get("g", 0)) * 4 < club.results.size():
				aim -= 24.0
			man.mood = clampi(roundi(lerpf(man.mood, aim, 0.06) + w.rng.randfn(0, 1.5)), 5, 99)
	w.measure(false)
	w.rank_clubs()
	Coaches.measure(w)
	if w.sport == Sport.FOOTBALL:
		Playbook.week(w)
	if w.phase != "season":
		return
	_scout(w)
	if w.college:
		var desk: RecruitDesk = w.trail.host
		desk.forget()
		w.trail.step(minf(float(w.today) / maxf(w.games[-1]["day"], 1), 0.99))


## Scouts spend their week on the players on the user's board.
static func _scout(w: World) -> void:
	var list: Array = (w.prospects + w.abroad).filter(func(man: Man) -> bool: return man.wanted and man.scouted < 100)
	var each := minf(14.0, 110.0 * (1.0 + Coaches.gives(w.user, "board")) / maxf(list.size(), 1)) * (1.0 + (0.0 if w.college else Coaches.gives(w.user, "scouting")))
	if w.sport == Sport.BASEBALL and not w.college:
		each *= 0.6
	for man: Man in list:
		man.scouted = mini(100, man.scouted + ceili(each))
		if man.scouted == 100:
			Coaches._toward(w, "eyes", 1)
		badge(w, man)


## Fully watched: the truth about him comes out.
static func badge(w: World, man: Man) -> void:
	if man.scouted < 85 - roundi(Coaches.gives(w.user, "eye") * 100.0) or man.badge != "":
		return
	if man.truth() == "gem":
		man.badge = "gem"
		w.tell("Gem! Your scouts love %s more than anybody else does." % man.full())
	elif man.truth() == "bust":
		man.badge = "bust"
		w.tell("Careful: your scouts think %s is overrated." % man.full())


# The playoffs

static func _tie(a: Club, b: Club, seed_a: int, seed_b: int, need: int) -> Dictionary:
	return {"a": a, "b": b, "seed_a": seed_a, "seed_b": seed_b, "won_a": 0, "won_b": 0, "need": need, "winner": null, "games": []}


## The next game of two clubs, made once.
static func tie_game(w: World, tie: Dictionary) -> Dictionary:
	if tie.has("next"):
		return tie["next"]
	var number: int = tie["won_a"] + tie["won_b"]
	# The better seed has the odd game at home.
	var away: bool = number in [2, 3, 5] if w.sport == Sport.BASKETBALL else {3: number in [2, 3], 4: number in [2, 3, 4]}.get(tie["need"], false)
	# Football weeks start on a Thursday: the pros play on Sunday, the schools on Saturday.
	var game := {"day": w.today + (0 if w.sport != Sport.FOOTBALL else (2 if w.college else 3)), "home": tie["b"] if away else tie["a"], "away": tie["a"] if away else tie["b"], "home_score": 0, "away_score": 0, "played": false, "series": number}
	if not w.bracket.is_empty() and w.bracket[-1].size() == 1 and is_same(tie, w.bracket[-1][0]):
		game["did"] = tie.get_or_add("did", {})
	tie["next"] = game
	return game


## The game the user's club plays on this very day, or nothing.
static func todays_game(w: World) -> Dictionary:
	if w.drafting:
		return {}
	if w.phase == "season":
		var game := w.next_game(w.user)
		# A football week is played in one go.
		return game if not game.is_empty() and int(game["day"]) <= w.today + (6 if w.sport == Sport.FOOTBALL else 0) else {}
	if w.phase == "playoffs":
		for tie: Dictionary in w.bowls + w.bracket[-1] + (w.other_bracket[-1] if not w.other_bracket.is_empty() else []):
			if tie["winner"] == null and w.user in [tie["a"], tie["b"]]:
				return tie_game(w, tie)
	return {}


static func _one(w: World, tie: Dictionary) -> void:
	var game := tie_game(w, tie)
	tie.erase("next")
	var away: bool = game["home"] == tie["b"]
	w.play(game, false)
	_injuries(w, game)
	Coaches.after_game(w, game, true)
	var home_wins: bool = game["home_score"] > game["away_score"]
	var first: bool = home_wins != away
	tie["won_a" if first else "won_b"] += 1
	(tie["games"] as Array).append([game["away"], game["away_score"], game["home"], game["home_score"]])
	if tie["won_a"] == tie["need"] or tie["won_b"] == tie["need"]:
		tie["winner"] = tie["a"] if tie["won_a"] == tie["need"] else tie["b"]
		if w.user in [tie["a"], tie["b"]]:
			var other: Club = tie["b"] if tie["a"] == w.user else tie["a"]
			w.tell("You beat %s!" % other.full() if tie["winner"] == w.user else "%s knocks you out." % other.full())


static func round_names(w: World) -> Array[String]:
	var names: Array[String] = []
	if w.college:
		return Campus.round_names(w, Campus.series_of(w, w.user), w.seeding.size())
	else:
		if w.sport == Sport.BASKETBALL:
			names.assign(["First round", "Conference semifinals", "Conference finals", "The Bon Finals"])
			return names
		names.assign(["Wild card", "Division series", "League finals", "The Bon Series"] if w.sport == Sport.BASEBALL else ["Wild card", "Divisional round", "Conference finals", "The Bon Bowl"])
	return names


static func by_power(w: World) -> Array[Club]:
	var top: Array[Club] = w.clubs.duplicate()
	top.sort_custom(func(a: Club, b: Club) -> bool: return w.power(a) > w.power(b))
	return top


static func _open_playoffs(w: World) -> void:
	w.awards = _awards(w)
	w.first_team = best_team(w)
	w.phase = "playoffs"
	if Farm.on(w):
		# The two extra men of September go back.
		for club in w.clubs:
			if club != w.user or w.helper[1]:
				FarmRules.doctor(w, club)
	var ties: Array = []
	if w.college:
		var mine := Campus.series_of(w, w.user)
		w.seeding = Campus.field(w, mine)
		ties = Campus.opening(w.seeding)
		if Campus.many_series(w) > 1:
			w.other_seeding = Campus.field(w, 1 - mine)
			w.other_bracket = [Campus.opening(w.other_seeding)]
		if w.sport == Sport.FOOTBALL:
			w.bowls = Campus.bowls(w, w.seeding + w.other_seeding)
	else:
		w.seeding.clear()
		for group in 2:
			var top := seeds(w, group)
			if w.sport == Sport.BASKETBALL:
				w.seeding.append_array(top)
				for pair: Array in [[0, 7], [3, 4], [2, 5], [1, 6]]:
					ties.append(_tie(top[pair[0]], top[pair[1]], pair[0] + 1, pair[1] + 1, 4))
				continue
			w.seeding.append_array(top.slice(0, 6 if w.sport == Sport.BASEBALL else 7))
			for pair: Array in ([[3, 4], [2, 5]] if w.sport == Sport.BASEBALL else [[1, 6], [2, 5], [3, 4]]):
				ties.append(_tie(top[pair[0]], top[pair[1]], pair[0] + 1, pair[1] + 1, 2 if w.sport == Sport.BASEBALL else 1))
	w.bracket = [ties]
	w.tell("The playoffs start. %s" % ("You're in!" if w.user in w.seeding else "You missed them."))


static func seeds(w: World, group: int) -> Array[Club]:
	if w.sport == Sport.BASKETBALL:
		return Hoops.eight(w, group)
	var firsts: Array[Club] = []
	for division in w.divisions(group):
		firsts.append(w.table(group, division)[0])
	firsts.sort_custom(func(a: Club, b: Club) -> bool: return a.share() > b.share())
	var rest: Array[Club] = w.table(group).filter(func(club: Club) -> bool: return not club in firsts)
	firsts.append_array(rest)
	return firsts


static func _next_round(w: World) -> void:
	var over := true
	for side: Array in [[w.bracket, w.seeding], [w.other_bracket, w.other_seeding]]:
		if side[0].is_empty():
			continue
		var last: Array = side[0][-1]
		if last.any(func(tie: Dictionary) -> bool: return tie["winner"] == null):
			over = false
		elif last.size() > 1:
			_move_on(w, side[0], side[1])
			over = false
	if over:
		_champion(w, w.bracket[-1][0]["winner"])


static func _move_on(w: World, bracket: Array, seeding: Array[Club]) -> void:
	var last: Array = bracket[-1]
	var number := bracket.size()
	var ties: Array = []
	var win := func(i: int) -> Array: return [last[i]["winner"], last[i]["seed_a"] if last[i]["winner"] == last[i]["a"] else last[i]["seed_b"]]
	var meet := func(one: Array, two: Array, need: int) -> void:
		# In basketball's finals the better record has the odd game at home.
		if one[1] > two[1] if not (w.sport == Sport.BASKETBALL and last.size() == 2) else (one[0] as Club).share() < (two[0] as Club).share():
			var kept := one
			one = two
			two = kept
		ties.append(_tie(one[0], two[0], one[1], two[1], need))
	if w.college:
		if seeding.size() == 12 and number == 1:
			for i in 4:
				var top: int = [0, 3, 1, 2][i]
				meet.call([seeding[top], top + 1], win.call(i), 1)
		else:
			for i in last.size() / 2:
				meet.call(win.call(i * 2), win.call(i * 2 + 1), 2 if w.sport == Sport.BASEBALL else 1)
	elif number == 1 and w.sport != Sport.BASKETBALL:
		var many := 6 if w.sport == Sport.BASEBALL else 7
		for group in 2:
			var top: Array[Club] = seeding.slice(group * many, group * many + many)
			if w.sport == Sport.BASEBALL:
				meet.call([top[0], 1], win.call(group * 2), 3)
				meet.call([top[1], 2], win.call(group * 2 + 1), 3)
			else:
				# The top seed gets the lowest one left.
				var left: Array = [win.call(group * 3), win.call(group * 3 + 1), win.call(group * 3 + 2)]
				left.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
				meet.call([top[0], 1], left[0], 1)
				meet.call(left[2], left[1], 1)
	else:
		for i in last.size() / 2:
			meet.call(win.call(i * 2), win.call(i * 2 + 1), 4 if w.sport != Sport.FOOTBALL else 1)
	bracket.append(ties)


static func _champion(w: World, club: Club) -> void:
	club.titles += 1
	var finish := "Missed the playoffs"
	if club == w.user:
		finish = "Champion"
	elif w.user in w.seeding:
		for i in w.bracket.size():
			for tie: Dictionary in w.bracket[i]:
				if w.user in [tie["a"], tie["b"]]:
					finish = "Out in the %s" % round_names(w)[i].to_lower().trim_prefix("the ")
	else:
		for bowl: Dictionary in w.bowls:
			if w.user in [bowl["a"], bowl["b"]]:
				finish = "%s the %s" % ["Won" if bowl["winner"] == w.user else "Lost", bowl["name"]]
	_finals_award(w, club)
	Coaches.season_over(w, club)
	var best := w.user.best()
	var second: Club = null
	if not w.other_bracket.is_empty():
		second = w.other_bracket[-1][0]["winner"]
		second.titles += 1
		w.tell("%s wins the %s." % [second.full(), w.series_names[Campus.series_of(w, second)]])
	w.history.push_front({"other_id": second.id if second else "", "year": w.year, "champion": club.full(), "champion_id": club.id, "record": w.user.record(), "finish": finish, "best": "%s, %s" % [best.full(), line_of(w, best)], "team": w.user.id, "awards": w.awards.duplicate(true)})
	w.tell("%s wins the title!" % club.full())
	w.phase = "awards"
	w.places.clear()
	if not w.college:
		for group in 2:
			for division in w.divisions(group):
				var own := w.table(group, division)
				for i in own.size():
					w.places[own[i]] = i
	var won := {}
	for row: Array in w.awards:
		(won.get_or_add(row[4], []) as Array).append(row[0])
	for row: Array in w.first_team:
		(won.get_or_add(row[4], []) as Array).append(first_team_name(w))
	var deep := DeepStats.make(w) if w.sport == Sport.BASEBALL else null
	for one in w.clubs:
		for man in one.men:
			if not man.raw.is_empty():
				man.past.push_front([w.year, one.id, man.overall, line_of(w, man), won.get(man.id, [])])
				if deep and one in deep.clubs:
					man.past[0].append(deep.short(man))
				if man.past.size() > 12:
					man.past.pop_back()
			if not w.college:
				man.years -= 1
	if Farm.on(w):
		Farm.close_year(w)


## His season in a few words.
static func line_of(w: World, man: Man) -> String:
	var s := man.stats
	if s.is_empty():
		return ""
	if w.sport == Sport.BASEBALL:
		if man.place == "RP":
			return "%d saves, %.2f ERA" % [s["SV"], s["ERA"]]
		if man.place == "SP":
			return "%s, %.2f ERA" % [s["W-L"], s["ERA"]]
		return "%s, %d HR, %d RBI" % [("%.3f" % s["AVG"]).trim_prefix("0"), s["HR"], s["RBI"]]
	if w.sport == Sport.BASKETBALL:
		return "%.1f points, %.1f rebounds, %.1f assists" % [s["PTS"], s["REB"], s["AST"]]
	match Sport.kind(w.sport, man.place):
		"passer": return "%d yards, %d TD" % [s["YDS"], s["TD"]]
		"runner", "catcher": return "%d yards, %d TD" % [s["YDS"], s["TD"]]
		"blocker": return "%d starts" % s["GS"]
		"kicker": return "%d field goals" % s["FGM"]
	return "%d tackles, %d sacks" % [s["TKL"], s["SACK"]]


## The numbers that go with an award.
static func award_line(w: World, title: String, man: Man) -> String:
	if title == "Defender of the year" and not man.stats.is_empty():
		return "%.1f steals, %.1f blocks, %.1f rebounds" % [man.stats["STL"], man.stats["BLK"], man.stats["REB"]]
	return line_of(w, man)


## How much a man's numbers are worth. Works for a season and for a few games.
static func worth(w: World, man: Man) -> float:
	var r := func(key: String) -> float: return float(man.raw.get(key, 0))
	var s := man.stats
	if s.is_empty():
		return -1e8
	if w.sport == Sport.BASKETBALL:
		return s["PTS"] + s["REB"] * 1.1 + s["AST"] * 1.5 + (s["STL"] + s["BLK"]) * 2.2 - s["TO"] * 1.4 + (s["FG%"] - 46.0) * 0.12
	if w.sport == Sport.BASEBALL:
		if man.place in ["SP", "RP"]:
			return (5.2 - float(s["ERA"])) * r.call("outs") / 9.0 + r.call("k") * 0.18 + r.call("sv")
		return (float(s["OPS"]) - 0.62) * r.call("pa")
	if man.place == "QB":
		return r.call("yds") / 25.0 + r.call("td") * 6 - r.call("int") * 5
	if man.place in Sport.OFFENSE:
		return (r.call("ryds") + r.call("cyds") + (r.call("rtd") + r.call("ctd")) * 22) / 7.0
	if man.place in Sport.DEFENSE:
		return (r.call("sack") * 9 + r.call("dint") * 12 + r.call("tkl") * 0.6 + r.call("tfl") * 2 + r.call("pd") * 2) * 1.2
	return r.call("fgm")


## Every award with the men closest to it: [[title, [[man, worth], ...]], ...].
static func race(w: World, many := 3) -> Array:
	var found: Array = []
	var clubs := Campus.mates(w)
	var give := func(title: String, places: Array, value: Callable) -> void:
		var rows: Array = []
		var low := -1e7
		for club: Club in clubs:
			for man in club.men:
				if man.place in places and not man.raw.is_empty():
					var much: float = value.call(man, club)
					if much > low:
						rows.append([man, much])
						if rows.size() > many * 8:
							rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
							rows.resize(many)
							low = rows[-1][1]
		rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
		if not rows.is_empty():
			found.append([title, rows.slice(0, many)])
	var r := func(man: Man, key: String) -> float: return float(man.raw.get(key, 0))
	var out := -1e8
	var young := func(man: Man) -> bool: return man.year == 0 if w.college else (man.past.is_empty() and man.age <= (24 if w.sport == Sport.BASEBALL else 23))
	var newcomer := "Freshman of the year" if w.college else "Rookie of the year"
	if w.sport == Sport.BASEBALL:
		var hitters: Array = ["C", "1B", "2B", "3B", "SS", "LF", "CF", "RF", "DH"]
		give.call("Player of the year", hitters, func(man: Man, club: Club) -> float: return worth(w, man) + club.share() * 12)
		give.call("Pitcher of the year", ["SP"], func(man: Man, club: Club) -> float: return worth(w, man) / 3.0 + club.share() * 6)
		give.call("Reliever of the year", ["RP"], func(man: Man, _club: Club) -> float: return r.call(man, "sv") + (4.0 - float(man.stats["ERA"])) * r.call(man, "outs") / 20.0)
		give.call(newcomer, hitters + ["SP", "RP"], func(man: Man, _club: Club) -> float: return worth(w, man) if young.call(man) else out)
		give.call("Batting champion", hitters, func(man: Man, club: Club) -> float: return float(man.stats["AVG"]) if r.call(man, "pa") >= club.results.size() * 3.1 else out)
		give.call("Home run king", hitters, func(man: Man, _club: Club) -> float: return r.call(man, "hr") + float(man.stats["OPS"]) * 0.1)
	elif w.sport == Sport.BASKETBALL:
		Hoops.awards(w, give)
	else:
		give.call("Player of the year", ["QB", "HB", "WR", "TE"], func(man: Man, club: Club) -> float: return worth(w, man) + club.share() * 60)
		give.call("Best on offense", ["HB", "WR", "TE"], func(man: Man, _club: Club) -> float: return worth(w, man))
		give.call("Best on defense", Sport.DEFENSE, func(man: Man, _club: Club) -> float: return worth(w, man))
		give.call(newcomer, ["QB", "HB", "WR", "TE"] + Sport.DEFENSE, func(man: Man, _club: Club) -> float: return worth(w, man) if young.call(man) else out)
		give.call("Blocker of the year", ["LT", "LG", "C", "RG", "RT"], func(man: Man, club: Club) -> float: return man.overall + club.share() * 8 if r.call(man, "g") >= club.results.size() * 0.7 else out)
		give.call("Kicker of the year", ["K"], func(man: Man, _club: Club) -> float: return worth(w, man))
	return found


## [title, player, club, his numbers, id]
static func _awards(w: World) -> Array:
	var found: Array = []
	for one: Array in race(w, 1):
		var best: Man = one[1][0][0]
		found.append([one[0], best.full(), best.club.id, award_line(w, one[0], best), best.id])
		if best.club == w.user:
			w.tell("%s wins %s!" % [best.full(), (one[0] as String).to_lower()])
	return found


static func first_team_name(w: World) -> String:
	return "All-America team" if w.college else "All-league team"


## The best at every position: [position, name, club, his numbers, id].
static func best_team(w: World) -> Array:
	var spots: Array = {Sport.BASKETBALL: Hoops.PLACES, Sport.BASEBALL: ["SP", "RP", "C", "1B", "2B", "3B", "SS", "LF", "CF", "RF", "DH"]}.get(w.sport, ["QB", "HB", "WR", "WR", "TE", "LT", "LG", "C", "RG", "RT", "K", "LE", "DT", "DT", "RE", "LOLB", "MLB", "ROLB", "CB", "CB", "FS", "SS"])
	var best := {}
	for club: Club in Campus.mates(w):
		for man in club.men:
			var regular := int(man.raw.get("gs" if w.sport == Sport.BASKETBALL else "g", 0)) >= club.results.size() * 0.6 or w.sport == Sport.BASEBALL or man.place == "K"
			if not man.raw.is_empty() and regular:
				var much := man.overall + club.share() * 8 if man.place in ["LT", "LG", "RG", "RT"] or man.place == "C" and w.sport == Sport.FOOTBALL else worth(w, man)
				(best.get_or_add(man.place, []) as Array).append([man, much])
	for place: String in best:
		best[place].sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var found: Array = []
	var used := {}
	for place: String in spots:
		var at: int = used.get(place, 0)
		used[place] = at + 1
		if best.has(place) and best[place].size() > at:
			var man: Man = best[place][at][0]
			found.append([place, man.full(), man.club.id, line_of(w, man), man.id])
	return found


## The best man of the champion in the title games.
static func _finals_award(w: World, champion: Club) -> void:
	var did: Dictionary = w.bracket[-1][0].get("did", {})
	var best: Man = null
	var top := -1e7
	var line := ""
	for man: Man in did:
		if man.club != champion or w.sport == Sport.BASKETBALL and int(did[man].get("g", 0)) == 0:
			continue
		var kept := man.raw
		man.raw = did[man]
		var much := worth(w, man) * (0.7 if w.sport == Sport.FOOTBALL and man.place in Sport.DEFENSE else 1.0)
		if much > top:
			top = much
			best = man
			line = line_of(w, man)
		man.raw = kept
	if best == null:
		return
	w.awards.push_front(["%s MVP" % (round_names(w)[-1] as String).trim_prefix("The "), best.full(), champion.id, line, best.id])
	if champion == w.user:
		w.tell("%s is the MVP of the title games!" % best.full())


# Between seasons

## The words on the button that moves time on.
static func button(w: World) -> String:
	if w.drafting:
		return "Back to the season" if draft_over(w) else ("Your pick" if on_clock(w) == w.user else "My next pick")
	match w.phase:
		"season":
			if w.sport != Sport.FOOTBALL:
				return "Play next game"
			var game := w.next_game(w.user)
			return "Sim the week off" if not game.is_empty() and int(game["day"]) / 7 + 1 > w.week else "Play week %d" % w.week
		"playoffs": return "Play next game" if w.alive(w.user) else ("Play next day" if w.sport != Sport.FOOTBALL else "Play this round")
		"awards": return "To signing day" if w.college else ("To arbitration" if Farm.on(w) else "To contracts")
		"arbitration": return "To contracts"
		"contracts": return "To the market"
		"market": return "Next market day" if w.market_day < MARKET_DAYS else ("To the Rule 5 draft" if Farm.on(w) else "To the draft")
		"draft": return ("To camp" if not Farm.on(w) else "To the Rule 5 draft") if draft_over(w) else ("Your pick" if on_clock(w) == w.user else "My next pick")
		"rule5": return "Hold the Rule 5 draft" if not w.five.get("on", false) else "Pass"
		"signing": return "Open the portal"
		"portal": return "Next week" if w.market_day < PORTAL_WEEKS else "Close the portal"
	return "Start %d" % (w.year + 1)


## Moves the summer one stage on. Returns words when something has to be done first.
static func next(w: World) -> String:
	w.changed()
	if w.drafting:
		return _draft_on(w)
	match w.phase:
		"awards":
			for club in w.clubs:
				for man in club.men + club.pool:
					man.hurt = ""
					man.weeks_out = 0
			if w.college:
				_signing_day(w)
			else:
				_grow_everybody(w)
				if Farm.on(w):
					PayRules.open(w)
					w.phase = "arbitration"
				else:
					_offers(w)
					w.phase = "contracts"
		"arbitration":
			PayRules.finish(w)
			_offers(w)
			w.phase = "contracts"
		"contracts":
			var size := PayRules.offer_size(w)
			for man: Man in w.user.men.filter(func(man: Man) -> bool: return man.years <= 0):
				if not PayRules.answers(w, man, size):
					_leave(w, man)
			w.sort_market()
			w.market_day = 1
			w.phase = "market"
		"market":
			if w.market_day < MARKET_DAYS:
				_market_day(w)
				w.market_day += 1
			else:
				_market_day(w)
				if Farm.on(w):
					# The order is settled now, the draft itself is in July.
					_set_order(w)
					FarmRules.open_five(w)
				else:
					_open_draft(w)
		"draft":
			return _draft_on(w)
		"rule5":
			if not FarmRules.go_five(w):
				w.phase = "camp"
		"signing":
			_open_portal(w)
		"portal":
			_portal_week(w)
		"camp":
			var wrong := trouble(w, w.user)
			if wrong != "":
				return wrong
			_new_year(w)
	return ""


static func _grow_everybody(w: World) -> void:
	if w.sport == Sport.BASEBALL:
		Ballplayer.used_to(w)
	for club in w.clubs:
		for men: Array[Man] in [club.men, club.pool]:
			for man: Man in men.duplicate():
				grow(w, man)
				if _retires(w, man):
					men.erase(man)
					man.club = null
					if club == w.user:
						w.tell("%s retires after %d seasons." % [man.full(), maxi(man.past.size(), 1)])
	for man: Man in w.free_agents.duplicate():
		grow(w, man)
		if _retires(w, man) or man.age > 33 and man.overall < 68:
			w.free_agents.erase(man)


## A year older. Young players move towards what they can be, old ones lose their legs first and their heads last.
static func grow(w: World, man: Man) -> void:
	var change := 0.0
	var gap := man.ceiling - man.overall
	if w.college:
		change = gap * minf(w.rng.randf_range(0.24, 0.66) * Man.GROWS[maxi(man.tier, 0)] * Coaches.learning(w, man), 0.95) + w.rng.randfn(0, 1.2)
	else:
		var learns := Coaches.learning(w, man)
		man.age += 1
		var late := 3 if man.place in ["QB", "K", "P"] else 0
		if man.age <= 27:
			if man.farm > 0:
				# The other part he learned during the season.
				learns *= (1.0 - Farm.IN_SEASON) * Farm.suits(man)
			change = gap * w.rng.randf_range(0.10, 0.40 if w.sport == Sport.BASEBALL else 0.50) * learns + w.rng.randfn(0, 1.4)
		elif man.age <= 30 + late:
			change = w.rng.randfn(0.2 + (learns - 1.0) * 1.5, 1.5)
		else:
			change = -(man.age - 29 - late) * w.rng.randf_range(0.15, 0.75) * clampf(2.0 - learns, 0.6, 1.4)
	for name: String in man.ratings:
		var more := change + w.rng.randfn(0, 1.3)
		if w.sport == Sport.FOOTBALL:
			# Nobody learns to be fast, and a healthy body is a matter of luck.
			more = w.rng.randfn(0, 1.0) if name in ["Injury", "Toughness"] else change * Gridder.REACH * (0.5 if name in Gridder.GIFTS else 1.15) + w.rng.randfn(0, 1.3)
			if name == "Discipline":
				# That comes with the years.
				more = w.rng.randfn(1.2 if man.age <= 27 else 0.3, 1.5)
		elif w.sport == Sport.BASKETBALL and change > 0:
			more += change * (Coaches.practice(man.club, name) - 1.0)
		if name == "Discipline":
			# That comes with the years.
			more = w.rng.randfn(1.2 if man.age <= 27 else 0.3, 1.5)
		elif change < 0:
			more = change * (0.25 if "IQ" in name or name in ["Vision", "Plate vision", "Plate discipline", "Batting clutch", "Pitching clutch", "BB/9", "Bunting", "Composure", "Play recognition", "Awareness", "Ball carrier vision", "Play action", "Short throw accuracy", "Medium throw accuracy", "Kick accuracy", "Toughness", "Discipline", "Control", "Passing", "Three-point", "Free throw", "Post moves"] else (1.5 if name in ["Speed", "Acceleration", "Agility", "Change of direction", "Jumping", "Velocity", "Stamina", "Vertical", "Dunk", "Stealing", "Drag bunting", "Pop time"] else 1.0)) + w.rng.randfn(0, 1.0)
		man.ratings[name] = clampi(roundi(man.ratings[name] + more), 25, 99)
	w.judge(man)
	man.ceiling = clampf(maxf(man.ceiling, man.overall), 40, 99) if w.college or man.age <= 27 else float(man.overall)
	if man.scouted < 100:
		man.scouted = mini(100, man.scouted + 15)


static func _retires(w: World, man: Man) -> bool:
	var late := 4 if man.place in ["QB", "K", "P"] else 0
	return man.age > 32 + late and w.rng.randf() < (man.age - 32 - late) * 0.09 + maxf(70 - man.overall, 0) * 0.03 or man.age > 41 + late


static func _leave(w: World, man: Man) -> void:
	if man.club == w.user:
		w.tell("%s leaves as a free agent." % man.full())
	var club := man.club
	club.men.erase(man)
	club.pool.erase(man)
	club.refresh()
	man.club = null
	man.farm = 0
	man.forty = false
	man.number = 0
	man.next_years = 0
	man.pay = w._worth(man)
	man.years = 0
	man.note = w._pick(["Wants to win now", "Wants the most money", "Wants to start", "Wants to stay near home", "Wants a long contract"]) if man.tag == "" or club == w.user else PayRules.COSTS
	w.free_agents.append(man)


## Clubs decide whom to keep. The user's own wait for an answer on the Contracts page.
static func _offers(w: World) -> void:
	var size := PayRules.offer_size(w) if Farm.on(w) else 0.0
	# In baseball most of those who are free after six years want to see what others pay.
	var stay := [0.45, 0.35] if Farm.on(w) else [0.72, 0.5]
	for club in w.clubs:
		var ending: Array = club.men.filter(func(man: Man) -> bool: return man.years <= 0)
		ending.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
		for man: Man in ending:
			man.pay = maxf(0.8, snappedf(w._worth(man) * clampf(1.0 - Coaches.gives(club, "deal"), 0.8, 1.2), 0.1))
			if club == w.user:
				# An unhappy player asks for more, or won't stay at all.
				man.pay = snappedf(man.pay * (1.0 + maxf(60 - man.mood, 0) * 0.008), 0.1)
				continue
			var starter := club.at(man.place).find(man) < w._starters(man.place)
			if club.payroll() <= club.budget and w.rng.randf() < stay[0 if starter else 1] - maxf(man.age - 31, 0) * 0.08:
				man.years = w.rng.randi_range(1, 5 if man.age < 30 else 2)
			else:
				if size > 0.0 and man.pay >= size and PayRules.cant_offer(w, man) == "":
					man.tag = club.id
					man.had_offer = true
				_leave(w, man)


## The user keeps one of his own.
static func resign(w: World, man: Man, years: int) -> String:
	if man.mood < 35:
		return "%s doesn't want to stay." % man.full()
	if w.user.payroll() > w.user.budget:
		return "You are over your budget. Let somebody go first."
	man.years = years
	w.tell("%s stays for %d year%s." % [man.full(), years, "" if years == 1 else "s"])
	return "%s signs for %d year%s at $%.1f M." % [man.full(), years, "" if years == 1 else "s", man.pay]


static func _join(w: World, club: Club, man: Man) -> void:
	w.free_agents.erase(man)
	if Farm.on(w):
		PayRules.moved(w, club, man)
		if PayRules.playing(w):
			man.came = w.year
	man.club = club
	man.forty = true
	man.farm = 0
	club.men.append(man)
	man.number = w.free_number(club, man)
	man.mood = maxi(man.mood, 66)
	club.refresh()


## One day of free agency: every other club may sign somebody it needs.
static func _market_day(w: World) -> void:
	var turn := w.clubs.duplicate()
	for i in range(turn.size() - 1, 0, -1):
		var j := w.rng.randi_range(0, i)
		var kept: Club = turn[i]
		turn[i] = turn[j]
		turn[j] = kept
	for go in 2:
		for club: Club in turn:
			if club == w.user:
				continue
			var left := club.budget - club.payroll()
			var best: Man = null
			var top := 0.0
			for man: Man in w.free_agents.slice(0, 90):
				if man.pay > left:
					continue
				var own := club.at(man.place)
				var many := w._starters(man.place)
				var worst := own[many - 1].overall if own.size() >= many else 45
				var better := float(man.overall - worst) + (4.0 if own.size() < Sport.PLACES[w.sport][man.place][0] else 0.0) + w.rng.randfn(0, 2)
				if better > maxf(top, 1.0):
					top = better
					best = man
			if best:
				best.years = w.rng.randi_range(1, 4 if best.age < 30 else 2)
				_join(w, club, best)
				if best.overall >= 82:
					w.tell("%s signs with %s for $%.1f M a year." % [best.full(), club.full(), best.pay])
	for man in w.free_agents:
		man.pay = maxf(0.8, snappedf(man.pay * 0.90, 0.1))


# The draft

static func _open_draft(w: World) -> void:
	w.pick = 0
	w.picked.clear()
	if Farm.on(w):
		if w.slots.is_empty():
			_set_order(w, true)
		w.drafting = true
		w.drafted = w.year
		w.tell("Draft day! %d rounds, and you pick %s." % [DRAFT_ROUNDS[w.sport], World.ordinal(w.slots.find(w.user) + 1)])
		return
	w.phase = "draft"
	_set_order(w)


## The worst go first. A new league has no last season, so there the weakest team does.
static func _set_order(w: World, new := false) -> void:
	w.order = by_power(w) if new else w.clubs.duplicate()
	if new:
		w.order.reverse()
	else:
		w.order.sort_custom(func(a: Club, b: Club) -> bool: return a.share() < b.share() if a.won != b.won else a.scored - a.allowed < b.scored - b.allowed)
	if Farm.on(w):
		FarmRules.draft_order(w, w.order.slice(-12) if new else w.seeding)
		PayRules.slots(w)


## The day of baseball's draft: the first one of the long break in July.
static func july(w: World) -> int:
	var best := 0
	var wide := 1
	var before := -1
	for game in w.games:
		var day: int = game["day"]
		if before >= 0 and day - before > wide and w.date_of(before + 1)["month"] == 7:
			best = before + 1
			wide = day - before
		before = day
	return best if best > 0 else before * 55 / 100


## The next thing in the draft. Returns words when the user has to pick.
static func _draft_on(w: World) -> String:
	if draft_over(w):
		_close_draft(w)
	elif on_clock(w) == w.user:
		return "It's your pick. Choose a player, or let your scouts pick."
	else:
		pick_on(w)
	return ""


## The other clubs pick, at most this many of them, until it's the user's turn. Returns how many did.
static func pick_on(w: World, many := 100_000) -> int:
	var done := 0
	while done < many and not draft_over(w) and on_clock(w) != w.user:
		take(w, _choice(w, on_clock(w)))
		done += 1
	return done


## Whether the user has another turn in this draft.
static func has_pick_left(w: World) -> bool:
	if draft_over(w):
		return false
	return w.slots.slice(w.pick).has(w.user) if not w.slots.is_empty() else w.order.has(w.user) and w.pick < w.order.size() * (int(DRAFT_ROUNDS[w.sport]) - 1) + w.order.rfind(w.user) + 1


## The scouts do all of the rest.
static func finish_draft(w: World) -> void:
	while not draft_over(w):
		take(w, advice(w) if on_clock(w) == w.user else _choice(w, on_clock(w)))
	_close_draft(w)


static func draft_over(w: World) -> bool:
	return w.pick >= (w.order.size() * int(DRAFT_ROUNDS[w.sport]) if w.slots.is_empty() else w.slots.size()) or w.prospects.is_empty()


static func on_clock(w: World) -> Club:
	return null if draft_over(w) else (w.order[w.pick % w.order.size()] if w.slots.is_empty() else w.slots[w.pick])


static func _choice(w: World, club: Club) -> Man:
	var best: Man = null
	var top := -1e9
	for man: Man in w.prospects.slice(0, 14):
		var own := club.at(man.place)
		var need := 0.0
		if w.sport == Sport.FOOTBALL:
			need = clampf((76.0 - own[0].overall if not own.is_empty() else 20.0) * 0.18, -2.5, 4.0)
			if man.place in ["K", "P", "FB"]:
				need -= 14.0
		elif w.sport == Sport.BASKETBALL and not own.is_empty():
			need = clampf((78.0 - own[0].overall) * 0.12, -1.5, 2.0)
		# Good scouts see through what everybody says about him.
		var value := w._hype(man) - man.doubt * 0.6 * clampf(Coaches.gives(club, "scouting") * 1.2, 0.0, 0.7) + need + w.rng.randfn(0, 2.2)
		if value > top:
			top = value
			best = man
	return best


## What the user's own scouts would do: the board first, then the best left.
static func advice(w: World) -> Man:
	var best: Man = null
	var top := -1e9
	for man: Man in w.prospects.slice(0, 40):
		var own := w.user.at(man.place)
		var value := man.overall * 0.55 + man.ceiling * 0.45 + man.doubt * (1.0 - man.scouted / 100.0) + (5.0 if man.wanted else 0.0) - (14.0 if man.place in ["K", "P", "FB"] and w.sport == Sport.FOOTBALL else 0.0)
		if w.sport == Sport.FOOTBALL and not own.is_empty():
			value += clampf((74.0 - own[0].overall) * 0.15, -2.0, 3.0)
		if value > top:
			top = value
			best = man
	return best


static func take(w: World, man: Man) -> void:
	var club := on_clock(w)
	w.prospects.erase(man)
	man.club = club
	man.badge = ""
	man.wanted = false
	man.years = 6 if w.sport == Sport.BASEBALL else 4
	man.pay = maxf(0.8, snappedf(({Sport.FOOTBALL: 9.0, Sport.BASKETBALL: 13.0}.get(w.sport, 6.0) as float) * exp(-w.pick / 14.0), 0.1))
	man.raw = {}
	if w.sport == Sport.BASEBALL:
		GloveStyle.drafted(man)
		Farm._sign(w, man, 5 if man.age <= 19 else 4)
		# In July his first season still lies ahead of him.
		man.seasons = 0 if w.drafting else 1
		club.pool.append(man)
	else:
		club.men.append(man)
		man.number = w.free_number(club, man)
		club.refresh()
	w.picked.push_front([w.pick + 1, club.id, man.id, man.full(), man.place])
	if club == w.user:
		w.tell("You draft %s, %s, with pick %d." % [man.full(), Sport.long_name(w.sport, man.place).to_lower(), w.pick + 1])
	w.pick += 1


static func _close_draft(w: World) -> void:
	# Nobody picked them: the best try their luck as free agents.
	for man: Man in w.prospects.slice(0, 25):
		man.pay = 0.8
		man.note = "Just wants a chance"
		man.badge = ""
		man.wanted = false
		w.free_agents.append(man)
	w.prospects.clear()
	w.sort_market()
	if w.drafting:
		_to_work(w)
		return
	w.phase = "camp"
	if Farm.on(w):
		FarmRules.open_five(w)


## After the draft in July: the new men report to the farm clubs, and the scouts start on next year's class.
static func _to_work(w: World) -> void:
	w.drafting = false
	for club in w.clubs:
		var before := club.pool.size()
		Farm.stock(w, club)
		if club != w.user or w.helper[0]:
			Farm.settle(w, club)
		if club == w.user:
			var new := w.picked.filter(func(row: Array) -> bool: return row[1] == club.id).size()
			w.tell("Your %d draft picks can play from today on.%s" % [new, " %d others were let go to make room." % (before - club.pool.size()) if before > club.pool.size() else ""])
	w.new_class()
	w.tell("The class of %d is on your draft board." % (w.year + 1))


# Signing day in college

static func _signing_day(w: World) -> void:
	var trail := w.trail
	(trail.host as RecruitDesk).forget()
	# Did those who were promised playing time last year get it?
	var here := {}
	for club in w.clubs:
		for man in club.men:
			here[man.id] = man
	w.lied_to = trail.check_promises(func(id: int, school: String) -> Variant:
		var man: Man = here.get(id)
		if man == null or man.club.id != school:
			return null
		return int(man.raw.get("g", 0)) >= man.club.results.size() * (0.4 if w.sport == Sport.FOOTBALL else 0.2) or w.trail_depth(man) < w._starters(man.place) + 1)
	trail.signing_day()
	trail.sign_the_rest()
	# Seniors finish, and the very best juniors go to the pros.
	var gone: Array[Man] = []
	for club in w.clubs:
		for man: Man in club.men.duplicate():
			if man.year >= 3 or man.year == 2 and man.overall >= 88 and w.rng.randf() < 0.6:
				club.men.erase(man)
				gone.append(man)
				if club == w.user and man.overall >= 74:
					w.tell("%s leaves for the pros." % man.full() if man.overall >= 82 else "%s graduates." % man.full())
			else:
				man.year += 1
				man.age += 1
				grow(w, man)
				# Sponsors notice who got better.
				man.pay = maxf(man.pay, snappedf(lerpf(man.pay, w._worth(man), 0.6), 5.0))
	gone.sort_custom(func(a: Man, b: Man) -> bool: return w._hype(a) > w._hype(b))
	w.left = gone.slice(0, DraftClass.MANY[w.sport]).map(func(man: Man) -> Dictionary: return DraftClass.describe(w, man))
	w.left_year = w.year
	w.signed.clear()
	for man in w.recruits:
		if man.promised:
			_enter(w, man, man.from())
	w.recruits.clear()
	for club in w.clubs:
		club.refresh()
	Coaches.signed(w)
	w.phase = "signing"
	w.find_leavers(w.lied_to)
	var mine := w.unhappy()
	if not mine.is_empty():
		w.tell("%s. You have time for %s." % ["%s wants to leave" % mine[0].full() if mine.size() == 1 else "%d of your players want to leave" % mine.size(), BsePress.count(w.talks_left, "talk")])


static func _enter(w: World, man: Man, from: String) -> void:
	man.club = man.promised
	man.promised = null
	man.club.men.append(man)
	man.number = w.free_number(man.club, man)
	man.wanted = false
	man.badge = ""
	man.mood = 74
	man.pay = maxf(float(w.race_of(man).side(man.club.id)["money"]), snappedf(w._worth(man) * 0.4, 5.0))
	w.signed.append([man, man.club.id, man.stars, from])


# The portal, in the weeks after signing day

static func _open_portal(w: World) -> void:
	w.phase = "portal"
	w.market_day = 1
	if w.trail == null:
		w.trail = RecruitDesk.make(w)
	w.open_portal(w.lied_to)
	w.lied_to = []
	var own := w.portal.filter(func(man: Man) -> bool: return man.club == w.user)
	w.tell("The transfer portal is open: %d players look for a new school." % w.portal.size())
	for man: Man in own:
		w.tell("%s wants to leave: %s." % [man.full(), man.note.to_lower()])


static func _portal_week(w: World) -> void:
	var trail := w.trail
	(trail.host as RecruitDesk).forget()
	trail.step(minf(w.market_day / float(PORTAL_WEEKS + 1), 0.99))
	w.market_day += 1
	if w.market_day <= PORTAL_WEEKS:
		return
	trail.signing_day()
	for man in w.portal:
		if man.promised == null or man.club == null or man.promised == man.club:
			man.promised = null
			if man.club == w.user:
				w.tell("%s found nothing better and stays." % man.full())
			continue
		var from := man.club
		from.men.erase(man)
		_enter(w, man, "From %s" % from.city)
		if from == w.user:
			w.tell("%s transfers to %s." % [man.full(), man.club.city])
	w.portal.clear()
	trail.close_year(w.year)
	for club in w.clubs:
		club.refresh()
	w.phase = "camp"


# Rosters

## A free agent signs with the user.
static func sign_him(w: World, man: Man) -> String:
	var club := w.user
	if Farm.beginner(w, man):
		w.free_agents.erase(man)
		man.club = club
		Farm._sign(w, man, 5 if man.age <= 19 else 4)
		club.pool.append(man)
		w.sort_market()
		return "%s signs and goes to %s." % [man.full(), Farm.team(w, club, man.farm).full()]
	var left := club.budget - club.payroll()
	if man.pay > left:
		return "He costs $%.1f M and you have $%.1f M left." % [man.pay, left]
	if w.phase in ["season", "playoffs"] and FarmRules.active(club) >= limit(w):
		return "Your roster is full. Release somebody first."
	if Farm.on(w) and FarmRules.forty(club) >= FarmRules.FORTY:
		return "Your 40-man list is full. Take somebody off it first."
	man.years = 1 if w.phase in ["season", "playoffs"] or man.age > 32 else w.rng.randi_range(1, 3)
	_join(w, club, man)
	w.sort_market()
	return "%s signs for $%.1f M a year, %d year%s." % [man.full(), man.pay, man.years, "" if man.years == 1 else "s"]


## The user lets somebody go. Half of this year's money is still owed.
static func release(w: World, man: Man) -> String:
	var club := man.club
	var small := man.farm > 0 and not man.forty
	club.pool.erase(man)
	club.men.erase(man)
	if man.loan != "":
		man.club = null
		FarmRules.give_back(w, man)
		club.refresh()
		return "%s goes back to his old club." % man.full()
	man.farm = 0
	man.forty = false
	man.listed = 0
	man.next_years = 0
	man.asks = 0.0
	if not w.college:
		if man.years > 0 and man.pay > 1.0:
			club.dead += man.pay / 2.0 * clampf(1.0 - Coaches.gives(club, "dead"), 0.3, 1.0)
		man.pay = w._worth(man)
		man.years = 0
		man.note = "Just wants a chance"
		if not small or man.overall >= 58:
			w.free_agents.append(man)
		w.sort_market()
	man.club = null
	club.refresh()
	return "%s is released." % man.full()


static func send_down(w: World, man: Man) -> String:
	return FarmRules.option(w, man)


static func call_up(w: World, man: Man) -> String:
	return FarmRules.call_up(w, man)


## What a list of players is worth to another club: one star beats four ordinary men.
static func value(men: Array) -> float:
	var parts: Array = men.map(func(man: Man) -> float: return Shared.worth(man))
	parts.sort()
	parts.reverse()
	var sum := 0.0
	for i in parts.size():
		sum += parts[i] * [1.0, 0.7, 0.5, 0.35][mini(i, 3)]
	return sum


## True when a team has a full set of better men where he plays, so it would only let him go.
static func _crowded(w: World, club: Club, man: Man, give: Array, get: Array) -> bool:
	if man.age < 27 and w.sport == Sport.BASEBALL:
		return false
	var better := club.at(man.place).filter(func(one: Man) -> bool: return not one in get and one.overall >= man.overall).size()
	better += give.filter(func(one: Man) -> bool: return one != man and one.place == man.place and one.overall > man.overall).size()
	return better >= int(Sport.PLACES[w.sport][man.place][0])


static func trade(w: World, other: Club, give: Array, get: Array) -> String:
	if give.is_empty() or get.is_empty():
		return "Pick at least one player on both sides."
	# In sandbox mode nobody has to agree, if the user wants it so.
	var free := w.sandbox and w.any_trade
	if not free and (w.phase == "playoffs" or w.phase == "season" and w.cursor > w.games.size() * 0.72):
		return "The trade deadline has passed."
	if Farm.on(w):
		for man: Man in give + get:
			if not free and PayRules.says_no(w, man):
				return "%s says no. With ten years in the big leagues and five with his club, he may." % man.full()
			if man.asks > 0.0:
				return "Settle arbitration with %s first." % man.full()
	var pays := func(sum: float, man: Man) -> float: return sum + man.pay
	var more: float = get.reduce(pays, 0.0) - give.reduce(pays, 0.0)
	if not free and more > 0 and w.user.payroll() + more > w.user.budget:
		return "That puts you $%.1f M over your budget." % (w.user.payroll() + more - w.user.budget)
	if not free and value(give) < value(get) * (1.04 - clampf(Coaches.gives(w.user, "trade"), 0.0, 0.04)):
		return "They said no. They want more for him."
	if Farm.on(w):
		for pair: Array in [[w.user, give, get, "Your"], [other, get, give, "Their"]]:
			var less: int = pair[1].filter(func(man: Man) -> bool: return man.forty).size()
			var plus: int = pair[2].filter(func(man: Man) -> bool: return man.forty).size()
			if plus > less and pair[0] == w.user and FarmRules.forty(pair[0]) + plus - less > FarmRules.FORTY:
				return "Your 40-man list has no room for that."
		if give.any(func(man: Man) -> bool: return man.loan != "") or get.any(func(man: Man) -> bool: return man.loan != ""):
			return "A Rule 5 player can't be traded this season."
	for man: Man in give:
		if not free and man.farm == 0 and _crowded(w, other, man, give, get):
			return "They said no. They have no room for %s, their players there are better." % man.full()
	for pair: Array in [[give, w.user, other], [get, other, w.user]]:
		for man: Man in pair[0]:
			if PayRules.playing(w):
				man.came = w.year
			if man.farm > 0:
				(pair[1] as Club).pool.erase(man)
				(pair[2] as Club).pool.append(man)
				man.club = pair[2]
				man.kept = false
				continue
			(pair[1] as Club).men.erase(man)
			(pair[2] as Club).men.append(man)
			man.club = pair[2]
			man.number = w.free_number(pair[2], man)
	w.user.refresh()
	if Farm.on(w) and w.phase in ["season", "playoffs"]:
		FarmRules.trim(w, other)
		FarmRules.doctor(w, other)
	elif w.phase in ["season", "playoffs"]:
		tidy(w, other)
	else:
		other.refresh()
	w.changed()
	w.measure(false)
	w.tell("You trade %s to %s for %s." % [" and ".join(give.map(func(man: Man) -> String: return man.full())), other.city, " and ".join(get.map(func(man: Man) -> String: return man.full()))])
	return "Deal. The players change teams today."

static func limit(w: World) -> int:
	var sum := 0
	for place: String in Sport.PLACES[w.sport]:
		sum += int(Sport.PLACES[w.sport][place][1 if w.college else 0])
	# Two more from the first of September on.
	return sum + (2 if Farm.on(w) and w.phase == "season" and w.today >= 160 else 0)


## How many a team needs at every position to play.
static func fewest(w: World) -> Dictionary:
	return {"PG": 2, "SG": 2, "SF": 2, "PF": 2, "C": 2} if w.sport == Sport.BASKETBALL else {"SP": 4, "RP": 5, "C": 1} if w.sport == Sport.BASEBALL else {"QB": 1, "HB": 1, "WR": 3, "TE": 1, "LT": 1, "LG": 1, "C": 1, "RG": 1, "RT": 1, "LE": 1, "DT": 2, "RE": 1, "LOLB": 1, "MLB": 1, "ROLB": 1, "CB": 3, "FS": 1, "SS": 1, "K": 1, "P": 1}


## What is wrong with a roster, or "".
static func trouble(w: World, club: Club) -> String:
	var many := FarmRules.active(club)
	if Farm.on(w) and FarmRules.forty(club) > FarmRules.FORTY:
		return "You have %d players on your 40-man list. Take %d off it, or let your assistant do it." % [FarmRules.forty(club), FarmRules.forty(club) - FarmRules.FORTY]
	if many > limit(w):
		return "You have %d players and only %d may stay. Release %d, or let your assistant do it." % [many, limit(w), many - limit(w)]
	var least := fewest(w)
	for place: String in least:
		if club.at(place).size() < least[place]:
			return "You need at least %d at %s. Sign somebody, or let your assistant do it." % [least[place], Sport.long_name(w.sport, place).to_lower()]
	if w.sport == Sport.BASEBALL and club.men.filter(func(man: Man) -> bool: return not man.place in ["SP", "RP"]).size() < 10:
		return "You need at least 10 hitters. Sign somebody, or let your assistant do it."
	return ""


## Keeps the best at every position and fills the holes.
static func tidy(w: World, club: Club) -> void:
	var farms := w.sport == Sport.BASEBALL and not w.college
	var kept: Array[Man] = []
	var out: Array[Man] = []
	for place: String in Sport.PLACES[w.sport]:
		var many: int = Sport.PLACES[w.sport][place][1 if w.college else 0]
		var own := club.at(place)
		if farms:
			own.append_array(club.pool.filter(func(man: Man) -> bool: return man.place == place))
		var worth := func(man: Man) -> float: return man.overall + (maxf(man.ceiling - man.overall, 0) * (0.35 if w.college else 0.12)) + (2.0 if farms and man in club.men else 0.0) + (5.0 if man.loan != "" else 0.0)
		own.sort_custom(func(a: Man, b: Man) -> bool: return worth.call(a) > worth.call(b))
		while own.size() < many:
			own.append(_filler(w, club, place))
		kept.append_array(own.slice(0, many))
		out.append_array(own.slice(many))
	for man in kept:
		man.club = club
		if man in club.pool:
			club.pool.erase(man)
			if man.service == 0:
				man.years = 6
			man.pay = maxf(man.pay, 0.8)
		man.farm = 0
		man.forty = farms
		if not man in club.men:
			man.number = w.free_number(club, man)
	club.men = kept
	for man in out:
		if farms and man.loan != "":
			FarmRules.give_back(w, man)
		elif farms and (man in club.pool or FarmRules.stuck(man) == ""):
			if not man in club.pool:
				man.farm = 1
				club.pool.append(man)
		else:
			club.pool.erase(man)
			man.club = null
			man.forty = false
			man.listed = 0
			if not w.college and man.overall >= 60:
				man.pay = w._worth(man)
				w.free_agents.append(man)
	if farms:
		FarmRules.trim(w, club)
		Farm.stock(w, club)
		if club != w.user or w.helper[0]:
			Farm.settle(w, club)
	club.refresh()


static func _filler(w: World, club: Club, place: String) -> Man:
	if not w.college:
		# Somebody without a team, if he's cheap.
		for man in w.free_agents:
			if man.place == place and man.pay <= 2.5 and man.overall >= 60:
				w.free_agents.erase(man)
				man.pay = 0.8
				man.years = 1
				return man
	var made := w._man(place, clampf(w.rng.randfn(club.level * 0.22 + 45.0 if w.college else 62.0, 4), 42, 76), club)
	made.year = 0
	made.redshirt = false
	if w.college:
		made.age = 18
		made.ceiling = clampf(made.overall + w.rng.randf_range(3, 19), 45, 90)
		made.tier = int(w.rng.randf() < 0.25)
	else:
		made.age = w.rng.randi_range(23, 27)
		made.pay = 0.8
		made.years = 1
	return made


static func _new_year(w: World) -> void:
	for club in w.clubs:
		if club != w.user:
			tidy(w, club)
		elif w.sport == Sport.BASEBALL and not w.college:
			Farm.stock(w, club)
			if w.helper[0]:
				Farm.settle(w, club)
		w._rate(club)
		if w.college:
			# A program's fame follows what it does.
			var before := club.level
			club.level = clampf(club.level + (club.share() - 0.5) * 4.0 * (1.0 + maxf(Coaches.gives(club, "fame"), -0.5) * signf(club.share() - 0.5)) - (club.level - 70.0) * 0.03, 50, 98)
			club.budget = roundi(club.budget * pow(club.level / before, 3.0))
	if w.sport == Sport.FOOTBALL:
		Playbook.summer(w)
	w.year += 1
	w.free_agents = w.free_agents.slice(0, 80)
	w.market_day = 1
	if not Farm.on(w) or w.prospects.is_empty():
		w.new_class()
	elif w.prospects.size() < 400:
		w.more_prospects(w.prospects.size())
	Coaches.summer(w)
	start(w)
