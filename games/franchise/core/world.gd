class_name World
extends RefCounted
## One made-up league in the middle of its season. Everything comes from the seed, so the same league always looks the same.
## Games are played by BallSim and GridSim, the calendar and the summer are in Season.

const FACES := 26
const MONTHS: Array[String] = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const DAYS: Array[String] = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

var sport := ""
var college := false
var title := ""
var short := ""
var groups: Array[String] = []
var slogans: Array[String] = []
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
var rng := RandomNumberGenerator.new()
var luck := 0
var year := 2027
## season, playoffs, awards, contracts, draft, market, signing.
var phase := "season"
## The user's choices for football games, see Football.plan().
var plan: Array = [1, 1, 1, 1, 1, 1]
## What happened: [day, words], newest first.
var news: Array = []
## Seasons gone by: { year, champion, record, finish, best }.
var history: Array = []
## The user's last game, with its box score.
var last_game := {}
## The playoff tree: rounds of { a, b, seed_a, seed_b, won_a, won_b, winner }.
var bracket: Array = []
var bowls: Array = []
var next_id := 1
## Draft: whose turn it is, counted from 0, and the order of clubs.
var pick := 0
var order: Array[Club] = []
var picked: Array = []
## The first game not played yet.
var cursor := 0
var market_day := 1
## [title, player, club id, his numbers, player id]
var awards: Array = []
## Who is in the playoffs, best first (pro: one half after the other).
var seeding: Array[Club] = []
## How many players have said yes to each school.
var classes := {}
## Signing day: [player, club id, stars, where he comes from].
var signed: Array = []
## Average and spread of every rating among men who play, and of football's units among clubs.
var norms := {}
var _unit_norm := {}
var _units := {}

## The mod this league comes from, or "". Its names stay with the franchise, so it goes on without the mod.
var pack := ""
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
	world.year = 2026 if new_sport == Sport.FOOTBALL else 2027
	world._people()
	var squads: Dictionary = (mod["squads"] as Dictionary).merged(rosters, true)
	var paid: Dictionary = Mods.fill(world, squads) if not squads.is_empty() else {}
	world._budgets()
	if not squads.is_empty():
		Mods.pay(world, paid)
	world._outsiders()
	Season.start(world)
	return world


static func names() -> void:
	if _names.is_empty():
		_names = JSON.parse_string(FileAccess.get_file_as_string("res://data/names.json"))


func edition() -> String:
	return "%s_%s" % [sport, "college" if college else "pro"]


func _read(club_id: String, data: Dictionary) -> void:
	title = data["name"]
	short = data["short"]
	groups.assign(data["groups"])
	slogans.assign(data.get("slogans", []))
	var i := 0
	for one: Dictionary in data["clubs"]:
		var club := Club.new()
		club.id = one["id"]
		club.city = one["city"]
		club.name = one["name"]
		club.group = int(one["group"])
		club.division = one["division"]
		club.state = one.get("state", "")
		club.primary = Color(str(one["primary"]))
		club.secondary = Color(str(one["secondary"]))
		club.level = float(one["level"]) if college else clampf(rng.randfn(74.0, 8.5), 56.0, 92.0)
		if pack != "" and not college and float(one.get("level", 0)) > 0.0:
			club.level = one["level"]
		club.badge = i % 6
		club.budget = roundi(rng.randf_range(120, 260)) if sport == Sport.BASEBALL else 255
		clubs.append(club)
		if club.id == club_id:
			user = club
		i += 1
	if user == null:
		var usual: String = {"baseball_pro": "MAD", "football_pro": "TAM", "baseball_college": "KEL", "football_college": "MOS"}[edition()]
		for club in clubs:
			if club.id == usual:
				user = club
	if user == null:
		user = clubs[0]
	for club in clubs:
		club.sport = sport
		club.pack = pack
		club.home = edition()


## Every pro club can pay for the team it has, with some room.
func _budgets() -> void:
	if college:
		return
	if sport == Sport.FOOTBALL:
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
				club.men.append(_man(place, clampf(rng.randfn(middle, 4.4), 45, 99), club))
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
	return man


func _ratings(man: Man, level: float) -> void:
	for name in Sport.rating_names(sport, man.place):
		var value := clampf(rng.randfn(level, 7.5), 30, 99)
		if name == "Speed" and man.place in ["C", "1B", "DH", "QB", "TE"]:
			value -= rng.randf_range(6, 26)
		man.ratings[name] = roundi(clampf(value, 25, 99))
	judge(man)


## His overall from his ratings. IQ counts more than twice as much as anything else.
func judge(man: Man) -> void:
	var sum := 0.0
	var parts := 0.0
	for name: String in man.ratings:
		var counts := 1.0 if not "IQ" in name else 2.2
		if name == "Speed" and man.place in ["C", "1B", "DH", "QB"]:
			counts = 0.15
		sum += man.ratings[name] * counts
		parts += counts
	man.overall = clampi(roundi(sum / parts), 38, 99)


func _worth(man: Man) -> float:
	if college:
		return maxf(0.0, snappedf(pow(maxf(man.overall - 62, 0) / 30.0, 2.2) * (1500.0 if man.place == "QB" else 700.0) * rng.randf_range(0.6, 1.3), 5.0))
	var top := 38.0 if sport == Sport.BASEBALL else (52.0 if man.place == "QB" else 27.0)
	if man.place in ["RP", "K", "P", "FB"]:
		top *= 0.45
	return maxf(0.8, snappedf(pow(clampf((man.overall - 58) / 38.0, 0, 1), 2.4) * top * rng.randf_range(0.7, 1.2), 0.1))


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
		var span := Vector2i(1, 65)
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
	opening = int(Time.get_unix_time_from_datetime_string({"baseball_pro": "%d-04-02", "baseball_college": "%d-02-12", "football_pro": "%d-09-13", "football_college": "%d-09-05"}[edition()] % year)) / 86400
	# Always the same day of the week.
	var wanted: int = {"baseball_pro": 5, "baseball_college": 5, "football_pro": 0, "football_college": 6}[edition()]
	while int(date_of(0)["weekday"]) != wanted:
		opening += 1
	games.clear()
	if college:
		_college_games()
	else:
		_pro_games()
	games.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["day"] < b["day"])


func _add(home: Club, away: Club, day: int, series := 1) -> void:
	for i in series:
		games.append({"day": day + i, "home": home, "away": away, "home_score": 0, "away_score": 0, "played": false, "series": i})


func _pro_games() -> void:
	var met := {}
	var rounds := 54 if sport == Sport.BASEBALL else 18
	for number in rounds:
		var out: Array[Club] = []
		if sport == Sport.FOOTBALL and number >= 5 and number < 13:
			# One of every division group rests; every club once.
			for i in 4:
				out.append(clubs[(number - 5) + i * 8])
		var pairs: Array = []
		for attempt in 400:
			pairs = _pairs(out, met, number, attempt)
			if not pairs.is_empty():
				break
		for pair: Array in pairs:
			var key := _key(pair[0], pair[1])
			met[key] = int(met.get(key, 0)) + 1
			var turn: bool = (int(met[key]) + hash(key) % 2) % 2 == 0
			var day := number * 7
			if sport == Sport.BASEBALL:
				day = (number / 2) * 7 + (4 if number % 2 else 0)
			_add(pair[0 if turn else 1], pair[1 if turn else 0], day, 3 if sport == Sport.BASEBALL else 1)


func _key(a: Club, b: Club) -> String:
	return a.id + b.id if a.id < b.id else b.id + a.id


func _pairs(out: Array[Club], met: Dictionary, number: int, attempt: int) -> Array:
	var left: Array[Club] = clubs.filter(func(club: Club) -> bool: return not club in out)
	for i in range(left.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept := left[i]
		left[i] = left[j]
		left[j] = kept
	var pairs: Array = []
	var often := number % 3 != 1
	while left.size() > 1:
		var one: Club = left.pop_back()
		var best: Club = null
		var best_score := -1e9
		for other in left:
			var near := one.group == other.group and one.division == other.division
			var times := int(met.get(_key(one, other), 0))
			if sport == Sport.FOOTBALL and times >= (2 if near else 1) and attempt < 380:
				continue
			var score := rng.randf() * 3.0 - times * (1.4 if sport == Sport.BASEBALL else 0.5) + (4.0 if near and often else 0.0) + (1.2 if one.group == other.group else 0.0)
			if score > best_score:
				best_score = score
				best = other
		if best == null:
			return []
		left.erase(best)
		pairs.append([one, best])
	return pairs


func _college_games() -> void:
	var weeks := 14
	for group in groups.size():
		var own: Array[Club] = clubs.filter(func(club: Club) -> bool: return club.group == group)
		# Everybody in the conference meets once: the circle method.
		var order: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
		var when: Array[int] = []
		for number in range(5 if sport == Sport.BASEBALL else 3, weeks):
			when.append(number)
		if sport == Sport.FOOTBALL:
			when.erase(5 + group % 3)
			when.erase(9 + group % 3)
		for number in 9:
			for i in 5:
				var a := own[order[i]]
				var b := own[order[9 - i]]
				var turn := (number + i) % 2 == 0
				_add(a if turn else b, b if turn else a, when[number] * 7, 3 if sport == Sport.BASEBALL else 1)
			order.insert(1, order.pop_back())
	for number in 5 if sport == Sport.BASEBALL else 3:
		_guests(number * 7, 3 if sport == Sport.BASEBALL else 1)
	if sport == Sport.BASEBALL:
		for number in weeks:
			_guests(number * 7 + 4, 1)


## Everybody plays somebody from another conference.
func _guests(day: int, series: int) -> void:
	for attempt in 60:
		var left: Array[Club] = clubs.duplicate()
		var pairs: Array = []
		while left.size() > 0:
			var one: Club = left.pop_at(rng.randi_range(0, left.size() - 1))
			var others: Array[Club] = left.filter(func(club: Club) -> bool: return club.group != one.group)
			if others.is_empty():
				break
			var other: Club = others[rng.randi_range(0, others.size() - 1)]
			left.erase(other)
			pairs.append([one, other])
		if pairs.size() == clubs.size() / 2:
			for pair: Array in pairs:
				_add(pair[0], pair[1], day, series)
			return


## Plays one game out. The user's games keep a box score.
func play(game: Dictionary, counts := true) -> void:
	var home: Club = game["home"]
	var away: Club = game["away"]
	var close := home == user or away == user
	var before := {}
	if close:
		for man: Man in home.men + away.men:
			before[man] = man.raw.duplicate()
	# Playoff numbers don't go into the season's.
	var kept := {}
	if not counts:
		for man: Man in home.men + away.men:
			kept[man] = man.raw.duplicate()
	if sport == Sport.BASEBALL:
		BallSim.play(self, game, close)
	else:
		GridSim.play(self, game, close)
	game["played"] = true
	if close:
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
			club.group_won += int(home.group == away.group)
		else:
			club.lost += 1
			club.group_lost += int(home.group == away.group)


## How many games the user's club has played, playoffs too.
func user_played() -> int:
	var many := user.results.size()
	for ties: Array in bracket + [bowls]:
		for tie: Dictionary in ties:
			if user in [tie["a"], tie["b"]]:
				many += (tie["games"] as Array).size()
	return many


## Still has games to play in the playoffs.
func alive(club: Club) -> bool:
	if phase != "playoffs":
		return false
	for tie: Dictionary in bracket[-1] + bowls:
		if tie["winner"] == null and club in [tie["a"], tie["b"]]:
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
		var number := rng.randi_range(1, 60 if sport == Sport.BASEBALL else 99)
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
	var order: Array[Club] = clubs.duplicate()
	order.sort_custom(func(a: Club, b: Club) -> bool: return power(a) > power(b))
	for i in 25:
		order[i].rank = i + 1


func power(club: Club) -> float:
	return club.overall + club.share() * (26.0 if sport == Sport.BASEBALL else 34.0) + (club.scored - club.allowed) / maxf(club.results.size(), 1.0) * 0.4


func ranked() -> Array[Club]:
	var order: Array[Club] = clubs.filter(func(club: Club) -> bool: return club.rank > 0)
	order.sort_custom(func(a: Club, b: Club) -> bool: return a.rank < b.rank)
	return order


func table(group: int, division := "") -> Array[Club]:
	var own: Array[Club] = clubs.filter(func(club: Club) -> bool: return (group < 0 or club.group == group) and (division == "" or club.division == division))
	own.sort_custom(func(a: Club, b: Club) -> bool:
		var one := a.share() if not college else a.group_won / maxf(a.group_won + a.group_lost, 1.0)
		var two := b.share() if not college else b.group_won / maxf(b.group_won + b.group_lost, 1.0)
		if absf(one - two) > 0.0001:
			return one > two
		return a.scored - a.allowed > b.scored - b.allowed)
	return own


func divisions() -> Array[String]:
	if college:
		return [""]
	var names: Array[String] = []
	names.assign(["East", "Central", "West"] if sport == Sport.BASEBALL else ["East", "North", "South", "West"])
	return names


func place_text(club: Club) -> String:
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
	new_class()


func sort_market() -> void:
	free_agents.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	for i in free_agents.size():
		free_agents[i].rank = i + 1


## The next draft class, or the next recruits and the players who want to leave their school.
func new_class() -> void:
	var places: Array = (Sport.PLACES[sport] as Dictionary).keys()
	prospects.clear()
	recruits.clear()
	portal.clear()
	if not college:
		var many := 230 if sport == Sport.FOOTBALL else 160
		for i in many:
			var man := _man(places[rng.randi_range(0, places.size() - (3 if sport == Sport.FOOTBALL and i > 6 else 1))], clampf(rng.randfn(66 - i * 0.075, 4), 42, 82) if sport == Sport.FOOTBALL else clampf(rng.randfn(58 - i * 0.05, 4), 40, 74), null)
			man.year = rng.randi_range(1, 3)
			man.age = 19 + man.year
			man.ceiling = clampf(maxf(man.overall + 2, rng.randfn(84 - i * 0.10, 6.5)), 45, 99)
			man.doubt = rng.randfn(0, 9)
			man.scouted = clampi(roundi(rng.randfn(26, 12)), 5, 55)
			man.note = _pick(["Bat speed jumps off the tape", "Loud contact to every field", "Late life on everything he throws", "Never takes a bad route", "Raw, but the tools are real"]) if sport == Sport.BASEBALL else _pick(["Plays faster than his forty time", "First one in the film room", "Bends the edge like it's drawn for him", "Hands you can trust on third down", "Raw, but the tools are real"])
			prospects.append(man)
		# Ranked by what everybody believes, not by the truth.
		prospects.sort_custom(func(a: Man, b: Man) -> bool: return _hype(a) > _hype(b))
		for i in prospects.size():
			prospects[i].rank = i + 1
		return
	for i in 600 if sport == Sport.FOOTBALL else 330:
		recruits.append(_recruit(places, i))
	var leaving: Array[Man] = []
	for club in clubs:
		for man in club.men:
			if man.year < 3 and rng.randf() < (0.045 if man.overall < club.overall else 0.014) * (0.6 if club == user else 1.0):
				leaving.append(man)
	for man in leaving:
		man.stars = 5 if man.overall >= 84 else (4 if man.overall >= 76 else 3)
		man.note = _pick(["Wants to play more", "Coach left", "Wants a bigger stage", "Closer to home", "More sponsor money", "Better at his position group"])
		man.scouted = 80
		_suitors(man)
		portal.append(man)
	portal.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	for i in portal.size():
		portal[i].rank = i + 1


func _hype(man: Man) -> float:
	return man.overall * 0.55 + man.ceiling * 0.45 + man.doubt * 0.6


func _recruit(places: Array, i: int) -> Man:
	var level := clampf(rng.randfn(78.0 - i * 0.034, 3.4), 48, 86)
	var man := _man(places[rng.randi_range(0, places.size() - 1)], level, null)
	man.year = 0
	man.age = 17
	man.rank = i + 1
	man.stars = 5 if i < 24 else (4 if i < 130 else (3 if i < 380 else 2))
	man.ceiling = clampf(maxf(man.overall + 3, rng.randfn(94 - i * 0.036, 6.5)), 50, 99)
	man.doubt = rng.randfn(0, 9)
	man.scouted = clampi(roundi(rng.randfn(24, 12)), 0, 55)
	man.note = _pick(["Playing time", "Winning", "Sponsor money", "Coach's reputation", "Campus life", "Academics", "Close to home"])
	_suitors(man)
	return man


## The schools he likes, best first, with how far each is along.
func _suitors(man: Man) -> void:
	var schools: Array[Club] = []
	var mine := rng.randf() < 0.30
	if mine:
		schools.append(user)
	while schools.size() < 6:
		var club := clubs[rng.randi_range(0, clubs.size() - 1)]
		if not club in schools and rng.randf() < club.level / 100.0 and club != man.club:
			schools.append(club)
	for club in schools:
		man.interest.append({"club": club, "share": clampf(rng.randfn(30, 11), 5, 62)})
	man.interest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["share"] > b["share"])


## Where the user's school stands with him: 1 is first, 0 is not on his list.
func standing_with(man: Man) -> int:
	for i in man.interest.size():
		if man.interest[i]["club"] == user:
			return i + 1
	return 0


## The leaders of a stat among everybody at some positions.
func leaders(stat: String, places: Array, many := 10, low_is_good := false) -> Array[Man]:
	var found: Array[Man] = []
	for club in clubs:
		for man in club.men:
			if man.place in places and man.stats.has(stat):
				if low_is_good and int(man.raw.get("outs", 0)) < club.results.size() * 2.4 or stat in ["AVG", "OPS"] and int(man.raw.get("pa", 0)) < club.results.size() * 2.8 or stat == "RTG" and int(man.raw.get("att", 0)) < club.results.size() * 12:
					continue
				if not low_is_good and float(man.stats[stat]) <= 0:
					continue
				found.append(man)
	found.sort_custom(func(a: Man, b: Man) -> bool: return float(a.stats[stat]) < float(b.stats[stat]) if low_is_good else float(a.stats[stat]) > float(b.stats[stat]))
	return found.slice(0, many)


# What an ordinary player and an ordinary team are

## How far a rating is from an ordinary starter's, in spreads. 0 is ordinary, 2 is among the best.
func z(man: Man, name: String) -> float:
	var norm: Array = norms.get(name, [70.0, 9.0])
	return clampf((float(man.ratings.get(name, 45)) - norm[0]) / norm[1], -3.5, 3.5)


func unit_z(club: Club) -> Dictionary:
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
	if sport == Sport.BASEBALL:
		if not all:
			return
		var seen := {}
		for club in clubs:
			var who: Array = club.lineup().map(func(row: Array) -> Man: return row[0])
			who.append_array(club.fit("SP"))
			who.append_array(club.fit("RP").slice(0, 5))
			for man: Man in who:
				for name: String in man.ratings:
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
	return all
