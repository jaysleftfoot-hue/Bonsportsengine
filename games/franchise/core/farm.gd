class_name Farm
extends RefCounted
## The farm clubs of pro baseball: who plays at which level, their games and numbers, and how the young ones learn.
## The paper side of it (40-man list, options, waivers, Rule 5, signings abroad) is in FarmRules.
## Levels: 0 is the big club, 1 Triple-A, 2 Double-A, 3 High-A, 4 Single-A, 5 the complex league, 6 the Dominican league.

const LEVELS: Array[String] = ["Majors", "Triple-A", "Double-A", "High-A", "Single-A", "Rookie", "Dominican"]
const SHORT: Array[String] = ["Majors", "AAA", "AA", "A+", "A", "RK", "DR"]
## The overall of an ordinary player there.
const EXPECT: Array[float] = [77.0, 66.0, 61.0, 56.0, 50.0, 46.0, 42.0]
## How many may be on each team.
const MOST: Array[int] = [26, 28, 28, 30, 30, 35, 35]
## First day of the season, and how many weeks of six games: 150, 138, 132, 132, 60 and 72 games.
const SPAN: Array = [[], [2, 25], [9, 23], [9, 22], [9, 22], [40, 10], [68, 12]]
const NEED := {"SP": 5, "RP": 8, "C": 3, "1B": 2, "2B": 2, "3B": 2, "SS": 2, "LF": 1, "CF": 1, "RF": 1, "DH": 1}
const GAMES := 6
## A team with fewer men than this gets somebody from below.
const LEAST := 25
## How much of a year's learning happens during the season.
const IN_SEASON := 0.5
const COLORS: Array = [["12355b", "f4b41a"], ["7a1f2b", "f3e9d2"], ["0f5c4d", "f2c14e"], ["2b2d42", "ef8354"], ["4a2c6d", "9be564"], ["b23a48", "fcecc9"], ["1b4965", "bee9e8"], ["33312e", "ffb703"], ["14532d", "fde68a"], ["7c3f00", "ffd6a5"], ["0b3954", "ff6663"], ["5f0f40", "fb8b24"], ["264653", "e9c46a"], ["3d0c02", "e0b1cb"], ["003049", "d62828"], ["005f73", "ee9b00"]]

static var _data := {}
static var _teams := {}


static func on(w: World) -> bool:
	return w.sport == Sport.BASEBALL and not w.college


## Leagues, teams and names, with a mod's farms.json on top.
static func data(w: World) -> Dictionary:
	if not _data.has(w.pack):
		var made: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/farm_baseball.json"))
		var path := "" if w.pack == "" or BseMods.is_file(w.pack) else w.pack.path_join("farms.json")
		if path != "" and FileAccess.file_exists(path):
			var own: Variant = BseMods.read_json(path)["data"]
			if own is Dictionary:
				_own(made, own)
		_data[w.pack] = made
	return _data[w.pack]


## A mod may rename leagues and teams. Which league a team plays in stays as it is, so that every league has its teams.
static func _own(made: Dictionary, own: Dictionary) -> void:
	for one: Variant in own.get("leagues", []) if own.get("leagues") is Array else []:
		for league: Dictionary in made["leagues"]:
			if one is Dictionary and one.get("id") == league["id"]:
				league["name"] = str(one.get("name", league["name"])).left(28)
	var clubs: Dictionary = own["clubs"] if own.get("clubs") is Dictionary else {}
	for id: String in clubs:
		var teams: Variant = clubs[id].get("teams") if clubs[id] is Dictionary else null
		if not made["clubs"].has(id) or not teams is Array:
			continue
		for i in mini(4, (teams as Array).size()):
			for key: String in ["city", "state", "name"]:
				if teams[i] is Dictionary and teams[i].has(key):
					made["clubs"][id]["teams"][i][key] = str(teams[i][key]).left(24)


## What the data says about a club. One from a mod with an id of its own gets the teams of the club in its place.
static func _of(w: World, club: Club) -> Dictionary:
	var all: Dictionary = data(w)["clubs"]
	return all[club.id] if all.has(club.id) else all.values()[maxi(w.clubs.find(club), 0) % all.size()]


static func league_of(w: World, club: Club, level: int) -> String:
	if level == 6:
		return "DOM"
	return _of(w, club)["complex"] if level == 5 else _of(w, club)["teams"][level - 1]["league"]


static func league_name(w: World, id: String) -> String:
	for league: Dictionary in data(w)["leagues"]:
		if league["id"] == id:
			return league["name"]
	return id


## A farm team as something with a name, colors and an emblem.
static func team(w: World, club: Club, level: int) -> Club:
	if level <= 0:
		return club
	var key := "%s/%s/%d" % [w.pack, club.id, level]
	if not _teams.has(key):
		var made := Club.new()
		made.sport = w.sport
		made.id = "%s_%s" % [club.id, ["", "AAA", "AA", "HIGHA", "A", "ROOKIE", "DSL"][level]]
		made.pack = w.pack
		made.home = w.edition()
		if level >= 5:
			made.city = club.city if level == 5 else "DSL " + club.city
			made.name = club.name
			made.state = "AZ" if league_of(w, club, 5) == "CAC" else "FL"
			made.primary = club.primary
			made.secondary = club.secondary
			made.badge = club.badge
		else:
			var one: Dictionary = _of(w, club)["teams"][level - 1]
			made.city = one["city"]
			made.name = one["name"]
			made.state = one["state"]
			var spot := absi(hash(made.full()))
			made.primary = Color(COLORS[spot % COLORS.size()][0])
			made.secondary = Color(COLORS[spot % COLORS.size()][1])
			made.badge = spot / 16 % 6
		_teams[key] = made
	return _teams[key]


## Whose team it is, and its level: [[club, level], ...].
static func teams_in(w: World, league: String) -> Array:
	var found: Array = []
	for one: Dictionary in data(w)["leagues"]:
		if one["id"] == league:
			for club in w.clubs:
				if league_of(w, club, int(one["level"])) == league:
					found.append([club, int(one["level"])])
	return found


## Won, lost and how the last series went.
static func record(club: Club, level: int) -> Array:
	return club.farms.get(level, [0, 0, ""])


static func share(club: Club, level: int) -> float:
	var row := record(club, level)
	return row[0] / maxf(row[0] + row[1], 1.0)


## The best team first.
static func table(w: World, league: String) -> Array:
	var rows := teams_in(w, league)
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		var one := share(a[0], a[1])
		var two := share(b[0], b[1])
		return one > two if absf(one - two) > 0.00001 else a[0].id < b[0].id)
	return rows


static func squad(club: Club, level: int) -> Array[Man]:
	var found: Array[Man] = []
	for man in club.pool:
		if man.farm == level:
			found.append(man)
	return found


# Filling the teams

## What a club thinks he is worth to it: what he is, and part of what the scouts say he can be.
static func value(man: Man) -> float:
	var hope := maxf(man.ceiling + man.doubt * 0.3 - man.overall, 0.0)
	return man.overall + hope * clampf((29.0 - man.age) * 0.06, 0.0, 0.5)


## Gives everybody what an older save, a mod or a new league doesn't know yet, and fills all six levels.
static func open(w: World) -> void:
	if not on(w) or w.clubs.is_empty() or w.clubs[0].men.is_empty():
		return
	for man in w.free_agents:
		if man.service == 0 and man.age >= 26:
			man.service = clampi(roundi((man.age - 23.6) * 172.0 + w.rng.randfn(0, 90)), 0, 2600)
			man.options = 3
	for club in w.clubs:
		for man in club.men:
			if not man.forty:
				man.forty = true
				man.signed_at = w.rng.randi_range(17, 22)
				man.seasons = maxi(man.age - man.signed_at, 1)
				man.service = clampi(roundi((man.age - 23.6) * 172.0 + w.rng.randfn(0, 90)), 0, 2600)
				man.options = 3 if man.service > 600 else w.rng.randi_range(0, 2)
		var new := club.pool.filter(func(man: Man) -> bool: return man.farm == 0)
		for man: Man in new:
			_sign(w, man, 4)
			man.signed_at = 16 if man.state.length() > 2 and man.age <= 20 else mini(w.rng.randi_range(17, 22), man.age)
			man.seasons = man.age - man.signed_at
		if not new.is_empty():
			# A roster file with whole farm teams stays as it was written.
			if new.size() < LEAST * 6:
				stock(w, club, true)
			settle(w, club)
			if not club.pool.any(func(man: Man) -> bool: return man.forty):
				var best := club.pool.filter(func(man: Man) -> bool: return man.age >= 21)
				best.sort_custom(func(a: Man, b: Man) -> bool: return value(a) + a.seasons > value(b) + b.seasons)
				for man: Man in best.slice(0, 11):
					man.forty = true
					man.options = clampi(man.seasons - 3, 0, 2)
	if w.prospects.size() < 400 and w.phase in ["season", "playoffs"] and w.today > 0 and not w.drafting:
		# An older save has a class for five rounds only.
		w.more_prospects(w.prospects.size())
	if w.abroad_year != w.year:
		FarmRules.new_abroad(w)


## Somebody without a club who has never been near the big leagues. He signs for the farm clubs.
static func beginner(w: World, man: Man) -> bool:
	return on(w) and man.club == null and man.age <= 23 and man.service == 0 and man.overall < 68


static func _sign(w: World, man: Man, level: int) -> void:
	man.farm = level
	man.forty = false
	man.pay = 0.1
	man.years = 6
	man.service = 0
	man.options = 0
	man.loan = ""
	man.listed = 0
	man.since = -99
	man.signed_at = man.age
	man.seasons = 0
	man.raw = {}


## Somebody to fill a team, who will hardly ever be more than that.
static func hand(w: World, club: Club, place: String, level: int) -> Man:
	var man := w._man(place, clampf(w.rng.randfn(EXPECT[level] - 1.5, 3.0), 38, 74), club)
	man.age = [27, 26, 24, 23, 21, 19, 17][level] + w.rng.randi_range(-1, 1)
	man.ceiling = clampf(w.rng.randfn([60, 67, 64, 62, 60, 60, 59][level], 5), man.overall + 1, 82)
	_sign(w, man, level)
	man.signed_at = mini(man.age, 17 if level == 6 else w.rng.randi_range(18, 22))
	man.seasons = clampi(man.age - man.signed_at, 0, 5)
	if level == 6:
		FarmRules.abroad_name(w, man)
	return man


## Before a season: lets the least useful go and signs others, until every level has a whole team.
static func stock(w: World, club: Club, first := false) -> void:
	for man: Man in club.pool.duplicate():
		if not man.forty and (man.age >= 30 and man.overall < 64 or man.age >= 26 and man.overall < 54 or man.age >= 23 and man.overall < 46):
			_gone(club, man)
	for place: String in NEED:
		var own := club.pool.filter(func(man: Man) -> bool: return man.place == place)
		# Nobody signs this year's draft picks to let them go at once.
		var safe := func(man: Man) -> bool: return man.forty or _fresh(man)
		own.sort_custom(func(a: Man, b: Man) -> bool: return (60 if safe.call(a) or a.kept else 0) + value(a) > (60 if safe.call(b) or b.kept else 0) + value(b))
		var many: int = NEED[place] * 6
		# Only the youngest from abroad may play in the Dominican league, so the others have five teams.
		var home := 0
		var away := 0
		for man: Man in own:
			if _young(man) and home + away < many + 1:
				away += 1
			elif not _young(man) and home < many - NEED[place] + int(NEED[place] > 2) and home + away < many + 1:
				home += 1
			elif not safe.call(man):
				_gone(club, man)
		while away < NEED[place]:
			away += 1
			_hire(w, club, place, 6, first)
		var by := {}
		for man in club.pool:
			if man.place == place:
				by[_level_for(man)] = int(by.get(_level_for(man), 0)) + 1
		for i in maxi(many - home - away, 0):
			var level := 5
			for one in range(1, 6):
				if int(by.get(one, 0)) < int(by.get(level, 0)):
					level = one
			by[level] = int(by.get(level, 0)) + 1
			_hire(w, club, place, level, first)


static func _hire(w: World, club: Club, place: String, level: int, first: bool) -> void:
	var man := hand(w, club, place, level)
	if first and level >= 4 and w.rng.randf() < 0.3:
		# A new league has real prospects down there too.
		man.ceiling = clampf(w.rng.randfn(75, 7), man.overall + 4, 96)
	club.pool.append(man)


## Came this very year, in the draft or after it.
static func _fresh(man: Man) -> bool:
	return man.seasons == 0 and man.signed_at == man.age and man.age >= 18


## Whether he may still play in the Dominican league.
static func _young(man: Man) -> bool:
	return man.signed_at <= 17 and man.seasons < 4 and not man.forty


static func _gone(club: Club, man: Man) -> void:
	club.pool.erase(man)
	man.club = null
	man.farm = 0


## Where a player of his kind belongs, whoever else is there.
static func _level_for(man: Man) -> int:
	for level in range(1, 5):
		if man.overall >= EXPECT[level] - (3.0 if man.age < 23 else 6.0):
			return level
	return 6 if man.signed_at <= 17 and man.seasons < 3 and man.overall < 46 else (5 if man.age <= 21 else 4)


## The assistant puts everybody where he learns the most and every team has men for all positions. Players the user has
## placed himself stay where they are.
static func settle(w: World, club: Club) -> void:
	var many := [0, 0, 0, 0, 0, 0, 0]
	for man in club.pool:
		if man.kept:
			many[man.farm] += 1
	var before := {}
	for place: String in NEED:
		var here := [0, 0, 0, 0, 0, 0, 0]
		var own: Array = []
		for man in club.pool:
			if man.place == place:
				if man.kept:
					here[man.farm] += 1
				else:
					own.append(man)
		own.sort_custom(func(a: Man, b: Man) -> bool: return a.overall + a.age * 0.15 > b.overall + b.age * 0.15)
		for i in own.size():
			var man: Man = own[i]
			var best := _level_for(man)
			var level := best
			# A team without a man for the position takes the next best one.
			for one in range(1, best):
				if here[one] < NEED[place] and man.age >= 21 and man.overall >= EXPECT[one] - 11.0:
					level = one
					break
			while level < 6 and here[level] >= NEED[place] + (0 if level < 4 else (1 if level == 4 else 3)):
				level += 1
			if level == 6 and not _young(man):
				level = 5 if man.age <= 22 else 4
			before[man] = man.farm
			man.farm = level
			here[level] += 1
			many[level] += 1
	_even(club, many)
	if club == w.user and w.phase == "season" and w.today > 3:
		var up := before.keys().filter(func(man: Man) -> bool: return man.farm < before[man] and man.farm <= 4 and man.ceiling + man.doubt * (1.0 - man.scouted / 100.0) >= 80)
		up.sort_custom(func(a: Man, b: Man) -> bool: return value(a) > value(b))
		for man: Man in up.slice(0, 2):
			w.tell("%s moves up to %s %s." % [man.full(), LEVELS[man.farm], team(w, club, man.farm).city])


## No team has more men than it may: the least of them go one down, and from the bottom one up.
static func _even(club: Club, many: Array) -> void:
	for level in range(1, 6):
		while many[level] > MOST[level]:
			var worst: Man = null
			for man in club.pool:
				if man.farm == level and not man.kept and (worst == null or man.overall < worst.overall):
					worst = man
			if worst == null:
				break
			worst.farm = level + 1 if level < 5 else (6 if _young(worst) else 4)
			many[level] -= 1
			many[worst.farm] += 1
			if level == 5 and many[4] > MOST[4] + 4:
				break
	# And none has too few: the best of the teams below move up, and boys from abroad stay where they are needed.
	for level in range(1, 6):
		while many[level] < LEAST:
			var best: Man = null
			for man in club.pool:
				if man.farm > level and man.farm <= level + 2 and not man.kept and man.weeks_out <= 0 and (best == null or man.overall - man.farm * 4 > best.overall - best.farm * 4):
					best = man
			if best == null:
				break
			many[best.farm] -= 1
			best.farm = level
			many[level] += 1
	while many[6] < LEAST:
		var least: Man = null
		for man in club.pool:
			if man.farm < 6 and man.farm > 2 and _young(man) and not man.kept and (least == null or man.overall < least.overall):
				least = man
		if least == null:
			break
		many[least.farm] -= 1
		least.farm = 6
		many[6] += 1


# Every day

## The leagues share the week, so that no single day takes long.
const TURNS := {"INT": 0, "EVG": 0, "LFT": 1, "NOR": 1, "TEA": 2, "LON": 2, "GLD": 2, "CRN": 3, "SEA": 3, "BBQ": 4, "SUN": 4, "CAC": 5, "GAT": 5, "DOM": 6}


static func day(w: World) -> void:
	if not on(w):
		return
	FarmRules.wire(w)
	var turn := w.today % 7
	if w.phase == "season":
		for league: Dictionary in data(w)["leagues"]:
			if TURNS.get(league["id"], 0) == turn:
				_week(w, league["id"], int(league["level"]))
	for i in w.clubs.size():
		if i % 7 == turn:
			_care(w, w.clubs[i])
	if turn == 0 and w.phase == "season":
		# Who was called up changes what an average big leaguer is.
		w.measure()


## How many weeks of a level's season have been played by now.
static func weeks_done(w: World, level: int) -> int:
	return clampi((w.today - int(SPAN[level][0])) / 7, 0, SPAN[level][1])


static func _week(w: World, league: String, level: int) -> void:
	var week := floori((w.today - int(SPAN[level][0])) / 7.0)
	if week < 0 or week >= int(SPAN[level][1]):
		return
	var teams := teams_in(w, league)
	if teams.size() % 2 == 1:
		teams.append([])
	var many := teams.size()
	# Everybody meets everybody in turn, one series a week.
	var ring := range(1, many)
	var shift := (week + w.year * 5) % (many - 1)
	var order := [0] + ring.slice(shift) + ring.slice(0, shift)
	for i in many / 2:
		var a: Array = teams[order[i]]
		var b: Array = teams[order[many - 1 - i]]
		if not a.is_empty() and not b.is_empty():
			_series(w, a[0], b[0], level)
	if week == int(SPAN[level][1]) - 1:
		_title(w, league, level)


static func _series(w: World, a: Club, b: Club, level: int) -> void:
	var one := _fit(a, level)
	var two := _fit(b, level)
	var chance := clampf(0.5 + (_power(one) - _power(two)) * 0.03, 0.22, 0.78)
	var won := 0
	for i in GAMES:
		won += int(w.rng.randf() < chance)
	for side: Array in [[a, one, won], [b, two, GAMES - won]]:
		var row := record(side[0], level)
		(side[0] as Club).farms[level] = [int(row[0]) + int(side[2]), int(row[1]) + GAMES - int(side[2]), "%d-%d" % [side[2], GAMES - int(side[2])]]
		_play(w, side[1], level, side[2])


static func _fit(club: Club, level: int) -> Array[Man]:
	var found: Array[Man] = []
	for man in club.pool:
		if man.farm == level and man.weeks_out <= 0:
			found.append(man)
	found.sort_custom(func(a: Man, b: Man) -> bool: return a.overall + (a.ceiling - a.overall) * 0.2 > b.overall + (b.ceiling - b.overall) * 0.2)
	return found


## The mean of those who play most.
static func _power(men: Array[Man]) -> float:
	var arms := 0.0
	var bats := 0.0
	var a := 0
	var b := 0
	for man in men:
		if Ballplayer.pitches(man.place):
			if a < 8:
				arms += man.overall
				a += 1
		elif b < 9:
			bats += man.overall
			b += 1
	return (arms / maxf(a, 1) + bats / maxf(b, 1)) / 2.0


## A week for one team: who plays how much, what they do, and what they learn from it.
static func _play(w: World, men: Array[Man], level: int, won: int) -> void:
	var at := {}
	var shares := {}
	var bats := 0.0
	var starters := 0
	var pen := 0
	for man in men:
		var spot: int = at.get(man.place, 0)
		at[man.place] = spot + 1
		if man.place == "SP":
			starters += int(spot < 6)
		elif man.place == "RP":
			pen += 1
		if not Ballplayer.pitches(man.place):
			shares[man] = [5.4, 1.6, 0.8][mini(spot, 2)]
			bats += shares[man]
	var scale := GAMES * 9.0 / maxf(bats, 1.0)
	at.clear()
	var wins := won
	var losses := GAMES - won
	var outs_left := GAMES * 27
	var order: Array[Man] = men.filter(func(man: Man) -> bool: return man.place == "SP")
	order.append_array(men.filter(func(man: Man) -> bool: return man.place != "SP"))
	for man in order:
		var spot: int = at.get(man.place, 0)
		at[man.place] = spot + 1
		var much := 0.0
		if man.place == "SP":
			var starts := 0
			if spot < 6:
				# Six games for five or six men: somebody goes twice.
				starts = 1 if starters >= 6 or w.rng.randf() < 0.8 else 2
				much = 1.0
			if starts > 0:
				var outs := clampi(roundi(w.rng.randfn(15.0 + (man.overall - EXPECT[level]) * 0.12, 2.5)) * starts, 3, 42)
				outs_left -= outs
				var row := _pitch(w, man, level, outs, starts)
				if wins > 0 and w.rng.randf() < 0.36:
					row["w"] = int(row.get("w", 0)) + 1
					wins -= 1
				elif losses > 0 and w.rng.randf() < 0.36:
					row["l"] = int(row.get("l", 0)) + 1
					losses -= 1
		elif man.place == "RP":
			var outs := clampi(roundi(maxf(outs_left, 9.0) / maxf(pen - spot, 1.0) + w.rng.randfn(0, 1.5)), 1, 18)
			outs_left -= outs
			much = 0.9
			var row := _pitch(w, man, level, outs, maxi(roundi(outs / 3.6), 1))
			if spot == 0:
				row["sv"] = int(row.get("sv", 0)) + _count(w, won, 0.45)
			if wins > 0 and w.rng.randf() < 0.2:
				row["w"] = int(row.get("w", 0)) + 1
				wins -= 1
			elif losses > 0 and w.rng.randf() < 0.2:
				row["l"] = int(row.get("l", 0)) + 1
				losses -= 1
		else:
			var games := minf(shares[man] * scale, 6.0)
			much = games / 6.0
			_bat(w, man, level, floori(games + w.rng.randf()))
		# He learns the most against players about as good as he is, and nothing on the bench.
		var gap := man.overall - EXPECT[level]
		var fits := 1.0 + (gap + 3.0) * 0.07 if gap < -3.0 else (1.0 - (gap - 4.0) * 0.05 if gap > 4.0 else 1.0)
		man.lesson += clampf(fits, 0.4, 1.0) * (0.45 + 0.55 * much)
		man.lessons += 1


## How a rating compares with others at that level, in spreads.
static func _z(w: World, man: Man, name: String, level: int) -> float:
	var norm: Array = w.norms.get(name, [72.0, 9.0])
	return clampf((float(man.ratings.get(name, 45)) - norm[0] + EXPECT[0] - EXPECT[level]) / norm[1], -3.0, 3.0)


static func _row(man: Man, level: int) -> Dictionary:
	return man.low.get_or_add(level, {})


static func _bat(w: World, man: Man, level: int, games: int) -> void:
	if games <= 0:
		return
	var pa := roundi(games * 4.2)
	var bb := _count(w, pa, 0.098 * exp(0.22 * _z(w, man, "Plate discipline", level)))
	var k := _count(w, pa - bb, 0.245 * exp(-0.20 * _z(w, man, "Plate vision", level)))
	var hr := _count(w, pa - bb, 0.026 * exp(0.42 * _z(w, man, "Power vs R", level)))
	var hits := _count(w, maxi(pa - bb - k - hr, 0), 0.312 + 0.022 * _z(w, man, "Contact vs R", level))
	var doubles := _count(w, hits, 0.23)
	var triples := _count(w, hits - doubles, 0.03)
	var steals := _count(w, hits + bb, 0.085 * exp(0.6 * _z(w, man, "Stealing", level)))
	_put(_row(man, level), {"g": games, "pa": pa, "ab": pa - bb, "h": hits + hr, "d": doubles, "t": triples, "hr": hr, "bb": bb, "k": k, "sb": steals, "rbi": hr + _count(w, hits + hr, 0.42), "r": hr + _count(w, hits + bb, 0.32)})


static func _pitch(w: World, man: Man, level: int, outs: int, games: int) -> Dictionary:
	var good := _z(w, man, "H/9 vs R", level)
	# Everybody he faces is an out or gets on.
	var faced := roundi(outs * 1.44)
	var bb := _count(w, faced, 0.098 * exp(-0.20 * _z(w, man, "BB/9", level)))
	var k := mini(_count(w, faced, 0.232 * exp(0.17 * _z(w, man, "K/9 vs R", level))), outs)
	var hr := _count(w, faced, 0.024 * exp(-0.22 * _z(w, man, "HR/9", level)))
	var hits := hr + _count(w, maxi(faced - bb - k - hr, 0), 0.300 - 0.020 * good)
	var runs := hr + _count(w, maxi(hits + bb - hr, 0), 0.30 + hr * 0.04)
	var row := _row(man, level)
	_put(row, {"g": games, "gs": games if man.place == "SP" else 0, "outs": outs, "er": runs, "k": k, "bb": bb, "h": hits, "hr": hr})
	return row


static func _put(row: Dictionary, more: Dictionary) -> void:
	for key: String in more:
		if more[key] != 0:
			row[key] = int(row.get(key, 0)) + int(more[key])


## How many of many things happen, each with that chance.
static func _count(w: World, many: int, chance: float) -> int:
	var mean := many * clampf(chance, 0.0, 0.95)
	if mean <= 0.0:
		return 0
	if mean > 6.0:
		return clampi(roundi(w.rng.randfn(mean, sqrt(mean * (1.0 - chance)))), 0, many)
	var found := 0
	var left := exp(-mean)
	var roll := w.rng.randf()
	while roll > left and found < many:
		roll *= w.rng.randf()
		found += 1
	return found


## The two best teams play for the league.
static func _title(w: World, league: String, level: int) -> void:
	var rows := table(w, league)
	if rows.size() < 2:
		return
	var one: Club = rows[0][0]
	var two: Club = rows[1][0]
	var chance := clampf(0.5 + (_power(_fit(one, level)) - _power(_fit(two, level))) * 0.03, 0.3, 0.7)
	var won := 0
	for i in 5:
		won += int(w.rng.randf() < chance)
	var best := one if won >= 3 else two
	w.farm_titles.push_front([w.year, league, best.id, level, "%d-%d" % [record(best, level)[0], record(best, level)[1]]])
	w.farm_titles = w.farm_titles.slice(0, 14 * 8)
	if best == w.user:
		w.tell("%s wins the %s!" % [team(w, best, level).full(), league_name(w, league)])


# Once a week for every club

static func _care(w: World, club: Club) -> void:
	if w.phase == "season":
		if w.today < 172:
			for man in club.men:
				man.service += mini(7, 172 - w.today)
		for man in club.pool:
			if man.forty:
				man.down += 7
				if man.down >= 20 and man.down < 27:
					# Twenty days in the minors cost an option.
					man.options += 1
			if man.weeks_out > 0:
				man.weeks_out -= 1
				if man.weeks_out == 0:
					man.hurt = ""
			elif w.rng.randf() < 0.011:
				man.hurt = w._pick(["Hamstring", "Shoulder", "Ankle", "Wrist", "Knee", "Back"])
				man.weeks_out = clampi(roundi(-log(maxf(w.rng.randf(), 0.001)) * 3.6), 1, 20)
		if (w.today / 7) % 4 == 3:
			for man in club.pool:
				if man.age <= 26:
					_learn(w, man)
			if club.pool.size() < LEAST * 6 + 8:
				stock(w, club)
			if club != w.user or w.helper[0]:
				settle(w, club)
			if club != w.user:
				FarmRules.improve(w, club)
	if club != w.user or w.helper[1]:
		FarmRules.doctor(w, club)


## How well his season has suited him so far. 1 is usual.
static func suits(man: Man) -> float:
	return clampf(man.lesson / man.lessons * 1.12, 0.45, 1.1) if man.lessons > 0 else 0.9


## A month of getting better.
static func _learn(w: World, man: Man) -> void:
	var gap := maxf(man.ceiling - man.overall, 0.0)
	var part := IN_SEASON / 6.0
	var change := gap * w.rng.randf_range(0.10, 0.40) * part * Coaches.learning(w, man) * suits(man) + w.rng.randfn(0, 0.4)
	for name: String in man.ratings:
		man.ratings[name] = clampi(floori(float(man.ratings[name]) + change + w.rng.randf_range(-0.4, 0.4) + w.rng.randf()), 25, 99)
	w.judge(man)
	man.ceiling = clampf(maxf(man.ceiling, man.overall), 40, 99)


# The end of a season

static func line(row: Dictionary, place: String) -> String:
	var s := Stats.ball(row, place)
	if place == "RP":
		return "%d saves, %.2f ERA" % [s["SV"], s["ERA"]]
	if place == "SP":
		return "%s, %.2f ERA" % [s["W-L"], s["ERA"]]
	return "%s, %d HR, %d RBI" % [("%.3f" % s["AVG"]).trim_prefix("0"), s["HR"], s["RBI"]]


## The level where he has played most this season, or 0.
static func main_level(man: Man) -> int:
	var best := 0
	var top := 0
	for level: int in man.low:
		var much := int(man.low[level].get("g", 0))
		if much > top:
			top = much
			best = level
	return best


## His numbers go into his history.
static func close_year(w: World) -> void:
	for club in w.clubs:
		for man in club.men + club.pool:
			var level := main_level(man)
			if level > 0:
				man.low_past.push_front([w.year, level, line(man.low[level], man.place)])
				if man.low_past.size() > 6:
					man.low_past.pop_back()
	FarmRules.close_year(w)


static func open_year(w: World) -> void:
	for club in w.clubs:
		club.farms = {}
		for man in club.men + club.pool:
			man.low = {}
			man.lesson = 0.0
			man.lessons = 0
			man.down = 0
			man.moves = 0
			man.since = -99
			man.listed = 0
			man.began = man.service
			man.asks = 0.0


# Lists for the pages

## The best young players of all clubs, or of one, by what the scouts believe.
static func top(w: World, many := 100, only: Club = null) -> Array[Man]:
	var found: Array[Man] = []
	for club in w.clubs if only == null else [only]:
		for man in club.pool:
			if man.age <= 26 and man.service < 60:
				found.append(man)
	var worth := func(man: Man) -> float: return man.overall * 0.45 + (man.ceiling + man.doubt * (1.0 - man.scouted / 100.0)) * 0.55 - maxf(man.age - 22, 0) * 0.8
	found.sort_custom(func(a: Man, b: Man) -> bool: return worth.call(a) > worth.call(b))
	return found.slice(0, many)


## The leaders of a farm league: men with enough games.
static func leaders(w: World, league: String, arms: bool, many := 5) -> Array:
	var rows: Array = []
	for one: Array in teams_in(w, league):
		var played := int(record(one[0], one[1])[0]) + int(record(one[0], one[1])[1])
		for man in squad(one[0], one[1]):
			if Ballplayer.pitches(man.place) != arms or not man.low.has(one[1]):
				continue
			var row: Dictionary = man.low[one[1]]
			var s := Stats.ball(row, man.place)
			if arms and int(row.get("outs", 0)) >= played * 1.6:
				rows.append([man, float(s["ERA"])])
			elif not arms and int(row.get("pa", 0)) >= played * 2.5:
				rows.append([man, -float(s["OPS"])])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return rows.slice(0, many).map(func(row: Array) -> Man: return row[0])
