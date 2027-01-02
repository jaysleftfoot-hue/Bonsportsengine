class_name World
extends RefCounted
## One made-up league in the middle of its season. Everything comes from the seed, so the same league always looks the same.
## Games are played by BallSim, GridSim and HoopSim, the calendar and the summer are in Season.

## Talks with players who want to leave: a football team has more than three times as many players.
const TALKS := {"football": 5, "baseball": 3}
const FACES := 26
const MONTHS: Array[String] = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const DAYS: Array[String] = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

var sport := ""
var college := false
var title := ""
var short := ""
var groups: Array[String] = []
var slogans: Array[String] = []
## College football: which series every conference plays in, 0 or 1, and what the two are called.
var series: Array[int] = []
var series_names: Array[String] = []
var clubs: Array[Club] = []
var user: Club
## { day, home, away, home_score, away_score, played, series }, in order of time. day counts from the first day of the season.
var games: Array[Dictionary] = []
var opening := 0
## Today, counted from the first day of the season.
var today := 0
var week := 0
var free_agents: Array[Man] = []
var prospects: Array[Man] = []
## High school recruits.
var recruits: Array[Man] = []
var portal: Array[Man] = []
## Between signing day and the portal: who wants to leave his school, in which year that was found, how many talks the
## user has left to change minds, and the ids of those who have already said no.
var leavers: Array[Man] = []
var leavers_year := 0
var talks_left := 0
var said_no: Array = []
## The user's own rules for this save: how easily players leave (1 is normal, 0 never), and the most who may leave one school
## in a summer (0 is no limit).
var transfers := 1.0
var transfer_most := 0
var rng := RandomNumberGenerator.new()
var luck := 0
var year := 2027
## season, playoffs, awards, contracts, draft, market, signing.
var phase := "season"
## The user's choices for football games, see Football.plan(), and for basketball games, see Hoops.PLAN.
var plan: Array = [1, 1, 1, 1, 1, 1]
## Plays the user wants to see more often.
var stars: Array = []
## The user's plays this season: play to [calls, yards, touchdowns].
var calls := {}
## The book before the last change: [day, book, how well it was known].
var old_book: Array = []
## News for the first day of the next season.
var later: Array = []
## What happened: [day, words], newest first.
var news: Array = []
## Seasons gone by: { year, champion, record, finish, best }.
var history: Array = []
## The user's last game, with its box score.
var last_game := {}
## The playoff tree: rounds of { a, b, seed_a, seed_b, won_a, won_b, winner }.
var bracket: Array = []
var bowls: Array = []
## The playoffs of the other football series.
var other_bracket: Array = []
var other_seeding: Array[Club] = []
## Where every pro club finished in its division last year, from 0. The football schedule goes by it.
var places := {}
## College: how many conference games everybody plays, by conference.
var conference_games: Array[int] = []
## The conference tournaments: who is still in, by conference, and who won. In basketball the Bon Cup, see Hoops.cup().
var finals := {}
var crowned := {}
var next_id := 1
## Draft: whose turn it is, counted from 0, and the order of clubs.
var pick := 0
var order: Array[Club] = []
var picked: Array = []
## Pro baseball drafts in July, in the middle of the season: whether it is on, its day, and the last year that had one.
var drafting := false
var draft_day := 0
var drafted := 0
## The first game not played yet.
var cursor := 0
var market_day := 1
## Pro baseball: [year, league, club id, level, record] of the farm leagues' champions, who is on waivers as
## [man, club, day, the user wants him], the young players abroad, and the state of the Rule 5 draft.
var farm_titles: Array = []
var waivers: Array = []
var abroad: Array[Man] = []
var abroad_year := 0
## Pro baseball: what players ask for, against the first year. It goes up when the clubs have money left.
var prices := 1.0
var five := {}
## Arbitration: the big league time from which somebody goes early, and how it went this winter as
## [club id, player, position, overall, he asked, the club said, he gets, how].
var early := 0
var cases: Array = []
## Draft picks changing hands for free agents as [gets one, loses one], and the draft as a list with its rounds.
var owed: Array = []
var slots: Array[Club] = []
var slot_rounds: Array = []
## What the assistant does: places men on the farm teams, and looks after the injured list.
var helper: Array = [true, true]
## [title, player, club id, his numbers, player id]
var awards: Array = []
## The best man at every position: [position, name, club, his numbers, id].
var first_team: Array = []
## Who is in the playoffs, best first (pro: one half after the other).
var seeding: Array[Club] = []
## How many players have said yes to each school.
var trail: BseRecruiting
## What the user's staff wants to get done this season: [words, what, how many, reached].
var coach_goals: Array = []
## Who can be hired, by job: [[], [coach...], [coach...]]. A coach with "at" still works for that school.
var coach_market: Array = []
## Whether the head coach spends his points himself.
var coach_decides := false
## News from recruiting everywhere, the newest first: [day, words, who, school].
var wire: Array = []
## Those who were promised playing time and didn't get it.
var lied_to: Array = []
## Signing day: [player, club id, stars, where he comes from].
var signed: Array = []
## Everybody who left college last summer, as rows for a draft class file, and the year.
var left: Array = []
var left_year := 0
## Average and spread of every rating among men who play, and of football's units among clubs.
var norms := {}
var _unit_norm := {}
var _units := {}
var _schools: Array = []

## The mod this league comes from, or "". Its names stay with the franchise, so it goes on without the mod.
var pack := ""
## Sandbox mode, where everything can be changed (see Sandbox). Once it is on, it stays on.
var sandbox := false:
	set(on):
		sandbox = sandbox or on
## Only there: other teams take every trade.
var any_trade := false
var own_names := {}

static var _names := {}


static func make(new_sport: String, is_college: bool, club_id := "", luck := 9, from := "", rosters := {}) -> World:
	var world := World.new()
	world.sport = new_sport
	world.college = is_college
	world.luck = luck
	world.rng.seed = hash("%s/%s/%d" % [new_sport, is_college, luck])
	names()
	world.pack = from
	var mod := Mods.read(world.edition(), from)
	world.own_names = mod["names"]
	world._read(club_id, mod["data"])
	world.year = 2027 if new_sport == Sport.BASEBALL else 2026
	world._people()
	var squads: Dictionary = (mod["squads"] as Dictionary).merged(rosters, true)
	var paid: Dictionary = Mods.fill(world, squads) if not squads.is_empty() else {}
	world._budgets()
	if not squads.is_empty():
		Mods.pay(world, paid)
	world._outsiders()
	Season.start(world)
	if Farm.on(world):
		PayRules.first(world, paid)
	if new_sport == Sport.BASEBALL and squads.is_empty():
		Ballplayer.used_to(world)
	return world


static func names() -> void:
	if _names.is_empty():
		_names = JSON.parse_string(FileAccess.get_file_as_string("res://data/names.json"))
		Playbook.read()


func edition() -> String:
	return "%s_%s" % [sport, "college" if college else "pro"]


func _read(club_id: String, data: Dictionary) -> void:
	title = data["name"]
	short = data["short"]
	groups.assign(data["groups"])
	slogans.assign(data.get("slogans", []))
	conference_games.assign(data.get("conference_games", []))
	if data.has("series_names"):
		series.assign(data["series"])
		series_names.assign(data["series_names"])
	var i := 0
	for one: Dictionary in data["clubs"]:
		var club := Club.new()
		club.id = one["id"]
		club.city = one["city"]
		club.name = one["name"]
		club.group = int(one["group"])
		club.division = one["division"]
		club.state = one.get("state", "")
		club.book = one.get("book", "")
		club.primary = Color(str(one["primary"]))
		club.secondary = Color(str(one["secondary"]))
		club.level = float(one["level"]) if college else clampf(rng.randfn(74.0, 8.5 if sport != Sport.BASKETBALL else 6.0), 56.0, 92.0)
		if pack != "" and not college and float(one.get("level", 0)) > 0.0:
			club.level = one["level"]
		club.badge = i % 6
		club.budget = roundi(rng.randf_range(120, 260)) if sport == Sport.BASEBALL else 255
		clubs.append(club)
		if club.id == club_id:
			user = club
		i += 1
	if user == null:
		var usual: String = {"baseball_pro": "MAD", "football_pro": "TAM", "baseball_college": "LEX", "football_college": "MAD", "basketball_pro": "TAM"}[edition()]
		for club in clubs:
			if club.id == usual:
				user = club
	if user == null:
		user = clubs[0]
	for club in clubs:
		club.sport = sport
		club.pack = pack
		club.home = edition()
	mend()


## Gives clubs what an older saved franchise doesn't have yet.
func mend() -> void:
	if sport == Sport.BASEBALL:
		# A franchise from before the ratings of The Show.
		var old := everybody().filter(func(man: Man) -> bool: return Ballplayer.is_old(man.ratings))
		for man: Man in old:
			Ballplayer.renew(man)
		if not old.is_empty():
			norms.clear()
			measure()
		# And one from before anybody could play a second position.
		var all := everybody()
		if not all.is_empty() and not all.any(func(man: Man) -> bool: return man.also != ""):
			for man in all:
				Ballplayer.learn_places(rng, man)
			Ballplayer.used_to(self)
		for man in everybody() + portal:
			BatStance.settle(man)
			GloveStyle.settle(man)
			PitchStyle.settle(man)
		for row: Array in signed:
			BatStance.settle(row[0])
			GloveStyle.settle(row[0])
			PitchStyle.settle(row[0])
	elif sport == Sport.FOOTBALL:
		# And one from before the ratings of Madden.
		var old := everybody().filter(func(man: Man) -> bool: return Gridder.is_old(man.ratings))
		for man: Man in old:
			Gridder.renew(man)
		if not old.is_empty():
			_unit_norm.clear()
			measure()
		for man: Man in everybody() + portal + recruits + prospects:
			if not man.ratings.has("Discipline"):
				Gridder.give_calm(man)
	elif sport == Sport.BASKETBALL:
		for man: Man in everybody() + portal + recruits + prospects:
			if not man.ratings.has("Discipline"):
				man.ratings["Discipline"] = Hoops.calm(man, float(absi(hash("%d%s%s" % [man.id, man.first, man.last])) % 1000) / 1000.0)
	Coaches.mend(self)
	Farm.open(self)
	if college:
		_tiers()
		if trail == null and phase in ["season", "playoffs", "awards"] and not recruits.is_empty():
			# Saved before recruiting was made anew. Who had said yes stays with his word.
			portal.clear()
			open_trail()
			for man in recruits:
				if man.promised:
					trail.commit(race_of(man), man.promised.id)
	if sport != Sport.FOOTBALL:
		return
	for club in clubs:
		if Playbook.book(club.book).is_empty():
			club.book = Playbook.first(club.id, college)
	_unit_norm.clear()


## Who grows fast: about half are Normal, three in ten Impact, one in seven Star and one in twenty Elite.
func _tiers() -> void:
	var here: Array = []
	for club in clubs:
		here.append_array(club.men)
	for men: Array in [here, recruits]:
		var new := men.filter(func(man: Man) -> bool: return man.tier < 0)
		var worth := {}
		for man: Man in new:
			worth[man] = man.ceiling + rng.randfn(0, 5)
		new.sort_custom(func(a: Man, b: Man) -> bool: return worth[a] > worth[b])
		var luck := rng.randf_range(0.85, 1.15)
		for i in new.size():
			var man: Man = new[i]
			var share := (i + 0.5) / new.size() / luck
			man.tier = 3 if share < 0.05 else (2 if share < 0.19 else (1 if share < 0.48 else 0))
			if men == recruits:
				var truth := man.badge if man.badge != "" else man.truth()
				if truth == "gem":
					man.tier = maxi(man.tier, 1)
				elif truth == "bust":
					man.tier = mini(man.tier, 1)


## Every pro club can pay for the team it has, with some room.
func _budgets() -> void:
	if college:
		return
	if sport != Sport.BASEBALL:
		var mean := 0.0
		for club in clubs:
			mean += club.payroll() / clubs.size()
		for club in clubs:
			club.budget = roundi(mean * 1.12)
			var over := club.payroll() / (club.budget * 0.97)
			if over > 1.0:
				for man in club.men:
					man.pay = maxf(0.8, snappedf(man.pay / over, 0.1))
	else:
		for club in clubs:
			club.budget = clampi(club.budget, roundi(club.payroll() * 1.06), roundi(club.payroll() * 1.28))


func _people() -> void:
	for club in clubs:
		for place: String in Sport.PLACES[sport]:
			var many: int = Sport.PLACES[sport][place][1 if college else 0]
			for depth in many:
				# Starters are clearly better than the men behind them.
				var starts := _starters(place)
				var middle := (club.level * 0.42 + 47.0) - maxf(depth - starts + 1, 0) * (4.0 if college else 4.6) - depth * 0.8
				club.men.append(_man(place, clampf(rng.randfn(middle, 4.4 if sport != Sport.BASKETBALL else (5.6 if depth == 0 else 4.0)), 45, 99), club))
		_shirts(club)
		_rate(club)
	if sport == Sport.BASEBALL and not college:
		for club in clubs:
			for level: Array in [[66, 25], [61, 22], [56, 20], [50, 18]]:
				for place: String in ["SP", "SP", "SP", "RP", "RP", "C", "1B", "2B", "3B", "SS", "LF", "CF", "RF"]:
					var man := _man(place, clampf(rng.randfn(level[0], 4.0), 40, 76), club)
					man.age = level[1] + rng.randi_range(-1, 2)
					man.ceiling = clampf(maxf(man.overall + 1, rng.randfn(72, 7)), 45, 97)
					man.pay = 0.8 if level[0] == 66 else 0.1
					man.years = 6
					club.pool.append(man)


func _starters(place: String) -> int:
	if sport == Sport.BASEBALL:
		return {"SP": 2, "RP": 3}.get(place, 1)
	return {"WR": 3, "DT": 2, "CB": 3, "MLB": 1, "HB": 1}.get(place, 1)


func _man(place: String, level: float, club: Club) -> Man:
	var man := Man.new()
	man.id = next_id
	next_id += 1
	var size: Array = Sport.PLACES[sport][place]
	man.place = place
	man.club = club
	while man.first == "" or (_names["never"] as Array).has(man.full()):
		man.first = _pick(own_names.get("first", _names["first"]))
		man.last = _pick(own_names.get("last", _names["last"]))
	man.town = _pick(own_names.get("towns", _names["towns"]))
	man.state = _state()
	man.face = rng.randi_range(0, FACES - 1)
	man.height = size[2] + roundi(rng.randfn(0, 1.4))
	man.weight = size[3] + roundi(rng.randfn(0, size[4])) - (8 if college else 0)
	man.hand = "L" if rng.randf() < (0.28 if place in ["SP", "RP", "1B"] else 0.05) else "R"
	man.bats = "S" if rng.randf() < 0.12 else ("L" if rng.randf() < 0.36 else "R")
	man.year = rng.randi_range(0, 3)
	man.redshirt = rng.randf() < 0.22
	man.age = 18 + man.year + int(man.redshirt) if college else clampi(roundi(rng.randfn(27.0, 3.7)), 21, 39)
	_ratings(man, level)
	var room := maxf(0, 28 - man.age) * 1.6 if not college else (3 - man.year) * 3.4
	man.ceiling = clampf(man.overall + room * rng.randf_range(0.1, 1.3), man.overall, 99)
	man.doubt = rng.randfn(0, 7)
	man.scouted = 60
	man.years = rng.randi_range(1, 5)
	man.mood = clampi(roundi(rng.randfn(72, 14)), 15, 99)
	man.pay = _worth(man)
	if sport == Sport.BASEBALL:
		BatStance.settle(man)
		GloveStyle.settle(man)
		PitchStyle.settle(man)
	return man


func _ratings(man: Man, level: float) -> void:
	if sport == Sport.BASKETBALL:
		Hoops.ratings(self, man, level)
		return
	if sport == Sport.BASEBALL:
		Ballplayer.ratings(self, man, level)
		return
	Gridder.ratings(self, man, level)


## His overall from his ratings. The head of a player counts most.
func judge(man: Man) -> void:
	if sport == Sport.BASKETBALL:
		Hoops.judge(man)
		return
	if sport == Sport.BASEBALL:
		Ballplayer.judge(man)
		return
	Gridder.judge(man)


func _worth(man: Man) -> float:
	if college:
		return maxf(0.0, snappedf(pow(maxf(man.overall - 62, 0) / 30.0, 2.2) * (1500.0 if man.place == "QB" else 700.0) * rng.randf_range(0.6, 1.3), 5.0))
	var top: float = {Sport.BASEBALL: 38.0, Sport.BASKETBALL: 62.0}.get(sport, 52.0 if man.place == "QB" else 27.0)
	if man.place in ["RP", "K", "P", "FB"]:
		top *= 0.45
	return maxf(0.8, snappedf(pow(clampf((man.overall - 58) / 38.0, 0, 1), 2.4) * top * prices * rng.randf_range(0.7, 1.2), 0.1))


func _pick(from: Array) -> String:
	return from[rng.randi_range(0, from.size() - 1)]


func _state() -> String:
	var all: Dictionary = _names["states"]
	var sum := 0.0
	for id: String in all:
		sum += float(all[id]["players"])
	var spot := rng.randf() * sum
	for id: String in all:
		spot -= float(all[id]["players"])
		if spot <= 0.0:
			return id
	return "TX"


## Shirt numbers by the usual habits of each position.
func _shirts(club: Club) -> void:
	var used := {}
	for man in club.men:
		var span := Vector2i(1, 65) if sport == Sport.BASEBALL else Vector2i(0, 55)
		if sport == Sport.FOOTBALL:
			span = {"QB": Vector2i(1, 19), "K": Vector2i(1, 19), "P": Vector2i(1, 19), "HB": Vector2i(20, 39), "FB": Vector2i(30, 49), "WR": Vector2i(10, 19), "TE": Vector2i(80, 89), "CB": Vector2i(20, 39), "FS": Vector2i(20, 39), "SS": Vector2i(20, 49), "LOLB": Vector2i(40, 59), "MLB": Vector2i(40, 59), "ROLB": Vector2i(40, 59), "LE": Vector2i(90, 99), "RE": Vector2i(90, 99), "DT": Vector2i(90, 99)}.get(man.place, Vector2i(60, 79))
		for attempt in 90:
			if attempt > 30:
				span = Vector2i(0, 99)
			man.number = rng.randi_range(span.x, span.y)
			if college and attempt < 60 and used.has(man.number):
				continue
			if not used.has(man.number):
				break
		used[man.number] = true


func _rate(club: Club) -> void:
	if sport == Sport.BASKETBALL:
		Hoops.rate(club)
		return
	var one := 0.0
	var two := 0.0
	var parts := Vector2.ZERO
	for place: String in Sport.PLACES[sport]:
		var men := club.at(place)
		for i in mini(_starters(place), men.size()):
			var first := place in Sport.OFFENSE if sport == Sport.FOOTBALL else not place in ["SP", "RP"]
			if place in ["K", "P", "FB"]:
				continue
			var counts := 3.0 if place == "QB" else 1.0
			if first:
				one += men[i].overall * counts
				parts.x += counts
			else:
				two += men[i].overall * counts
				parts.y += counts
	club.offense = roundi(one / parts.x)
	club.defense = roundi(two / parts.y)
	club.overall = roundi((one / parts.x + two / parts.y) / 2.0)


# The season

## Makes the schedule for this year.
func plan_season() -> void:
	opening = int(Time.get_unix_time_from_datetime_string({"baseball_pro": "%d-03-25", "baseball_college": "%d-02-12", "football_pro": "%d-09-04", "football_college": "%d-08-28", "basketball_pro": "%d-10-19"}[edition()] % year)) / 86400
	# Always the same day of the week.
	var wanted: int = {"baseball_pro": 5, "baseball_college": 5, "football_pro": 4, "football_college": 4, "basketball_pro": 2}[edition()]
	while int(date_of(0)["weekday"]) != wanted:
		opening += 1
	games.clear()
	if college:
		Campus.schedule(self)
	else:
		match sport:
			Sport.FOOTBALL: Calendar.football(self)
			Sport.BASEBALL: Calendar.baseball(self)
			Sport.BASKETBALL: Calendar.basketball(self)
	games.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["day"] < b["day"])


func _add(home: Club, away: Club, day: int, series := 1) -> void:
	for i in series:
		games.append({"day": day + i, "home": home, "away": away, "home_score": 0, "away_score": 0, "played": false, "series": i})


func _key(a: Club, b: Club) -> String:
	return a.id + b.id if a.id < b.id else b.id + a.id


## Plays one game out. The user's games keep a box score.
func play(game: Dictionary, counts := true) -> void:
	var opened := live if is_same(live.get("game"), game) else open_play(game, counts)
	live = {}
	if not opened.has("watched"):
		if sport == Sport.BASEBALL:
			BallSim.play(self, game, opened["close"])
		elif sport == Sport.BASKETBALL:
			HoopSim.play(self, game, opened["close"])
		else:
			GridSim.play(self, game, opened["close"])
	_close_play(game, counts, opened)


## A game somebody has watched, which play() then doesn't sim again.
var live := {}


## What has to be known from before a game: { game, close, before, kept }.
func open_play(game: Dictionary, counts := true) -> Dictionary:
	var home: Club = game["home"]
	var away: Club = game["away"]
	var close := home == user or away == user
	var before := {}
	if close:
		for man: Man in home.men + away.men:
			before[man] = man.raw.duplicate()
	# Playoff numbers don't go into the season's, but the title games are kept for the award.
	var kept := {}
	if not counts:
		for man: Man in home.men + away.men:
			kept[man] = man.raw.duplicate()
	return {"game": game, "close": close, "before": before, "kept": kept}


## The game goes into the books.
func _close_play(game: Dictionary, counts: bool, opened: Dictionary) -> void:
	var home: Club = game["home"]
	var away: Club = game["away"]
	var before: Dictionary = opened["before"]
	var kept: Dictionary = opened["kept"]
	game["played"] = true
	if opened["close"]:
		var lines := {}
		for man: Man in before:
			var did := {}
			for what: String in man.raw:
				var more := int(man.raw[what]) - int(before[man].get(what, 0))
				if more != 0 and what != "long":
					did[what] = more
			if not did.is_empty():
				lines[man] = did
		game["box"]["men"] = lines
		last_game = game
	if not counts:
		for man: Man in kept:
			if game.has("did"):
				var sums: Dictionary = game["did"].get_or_add(man, {})
				for what: String in man.raw:
					sums[what] = int(sums.get(what, 0)) + int(man.raw[what]) - int(kept[man].get(what, 0))
			man.raw = kept[man]
		return
	var home_wins: bool = game["home_score"] > game["away_score"]
	for side: Array in [[home, home_wins, "home_score", "away_score"], [away, not home_wins, "away_score", "home_score"]]:
		var club: Club = side[0]
		club.results.append(side[1])
		club.scored += int(game[side[2]])
		club.allowed += int(game[side[3]])
		if side[1]:
			club.won += 1
			club.group_won += int(home.group == away.group and not game.has("title"))
		else:
			club.lost += 1
			club.group_lost += int(home.group == away.group and not game.has("title"))


## How many games the user's club has played, playoffs too.
func user_played() -> int:
	var many := user.results.size()
	if sport == Sport.BASKETBALL:
		for i in cursor:
			many += int(games[i].has("friendly") and user in [games[i]["home"], games[i]["away"]])
	for ties: Array in bracket + [bowls]:
		for tie: Dictionary in ties:
			if user in [tie["a"], tie["b"]]:
				many += (tie["games"] as Array).size()
	return many


## The user's club still has a game to play this season.
func alive_now() -> bool:
	return phase == "season" and not next_game(user).is_empty() or phase == "playoffs" and alive(user)


## Still has games to play in the playoffs.
func alive(club: Club) -> bool:
	if phase != "playoffs":
		return false
	for bowl: Dictionary in bowls:
		if bowl["winner"] == null and club in [bowl["a"], bowl["b"]]:
			return true
	# Who has won his series waits for the others to finish theirs.
	for tie: Dictionary in bracket[-1]:
		if club in [tie["a"], tie["b"]] and (tie["winner"] == null or tie["winner"] == club):
			return true
	# Resting in the first round.
	return bracket.size() == 1 and club in seeding and not (bracket[0] as Array).any(func(tie: Dictionary) -> bool: return club in [tie["a"], tie["b"]])


## Something about a team may have changed since the last game.
func changed() -> void:
	_units.clear()


## A shirt number nobody has.
func free_number(club: Club, man: Man) -> int:
	var used := {}
	for other in club.men:
		if other != man:
			used[other.number] = true
	if man.number > 0 and not used.has(man.number):
		return man.number
	for attempt in 80:
		var number := rng.randi_range(1, {Sport.BASEBALL: 60, Sport.BASKETBALL: 55}.get(sport, 99))
		if not used.has(number):
			return number
	return rng.randi_range(1, 99)


func by_id(club_id: String) -> Club:
	for club in clubs:
		if club.id == club_id:
			return club
	return null


func rank_clubs() -> void:
	for club in clubs:
		club.rank = 0
	var order := Season.by_power(self)
	for number in Campus.many_series(self):
		var own := order.filter(func(club: Club) -> bool: return Campus.series_of(self, club) == number)
		for i in mini(25 if number == 0 else 10, own.size()):
			own[i].rank = i + 1


func power(club: Club) -> float:
	return club.overall + club.share() * (26.0 if sport == Sport.BASEBALL else 34.0) + (club.scored - club.allowed) / maxf(club.results.size(), 1.0) * 0.4


func ranked(number := 0) -> Array[Club]:
	var order: Array[Club] = clubs.filter(func(club: Club) -> bool: return club.rank > 0 and Campus.series_of(self, club) == number)
	order.sort_custom(func(a: Club, b: Club) -> bool: return a.rank < b.rank)
	return order


func table(group: int, division := "") -> Array[Club]:
	var own: Array[Club] = clubs.filter(func(club: Club) -> bool: return (group < 0 or club.group == group) and (division == "" or club.division == division))
	own.sort_custom(func(a: Club, b: Club) -> bool:
		var one := a.share() if not college else a.group_won / maxf(a.group_won + a.group_lost, 1.0)
		var two := b.share() if not college else b.group_won / maxf(b.group_won + b.group_lost, 1.0)
		if absf(one - two) > 0.0001:
			return one > two
		if college and absf(a.share() - b.share()) > 0.0001:
			return a.share() > b.share()
		return a.scored - a.allowed > b.scored - b.allowed)
	return own


func divisions(group := 0) -> Array[String]:
	if college:
		return [""]
	var names: Array[String] = []
	match sport:
		Sport.BASEBALL: names.assign(["East", "Central", "West"])
		Sport.BASKETBALL: names.assign(["Atlantic", "Central", "Southeast"] if group == 0 else ["Northwest", "Pacific", "Southwest"])
		_: names.assign(["East", "North", "South", "West"])
	return names


func place_text(club: Club) -> String:
	if sport == Sport.BASKETBALL:
		return "%s in the %s" % [ordinal(table(club.group).find(club) + 1), groups[club.group]]
	var spot := table(club.group, club.division).find(club) + 1
	return "%s in the %s" % [ordinal(spot), groups[club.group].trim_prefix("The ") if college else "%s %s" % [groups[club.group], club.division]]


static func ordinal(value: int) -> String:
	if value % 100 in [11, 12, 13]:
		return "%dth" % value
	return "%d%s" % [value, {1: "st", 2: "nd", 3: "rd"}.get(value % 10, "th")]


func club_games(club: Club) -> Array[Dictionary]:
	return games.filter(func(game: Dictionary) -> bool: return game["home"] == club or game["away"] == club)


func next_game(club: Club) -> Dictionary:
	for game in games:
		if not game["played"] and (game["home"] == club or game["away"] == club):
			return game
	return {}


func date_of(day: int) -> Dictionary:
	return Time.get_date_dict_from_unix_time((opening + day) * 86400)


func date_text(day: int, long := false) -> String:
	var date := date_of(day)
	if long:
		return "%s, %s %d, %d" % [{"Sun": "Sunday", "Mon": "Monday", "Tue": "Tuesday", "Wed": "Wednesday", "Thu": "Thursday", "Fri": "Friday", "Sat": "Saturday"}[DAYS[date["weekday"]]], MONTHS[date["month"] - 1], date["day"], date["year"]]
	return "%s, %s %d" % [DAYS[date["weekday"]], MONTHS[date["month"] - 1].left(3), date["day"]]


# People who don't play for anybody yet

func _outsiders() -> void:
	var places: Array = (Sport.PLACES[sport] as Dictionary).keys()
	if not college:
		for i in 60:
			var man := _man(places[rng.randi_range(0, places.size() - 1)], clampf(rng.randfn(66, 6), 52, 84), null)
			man.age = maxi(man.age, 26)
			man.note = _pick(["Wants to win now", "Wants the most money", "Wants to start", "Wants to stay near home", "Wants a long contract"])
			free_agents.append(man)
		sort_market()
	else:
		for club in clubs:
			club.budget = roundi(club.payroll() * 1.18 + 200)
	new_class()


func sort_market() -> void:
	free_agents.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	for i in free_agents.size():
		free_agents[i].rank = i + 1


## How many are ahead of him at his position.
func trail_depth(man: Man) -> int:
	return man.club.at(man.place).filter(func(other: Man) -> bool: return other.overall > man.overall).size()


## The next draft class, or the next recruits and the players who want to leave their school.
func new_class() -> void:
	var places: Array = (Sport.PLACES[sport] as Dictionary).keys()
	prospects.clear()
	recruits.clear()
	portal.clear()
	if Farm.on(self):
		more_prospects(0)
		return
	if not college:
		var many: int = {Sport.FOOTBALL: 230, Sport.BASKETBALL: 90}.get(sport, 160)
		for i in many:
			var hoops := sport == Sport.BASKETBALL
			var man := _man(places[rng.randi_range(0, places.size() - (3 if sport == Sport.FOOTBALL and i > 6 else 1))], clampf(rng.randfn(71 - i * 0.15, 4), 45, 84) if hoops else clampf(rng.randfn(66 - i * 0.075, 4), 42, 82) if sport == Sport.FOOTBALL else clampf(rng.randfn(58 - i * 0.05, 4), 40, 74), null)
			man.year = rng.randi_range(1, 3)
			man.age = 19 + man.year
			man.ceiling = clampf(maxf(man.overall + 2, rng.randfn(88 - i * 0.26 if hoops else 84 - i * 0.10, 6.5)), 45, 99)
			man.doubt = rng.randfn(0, 9)
			man.scouted = clampi(roundi(rng.randfn(26, 12)), 5, 55) + clampi(roundi(Coaches.gives(user, "looks")), 0, 40)
			man.school = _school()
			word_on(man)
			prospects.append(man)
		rank_class()
		return
	var many := roundi(clubs.size() * (10.0 if sport == Sport.FOOTBALL else 5.5))
	for i in many:
		recruits.append(_recruit(places, i, i * (600.0 if sport == Sport.FOOTBALL else 330.0) / many))
	_tiers()
	signed.clear()
	wire.clear()
	open_trail()


## Baseball's draft class from the man with this number on: from colleges, and every third from a high school.
func more_prospects(from: int) -> void:
	var places: Array = (Sport.PLACES[sport] as Dictionary).keys()
	for i in range(from, 660):
		var late := maxf(i - 160, 0)
		var early := minf(i, 160)
		var man := _man(places[rng.randi_range(0, places.size() - 1)], clampf(rng.randfn(58 - early * 0.05 - late * 0.012, 4), 38, 74), null)
		man.year = rng.randi_range(1, 3)
		man.age = 19 + man.year
		man.ceiling = clampf(maxf(man.overall + 2, rng.randfn(83 - early * 0.115 - late * 0.030, 6.5 if i < 160 else 5.5)), 45, 99)
		man.doubt = rng.randfn(0, 9)
		man.scouted = clampi(roundi(rng.randfn(26, 12)), 5, 55) + clampi(roundi(Coaches.gives(user, "looks")), 0, 40)
		man.school = _school()
		if i % 3 == 2:
			# Straight from high school: further away, and harder to judge.
			man.school = man.town + " High"
			man.age = 18
			man.year = 0
			for name: String in man.ratings:
				if name == "Discipline":
					continue
				man.ratings[name] = maxi(int(man.ratings[name]) - rng.randi_range(4, 10), 25)
			judge(man)
			man.ceiling = minf(man.ceiling + 1.5, 99)
			man.doubt *= 1.3
		word_on(man)
		prospects.append(man)
	rank_class()


## Every recruit gets his race.
func open_trail() -> void:
	if trail == null:
		trail = RecruitDesk.make(self)
	var desk: RecruitDesk = trail.host
	desk.meet()
	trail.open(desk.races_of(recruits, trail))


## After signing day: who wants to leave. Those who sit, those who are unhappy, and those who were lied to.
func find_leavers(wronged: Array) -> void:
	leavers.clear()
	leavers_year = year
	talks_left = TALKS.get(sport, 3)
	said_no.clear()
	var new := {}
	for row: Array in signed:
		new[row[0]] = true
	for club in clubs:
		var here: Array[Man] = []
		for man in club.men:
			if new.has(man):
				continue
			var sits := trail_depth(man) >= _starters(man.place)
			if rng.randf() < leave_chance(man, man.id in wronged):
				man.note = "You broke your word" if man.id in wronged else ("Wants to play more" if sits and rng.randf() < 0.75 else _pick(["Coach left", "Wants a bigger stage", "Closer to home", "More sponsor money"]))
				here.append(man)
		if transfer_most > 0 and here.size() > transfer_most:
			# Who was lied to goes first, and luck picks the others.
			var order := {}
			for man in here:
				order[man] = rng.randf() - float(man.id in wronged)
			here.sort_custom(func(a: Man, b: Man) -> bool: return order[a] < order[b])
			here.resize(transfer_most)
		leavers.append_array(here)


## How likely somebody is to leave his school this summer.
func leave_chance(man: Man, wronged := false) -> float:
	var sits := trail_depth(man) >= _starters(man.place)
	var chance := (0.008 + (0.05 if sits and man.year >= 1 and man.overall > man.club.overall - 9 else 0.0) + maxf(52.0 - man.mood, 0.0) * 0.004) * clampf(1.0 - Coaches.gives(man.club, "mood"), 0.3, 1.5)
	return minf((0.6 if wronged else chance) * transfers, 0.9)


## The user's own players who want to leave, the best first.
func unhappy() -> Array[Man]:
	var mine := leavers.filter(func(man: Man) -> bool: return man.club == user)
	mine.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	return mine


## How likely a talk changes his mind. Happy players listen, and so do those who would start now that others have left.
## Nobody trusts a coach who broke his word.
func would_stay(man: Man) -> float:
	var plays := trail_depth(man) < _starters(man.place)
	var chance := 0.42 + clampf((man.mood - 60) * 0.008, -0.2, 0.2) + Coaches.gives(man.club, "mood")
	if man.note == "You broke your word":
		chance -= 0.3
	elif man.note == "Wants to play more":
		chance += 0.25 if plays else -0.12
	else:
		chance += 0.08 if plays else 0.0
	return clampf(chance, 0.08, 0.9)


## The user talks to one of them. Returns what came of it.
func talk(man: Man) -> String:
	if phase != "signing" or not man in leavers:
		return "%s isn't thinking about leaving." % man.full()
	if man.id in said_no:
		return "%s has already given you his answer." % man.full()
	if talks_left <= 0:
		return "You have no time for more talks."
	talks_left -= 1
	if rng.randf() < would_stay(man):
		leavers.erase(man)
		man.note = ""
		man.mood = maxi(man.mood, 66)
		tell("%s changes his mind and stays." % man.full())
		return "%s is staying!" % man.full()
	said_no.append(man.id)
	return "%s has made up his mind. He is leaving." % man.full()


## The portal takes everybody who still wants to leave.
func open_portal(wronged: Array) -> void:
	if leavers_year != year:
		find_leavers(wronged)
	portal.assign(leavers.filter(func(man: Man) -> bool: return man.club != null and man in man.club.men))
	leavers.clear()
	talks_left = 0
	var quiet := func(man: Man) -> float: return 12.0 if man.place in RecruitDesk.QUIET else 0.0
	portal.sort_custom(func(a: Man, b: Man) -> bool: return _hype(a) - quiet.call(a) > _hype(b) - quiet.call(b))
	for i in portal.size():
		var man := portal[i]
		man.rank = i + 1
		man.stars = 5 if man.overall - quiet.call(man) >= 84 else (4 if man.overall - quiet.call(man) >= 76 else 3)
		man.scouted = maxi(man.scouted, 70)
	var desk: RecruitDesk = trail.host
	desk.meet()
	trail.reopen(desk.races_of(portal, trail), desk.visits() / 3)
	desk.forget()


## His race, or null for somebody nobody recruits.
func race_of(man: Man) -> BseRace:
	return trail.race(man.id) if trail else null


## Ranked by what everybody believes, not by the truth.
func rank_class() -> void:
	prospects.sort_custom(func(a: Man, b: Man) -> bool: return _hype(a) > _hype(b))
	for i in prospects.size():
		prospects[i].rank = i + 1


## What the scouts say about him.
func word_on(man: Man) -> void:
	if sport == Sport.BASKETBALL:
		man.note = _pick(["The ball goes in when he shoots it", "Sees the pass before it's there", "Guards three positions and enjoys it", "Lives above the rim", "Knows every coverage by name", "Long arms, quick feet", "Raw, but the tools are real"])
		return
	if sport == Sport.BASEBALL:
		man.note = _pick(["Late life on everything he throws", "Throws strikes when he's behind", "The fastball gets there in a hurry", "Hitters guess, and guess wrong", "Raw, but the tools are real"] if Ballplayer.pitches(man.place) else ["Bat speed jumps off the tape", "Loud contact to every field", "Makes pitchers work for every out", "Never takes a bad route", "Raw, but the tools are real"])
		return
	man.note = _pick(["Plays faster than his forty time", "First one in the film room", "Bends the edge like it's drawn for him", "Hands you can trust on third down", "Raw, but the tools are real"])


## A college for somebody the pros look at. Famous schools have more of them.
func _school() -> String:
	if _schools.is_empty():
		_schools = JSON.parse_string(FileAccess.get_file_as_string("res://data/clubs.json"))["baseball_college" if sport == Sport.BASEBALL else "football_college"]["clubs"]
	var best := {}
	for i in 3:
		var one: Dictionary = _schools[rng.randi_range(0, _schools.size() - 1)]
		if best.is_empty() or one["level"] > best["level"]:
			best = one
	return best["city"]


func _hype(man: Man) -> float:
	return man.overall * 0.55 + man.ceiling * 0.45 + man.doubt * 0.6


## i is his place among all of them, spot the same on a list of ordinary length.
func _recruit(places: Array, i: int, spot: float) -> Man:
	var level := clampf(rng.randfn(78.0 - spot * 0.034, 3.4), 48, 86)
	var place: String = places[rng.randi_range(0, places.size() - 1)]
	# Nobody makes headlines as a kicker or a fullback.
	while spot < 130 and place in RecruitDesk.QUIET:
		place = places[rng.randi_range(0, places.size() - 1)]
	var man := _man(place, level, null)
	man.year = 0
	man.age = 17
	man.rank = i + 1
	man.stars = 5 if i < 32 else (4 if spot < 130 else (3 if spot < 380 else 2))
	man.ceiling = clampf(maxf(man.overall + 3, rng.randfn(94 - spot * 0.036, 6.5)), 50, 99)
	man.doubt = rng.randfn(0, 9)
	# Everybody starts unknown: the user finds out what he wants to know.
	man.scouted = 0
	return man


## Where the user's school stands with him: 1 is first, 0 is not on his list.
func standing_with(man: Man) -> int:
	var race := race_of(man)
	return trail.leaders(race, 99).find(user.id) + 1 if race else 0


## The leaders of a stat among everybody at some positions.
func leaders(stat: String, places: Array, many := 10, low_is_good := false) -> Array[Man]:
	# Every man's numbers are worked out once: [number, man]
	var found: Array = []
	for club in Campus.mates(self):
		for man in club.men:
			if not man.place in places:
				continue
			# The two lists asked for most need no more than one count, and most pitchers have too few innings.
			var plain: String = "hr" if stat == "HR" else ({"QB": "yds", "HB": "ryds"}.get(man.place, "") if stat == "YDS" else "")
			if plain != "" and not low_is_good:
				if int(man.raw.get(plain, 0)) > 0:
					found.append([float(man.raw[plain]), man])
				continue
			if low_is_good and int(man.raw.get("outs", 0)) < club.results.size() * 2.4:
				continue
			if stat == "ERA" and low_is_good:
				if int(man.raw.get("outs", 0)) > 0:
					found.append([snappedf(int(man.raw.get("er", 0)) * 27.0 / int(man.raw["outs"]), 0.01), man])
				continue
			var numbers := man.stats
			if numbers.has(stat):
				if sport == Sport.BASKETBALL and not _counts(man, stat, club.results.size()):
					continue
				if stat in ["AVG", "OPS"] and int(man.raw.get("pa", 0)) < club.results.size() * 2.8 or stat == "RTG" and int(man.raw.get("att", 0)) < club.results.size() * 12:
					continue
				if not low_is_good and float(numbers[stat]) <= 0:
					continue
				found.append([float(numbers[stat]), man])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if low_is_good else a[0] > b[0])
	var men: Array[Man] = []
	for row: Array in found.slice(0, many):
		men.append(row[1])
	return men


## Basketball: whether he has played and shot enough to lead the league in something.
func _counts(man: Man, stat: String, many: int) -> bool:
	var least: Array = {"FG%": ["fgm", 3.6], "3P%": ["tpm", 1.0], "FT%": ["ftm", 1.5]}.get(stat, ["g", 0.6])
	return int(man.raw.get(least[0], 0)) >= many * least[1]


# What an ordinary player and an ordinary team are

## How far a rating is from an ordinary starter's, in spreads. 0 is ordinary, 2 is among the best.
func z(man: Man, name: String) -> float:
	var norm: Array = norms.get(name, [70.0, 9.0])
	return clampf((float(man.ratings.get(name, 45)) - norm[0]) / norm[1], -3.5, 3.5)


func unit_z(club: Club) -> Dictionary:
	if _unit_norm.is_empty():
		measure(false)
	if not _units.has(club):
		var mine := GridSim.units(club)
		for name: String in mine:
			mine[name] = clampf((mine[name] - _unit_norm[name][0]) / _unit_norm[name][1], -3.0, 3.0)
		_units[club] = mine
	return _units[club]


## Works out what is ordinary. Before every season, and after every week for the units.
func measure(all := true) -> void:
	_units.clear()
	for club in clubs:
		_rate(club)
	if sport != Sport.FOOTBALL:
		if not all:
			return
		var seen := {}
		for club in clubs:
			var who: Array = []
			if sport == Sport.BASEBALL:
				who = club.lineup().map(func(row: Array) -> Man: return row[0])
				who.append_array(club.fit("SP"))
				who.append_array(club.fit("RP").slice(0, 5))
			else:
				# Starters count twice, they play twice as much.
				for place in Hoops.PLACES:
					who.append_array(club.at(place).slice(0, 2) + club.at(place).slice(0, 1))
			for man: Man in who:
				for name: String in man.ratings:
					# A reliever is never asked for stamina, or a designated hitter for his glove.
					if man.place == "RP" and name == "Stamina" or man.place == "DH" and Ballplayer.FIELD.has(name):
						continue
					if not seen.has(name):
						seen[name] = []
					seen[name].append(float(man.ratings[name]))
		for name: String in seen:
			norms[name] = _spread(seen[name], 5.0)
	elif all or _unit_norm.is_empty():
		var seen := {}
		for club in clubs:
			var mine := GridSim.units(club)
			for name: String in mine:
				if not seen.has(name):
					seen[name] = []
				seen[name].append(mine[name])
		for name: String in seen:
			_unit_norm[name] = _spread(seen[name], 2.0)


static func _spread(values: Array, least: float) -> Array:
	var mean: float = values.reduce(func(sum: float, value: float) -> float: return sum + value, 0.0) / values.size()
	var wide := sqrt(values.reduce(func(sum: float, value: float) -> float: return sum + (value - mean) * (value - mean), 0.0) / values.size())
	return [mean, maxf(wide, least)]


func tell(words: String) -> void:
	news.push_front([today, words])
	if news.size() > 60:
		news.pop_back()


func everybody() -> Array[Man]:
	var all: Array[Man] = []
	for club in clubs:
		all.append_array(club.men)
		all.append_array(club.pool)
	all.append_array(free_agents)
	all.append_array(prospects)
	all.append_array(recruits)
	all.append_array(abroad)
	for row: Array in waivers:
		all.append(row[0])
	return all
