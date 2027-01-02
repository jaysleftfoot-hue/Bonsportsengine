class_name Hoops
extends RefCounted
## What basketball adds to a league: what each position needs, styles, minutes, the coach's plan, and the Bon Cup in the season.

const PLACES: Array[String] = ["PG", "SG", "SF", "PF", "C"]
const NAMES: Array[String] = ["Offensive IQ", "Defensive IQ", "Layup", "Dunk", "Post moves", "Mid-range", "Three-point", "Free throw", "Ball handling", "Passing", "Perimeter defense", "Interior defense", "Steal", "Block", "Offensive rebound", "Defensive rebound", "Speed", "Strength", "Vertical", "Stamina", "Durability"]
## What is ordinary at a position, against his overall. In the order of NAMES.
const SHAPE := {
	"PG": [2, 0, 4, -14, -22, 3, 4, 5, 13, 12, 5, -22, 5, -26, -24, -14, 10, -18, 0, 3, 0],
	"SG": [0, 0, 4, -4, -16, 4, 6, 4, 6, 3, 5, -16, 4, -20, -20, -10, 7, -12, 3, 2, 0],
	"SF": [0, 1, 3, 3, -8, 2, 3, 1, 0, -2, 3, -6, 1, -10, -10, -2, 3, -3, 3, 1, 0],
	"PF": [0, 1, 2, 7, 4, -2, -4, -5, -9, -8, -4, 6, -5, 3, 5, 7, -4, 7, 3, 0, 0],
	"C": [0, 2, 3, 9, 8, -8, -18, -12, -20, -12, -14, 12, -10, 13, 13, 13, -13, 14, 1, -2, 0],
}
## How much each rating counts for his overall. The two IQs always count most.
const COUNTS := {
	"PG": [18, 12, 6, 1, 1, 5, 9, 2, 9, 10, 8, 1, 4, 1, 1, 2, 5, 1, 1, 2, 1],
	"SG": [17, 13, 6, 2, 1, 6, 11, 3, 6, 5, 9, 1, 4, 1, 1, 2, 5, 1, 2, 2, 1],
	"SF": [16, 14, 6, 3, 2, 5, 9, 2, 4, 4, 8, 4, 3, 2, 2, 4, 4, 2, 2, 2, 1],
	"PF": [16, 15, 6, 4, 4, 4, 6, 2, 2, 3, 4, 8, 2, 5, 4, 6, 2, 4, 2, 2, 1],
	"C": [15, 17, 6, 4, 6, 2, 3, 2, 1, 3, 2, 10, 1, 8, 6, 8, 1, 5, 2, 2, 1],
}
## What makes two men with the same overall different.
const STYLES := {
	"PG": {"Floor general": {"Passing": 9, "Ball handling": 5, "Three-point": -5, "Dunk": -8}, "Scoring guard": {"Three-point": 7, "Mid-range": 7, "Passing": -9, "Perimeter defense": -4}, "Slasher": {"Layup": 8, "Dunk": 14, "Speed": 5, "Three-point": -10, "Free throw": -5}, "Lockdown guard": {"Perimeter defense": 9, "Steal": 8, "Three-point": -5, "Mid-range": -7}},
	"SG": {"Sharpshooter": {"Three-point": 9, "Free throw": 8, "Mid-range": 3, "Dunk": -12, "Layup": -5}, "Shot creator": {"Mid-range": 9, "Ball handling": 8, "Perimeter defense": -8, "Defensive rebound": -4}, "Slasher": {"Layup": 8, "Dunk": 12, "Vertical": 6, "Three-point": -10, "Free throw": -5}, "Lockdown guard": {"Perimeter defense": 9, "Steal": 8, "Three-point": -4, "Mid-range": -8}},
	"SF": {"Three and D": {"Three-point": 7, "Perimeter defense": 7, "Ball handling": -9, "Post moves": -7}, "Point forward": {"Passing": 12, "Ball handling": 9, "Three-point": -7, "Dunk": -4}, "Slasher": {"Layup": 7, "Dunk": 10, "Vertical": 6, "Three-point": -11}, "Sharpshooter": {"Three-point": 9, "Free throw": 8, "Mid-range": 5, "Interior defense": -8, "Dunk": -7}},
	"PF": {"Stretch big": {"Three-point": 12, "Free throw": 8, "Post moves": -7, "Interior defense": -5, "Offensive rebound": -6}, "Glass cleaner": {"Offensive rebound": 9, "Defensive rebound": 8, "Three-point": -9, "Mid-range": -7}, "Post scorer": {"Post moves": 12, "Mid-range": 6, "Perimeter defense": -7, "Block": -6}, "Rim runner": {"Dunk": 9, "Vertical": 8, "Layup": 5, "Three-point": -11, "Passing": -5}},
	"C": {"Rim protector": {"Block": 9, "Interior defense": 7, "Three-point": -9, "Mid-range": -9, "Free throw": -5}, "Stretch big": {"Three-point": 17, "Free throw": 10, "Mid-range": 9, "Offensive rebound": -8, "Block": -6}, "Post scorer": {"Post moves": 12, "Mid-range": 7, "Block": -8, "Speed": -5}, "Playmaking big": {"Passing": 15, "Ball handling": 10, "Block": -8, "Dunk": -6}, "Glass cleaner": {"Offensive rebound": 8, "Defensive rebound": 7, "Mid-range": -8, "Passing": -5}},
}
const SCORING: Array[String] = ["Offensive IQ", "Layup", "Dunk", "Post moves", "Mid-range", "Three-point", "Free throw", "Ball handling", "Passing", "Offensive rebound"]
## The coach's choices: [title, [three ways], what they do]. 1 is always the way in the middle.
const PLAN := [
	["Pace", ["Slow it down", "Normal", "Run"], ["Fewer possessions. Good for the weaker team and for tired legs.", "About a hundred possessions a game.", "More possessions. Good with fast, fit players."]],
	["Shots", ["Attack the paint", "Mixed", "Let it fly"], ["More layups and dunks, and more fouls drawn.", "Whatever the defense gives.", "More threes. Only pays with real shooters."]],
	["Ball", ["Through our star", "Shared", "Move it"], ["Your best scorers shoot far more often.", "Everybody gets his looks.", "Good passers make everybody's shots easier."]],
	["Defense", ["Protect the rim", "Mixed", "Chase shooters"], ["Harder layups for them, easier threes.", "No holes, no gambles.", "Harder threes for them, easier layups."]],
	["Pressure", ["Stay home", "Normal", "Gamble"], ["Fewer fouls, but fewer steals.", "Hands up, feet moving.", "More steals, more fouls, more open shots."]],
	["Rebounding", ["Get back", "Normal", "Crash the glass"], ["Nobody runs on you, but one shot is all you get.", "The big men go, the guards get back.", "Second chances, and easy points for them behind you."]],
]


# Players

static func ratings(w: World, man: Man, level: float) -> void:
	var styles: Dictionary = STYLES[man.place]
	var style: Dictionary = styles.values()[w.rng.randi_range(0, styles.size() - 1)] if w.rng.randf() < 0.85 else {}
	var much := w.rng.randf_range(0.6, 1.25)
	for i in NAMES.size():
		man.ratings[NAMES[i]] = level + SHAPE[man.place][i] + float(style.get(NAMES[i], 0)) * much + w.rng.randfn(0, 5.0)
	# The style may not change how good he is.
	for go in 3:
		var less := _worth(man) - level
		for name: String in man.ratings:
			man.ratings[name] = clampf(man.ratings[name] - less, 25, 99)
	for name: String in man.ratings:
		man.ratings[name] = roundi(man.ratings[name])
	man.ratings["Discipline"] = calm(man, w.rng.randf())
	judge(man)
	var at := PLACES.find(man.place)
	man.also = "" if w.rng.randf() < 0.3 else PLACES[clampi(at + (1 if w.rng.randf() < 0.5 else -1), 0, 4)]
	if man.also == man.place:
		man.also = PLACES[1 if at == 0 else 3]


## How seldom he makes mistakes, which are fouls and lost balls. It is no part of his overall: mostly his character, `luck` from 0 to 1,
## and a little his head.
static func calm(man: Man, luck: float) -> int:
	return clampi(roundi(72.0 + ((float(man.ratings.get("Offensive IQ", 70)) + float(man.ratings.get("Defensive IQ", 70))) * 0.5 - 74.0) * 0.3 + (luck - 0.5) * 51.0), 30, 99)


static func _worth(man: Man) -> float:
	var sum := 0.0
	var parts := 0.0
	for i in NAMES.size():
		var counts: float = COUNTS[man.place][i]
		sum += (float(man.ratings.get(NAMES[i], 60)) - SHAPE[man.place][i]) * counts
		parts += counts
	return sum / parts


static func judge(man: Man) -> void:
	man.overall = clampi(roundi(_worth(man)), 38, 99)


## His overall if he played somewhere else.
static func overall_at(man: Man, place: String) -> int:
	var own := man.place
	man.place = place
	var found := clampi(roundi(_worth(man)), 25, 99)
	man.place = own
	return found


## The kind of player his ratings make him.
static func style(man: Man) -> String:
	var best := "All-around player"
	var top := 6.0
	for name: String in STYLES.get(man.place, {}):
		var sum := 0.0
		var size := 0.0
		for rating: String in STYLES[man.place][name]:
			var much: float = STYLES[man.place][name][rating]
			sum += much * (float(man.ratings.get(rating, 60)) - man.overall - SHAPE[man.place][NAMES.find(rating)])
			size += much * much
		if sum / sqrt(size) > top:
			top = sum / sqrt(size)
			best = name
	return best


## The mean of every group of ratings: [name, value].
static func groups(man: Man) -> Array:
	var found: Array = []
	for group: String in Sport.RATINGS["hooper"]:
		var names: Array = (Sport.RATINGS["hooper"][group] as Array).filter(func(name: String) -> bool: return name != "Discipline")
		found.append([group, roundi(names.reduce(func(sum: float, name: String) -> float: return sum + float(man.ratings.get(name, 60)), 0.0) / names.size())])
	return found


# Teams

static func rate(club: Club) -> void:
	var one := 0.0
	var two := 0.0
	var all := 0.0
	var parts := 0.0
	for place in PLACES:
		var men := club.at(place)
		for i in mini(men.size(), 3):
			var counts: float = [3.4, 1.4, 0.1][i]
			var man := men[i]
			var sums := Vector4.ZERO
			for k in NAMES.size():
				var value: float = (float(man.ratings[NAMES[k]]) - SHAPE[place][k]) * COUNTS[place][k]
				if NAMES[k] in SCORING:
					sums += Vector4(value, COUNTS[place][k], 0, 0)
				elif k < 16:
					sums += Vector4(0, 0, value, COUNTS[place][k])
			one += sums.x / sums.y * counts
			two += sums.z / sums.w * counts
			all += man.overall * counts
			parts += counts
	club.offense = roundi(one / maxf(parts, 1))
	club.defense = roundi(two / maxf(parts, 1))
	club.overall = roundi(all / maxf(parts, 1))


## Who plays how long at every position: five lists of [man, minutes], the starter first. Each adds up to 48.
static func rotation(club: Club) -> Array:
	var made: Array = []
	var used := {}
	for place in PLACES:
		for man: Man in club.fit(place).slice(0, 3):
			if man.place == place:
				used[man] = true
	for place in PLACES:
		var men: Array = club.fit(place).filter(func(man: Man) -> bool: return man.place == place).slice(0, 3)
		while men.size() < 2:
			var other := _spare(club, place, used, men)
			if other == null:
				break
			used[other] = true
			men.append(other)
		if men.is_empty():
			men = [club.men[0]]
		var rows: Array = []
		var asked: Array = men.map(func(man: Man) -> float: return float(club.minutes.get(man, -1)) if man.place == place else -1.0)
		if asked.min() >= 0 and asked.max() > 0:
			var sum := 0.0
			for value: float in asked:
				sum += maxf(value, 0)
			for i in men.size():
				rows.append([men[i], minf(maxf(asked[i], 0) * 48.0 / sum, 44.0)])
		else:
			for value: float in usual(men):
				rows.append([men[rows.size()], value])
		var short: float = 48.0 - rows.reduce(func(sum: float, row: Array) -> float: return sum + row[1], 0.0)
		rows[-1][1] += short
		made.append(rows)
	return made


## Minutes the way an ordinary coach shares them out among the men at one position.
static func usual(men: Array) -> Array:
	if men.size() == 1:
		return [48.0]
	var gap: float = men[0].overall - men[1].overall
	var first := clampf(30.0 + gap * 0.42 + (float(men[0].ratings.get("Stamina", 72)) - 74.0) * 0.06, 25.0, 37.5)
	var third := 0.0
	if men.size() > 2:
		third = clampf(4.0 - (men[1].overall - men[2].overall) * 0.8, 0.0, 6.0)
	return [first, 48.0 - first - third, third].slice(0, men.size())


static func _spare(club: Club, place: String, used: Dictionary, men: Array) -> Man:
	var best: Man = null
	var top := -99.0
	for man in club.men:
		if man in men or man.weeks_out > 0:
			continue
		var worth := overall_at(man, place) - (12.0 if used.has(man) else 0.0)
		if worth > top:
			top = worth
			best = man
	return best


## The plan a coach makes for his players. The user makes his own.
static func plan_of(w: World, club: Club) -> Array:
	if club == w.user:
		return w.plan
	if not w._units.has(club):
		var men: Array = []
		for place in PLACES:
			men.append_array(club.at(place).slice(0, 2))
		var mean := func(name: String) -> float: return men.reduce(func(sum: float, man: Man) -> float: return sum + w.z(man, name), 0.0) / maxf(men.size(), 1)
		var way := func(value: float, edge: float) -> int: return 2 if value > edge else (0 if value < -edge else 1)
		var star: float = club.best().overall - club.overall
		w._units[club] = [way.call(mean.call("Speed") + mean.call("Stamina"), 0.45), way.call(mean.call("Three-point") - (mean.call("Layup") + mean.call("Dunk") + mean.call("Post moves")) / 3.0, 0.22), 0 if star > 11 and mean.call("Passing") < 0.2 else (2 if mean.call("Passing") > 0.2 else 1), 0 if mean.call("Interior defense") < -0.2 else (2 if mean.call("Perimeter defense") < -0.2 else 1), way.call(mean.call("Steal") + mean.call("Defensive IQ") * 0.5, 0.4), way.call(mean.call("Offensive rebound") - mean.call("Speed") * 0.5, 0.35)]
	return w._units[club]


# The Bon Cup: groups in November, eight teams in December, and a final that doesn't count for the season

## Last year's best are spread over the groups. Gives back three groups of five for each conference.
static func draw(w: World) -> Array:
	var made: Array = []
	for group in 2:
		var own: Array = w.clubs.filter(func(club: Club) -> bool: return club.group == group)
		own.sort_custom(func(a: Club, b: Club) -> bool: return int(w.places.get(a, 0)) * 100 - a.overall < int(w.places.get(b, 0)) * 100 - b.overall)
		var parts: Array = [[], [], []]
		for pot in 5:
			var three := Calendar.mixed(w, own.slice(pot * 3, pot * 3 + 3))
			for i in 3:
				parts[i].append(three[i])
		made.append(parts)
	return made


## A group's table: [club, won, lost, points for and against].
static func cup_table(w: World, clubs: Array) -> Array:
	var rows := {}
	for club: Club in clubs:
		rows[club] = [club, 0, 0, 0]
	for game in w.games:
		if game.get("cup", "") == "group" and game["played"] and rows.has(game["home"]):
			var more: int = game["home_score"] - game["away_score"]
			for side: Array in [[game["home"], more], [game["away"], -more]]:
				rows[side[0]][1 if side[1] > 0 else 2] += 1
				rows[side[0]][3] += side[1]
	var made := rows.values()
	made.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1] if a[1] != b[1] else a[3] > b[3])
	return made


## After every day: sees whether the next part of the cup can be planned.
static func cup(w: World) -> void:
	if w.finals.is_empty() or w.finals["stage"] > 3:
		return
	var stage: int = w.finals["stage"]
	var word: String = ["group", "quarterfinal", "semifinal", "final"][stage]
	var own := w.games.filter(func(game: Dictionary) -> bool: return game.get("cup", "") == word)
	if own.is_empty() or own.any(func(game: Dictionary) -> bool: return not game["played"]):
		return
	w.finals["stage"] = stage + 1
	var from := w.games.size()
	match stage:
		0: _quarters(w)
		1: _semis(w, own)
		2:
			var two := own.map(func(game: Dictionary) -> Club: return winner(game))
			w._add(two[0], two[1], w.finals["days"][2])
			w.games[-1]["cup"] = "final"
			w.games[-1]["friendly"] = true
			w.tell("%s and %s play for the Bon Cup." % [two[0].full(), two[1].full()])
		3:
			var best := winner(own[0])
			w.finals["winner"] = best
			w.tell("%s wins the Bon Cup!" % best.full())
			for man in best.men:
				man.mood = mini(man.mood + 8, 99)
	if w.games.size() > from:
		w.games.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["day"] < b["day"] or a["day"] == b["day"] and a["played"] and not b["played"])


static func winner(game: Dictionary) -> Club:
	return game["home"] if game["home_score"] > game["away_score"] else game["away"]


static func _quarters(w: World) -> void:
	var days: Array = w.finals["days"]
	var in_it: Array = []
	var met := {}
	for game in w.games:
		var key := w._key(game["home"], game["away"])
		met[key] = int(met.get(key, 0)) + 1
	for group in 2:
		var firsts: Array = []
		var rest: Array = []
		for clubs: Array in w.finals["groups"][group]:
			var rows := cup_table(w, clubs)
			firsts.append(rows[0])
			rest.append_array(rows.slice(1))
		var better := func(a: Array, b: Array) -> bool: return a[1] > b[1] if a[1] != b[1] else a[3] > b[3]
		firsts.sort_custom(better)
		rest.sort_custom(better)
		var four: Array = (firsts + [rest[0]]).map(func(row: Array) -> Club: return row[0])
		in_it.append_array(four)
		for pair: Array in [[0, 3], [1, 2]]:
			w._add(four[pair[0]], four[pair[1]], days[0][w.rng.randi_range(0, 1)])
			w.games[-1]["cup"] = "quarterfinal"
		# Everybody else gets one game at home and one away in the same days, against somebody he meets less often.
		var others: Array = w.clubs.filter(func(club: Club) -> bool: return club.group == group and not club in four)
		var best: Array = []
		var least := 999
		for attempt in 60:
			var ring := Calendar.mixed(w, others)
			var cost := 0
			for i in ring.size():
				cost += maxi(int(met.get(w._key(ring[i], ring[(i + 1) % ring.size()]), 0)) - 2, 0) ** 2
			if cost < least:
				least = cost
				best = ring
		# Eleven clubs in a ring: five games on one day, five on the next, and the last one in between.
		var many := best.size()
		for i in many:
			var day: int = days[0][w.rng.randi_range(0, 1)] if i % 2 == 0 and i < many - 1 else (days[1][w.rng.randi_range(0, 1)] if i % 2 else days[3])
			w._add(best[i], best[(i + 1) % many], day)
	w.finals["eight"] = in_it
	w.tell("The Bon Cup is down to eight teams.%s" % (" You're one of them!" if w.user in in_it else ""))


static func _semis(w: World, games: Array) -> void:
	var days: Array = w.finals["days"]
	for group in 2:
		var own := games.filter(func(game: Dictionary) -> bool: return game["home"].group == group)
		var up: Array = []
		var out: Array = []
		for game: Dictionary in own:
			up.append([winner(game), winner(game) == game["home"]])
			out.append([game["home"] if winner(game) == game["away"] else game["away"], winner(game) == game["away"]])
		for pair: Array in [up, out]:
			# Whoever was away last time is at home now.
			var turn: bool = pair[0][1] and not pair[1][1]
			w._add(pair[1 if turn else 0][0], pair[0 if turn else 1][0], days[1][0 if pair == up else w.rng.randi_range(0, 1)])
			if pair == up:
				w.games[-1]["cup"] = "semifinal"


# Playoffs and prizes

## The eight of a conference: six by record, two through the play-in once it has been played.
static func eight(w: World, group: int) -> Array[Club]:
	var top := w.table(group)
	var made: Array[Club] = top.slice(0, 6)
	var games := w.games.filter(func(game: Dictionary) -> bool: return game.get("cup", "") == "play-in" and game["played"] and game["home"].group == group)
	if games.size() < 3:
		return top.slice(0, 8)
	made.append(winner(games.filter(func(game: Dictionary) -> bool: return game["home"] == top[6])[0]))
	made.append(winner(games[-1]))
	return made


## Seventh against eighth, ninth against tenth, then the loser of the first against the winner of the second. False once it's over.
static func play_in(w: World) -> bool:
	var stage: int = w.finals.get("in", 0)
	if stage == 2:
		return false
	w.finals["in"] = stage + 1
	for group in 2:
		var top := w.table(group)
		if stage == 0:
			for pair: Array in [[6, 7], [8, 9]]:
				w._add(top[pair[0]], top[pair[1]], w.today + 1 + group)
		else:
			var own := w.games.filter(func(game: Dictionary) -> bool: return game.get("cup", "") == "play-in" and game["home"].group == group and game["played"])
			own.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return top.find(a["home"]) < top.find(b["home"]))
			w._add(top[6] if winner(own[0]) == top[7] else top[7], winner(own[1]), w.today + 1)
	for game in w.games:
		if not game["played"]:
			game["cup"] = "play-in"
			game["friendly"] = true
	if stage == 0:
		w.tell("The play-in starts: four teams in each conference for the last two places.")
	return true


## give(title, places, worth(man, club)) looks for the best man. Nobody wins without playing most of the games.
static func awards(w: World, give: Callable) -> void:
	var out := -1e8
	var plays := func(man: Man, club: Club) -> bool: return int(man.raw.get("g", 0)) >= club.results.size() * 0.75
	var does := func(man: Man) -> float:
		var s := man.stats
		return s["PTS"] + s["REB"] * 1.1 + s["AST"] * 1.5 + (s["STL"] + s["BLK"]) * 2.2 - s["TO"] * 1.4 + (s["FG%"] - 46.0) * 0.12
	give.call("Player of the year", PLACES, func(man: Man, club: Club) -> float: return does.call(man) + club.share() * 26 + man.stats["PM"] * 0.5 if plays.call(man, club) else out)
	give.call("Defender of the year", PLACES, func(man: Man, club: Club) -> float: return man.stats["STL"] * 2.4 + man.stats["BLK"] * 2.0 + man.stats["REB"] * 0.25 + (float(man.ratings["Defensive IQ"]) + maxf(man.ratings["Perimeter defense"], man.ratings["Interior defense"]) - 150.0) * 0.14 + (club.defense - 75.0) * 0.1 if plays.call(man, club) else out)
	give.call("Sixth man of the year", PLACES, func(man: Man, club: Club) -> float: return does.call(man) if plays.call(man, club) and int(man.raw.get("gs", 0)) * 2 < int(man.raw.get("g", 1)) else out)
	give.call("Rookie of the year", PLACES, func(man: Man, club: Club) -> float: return does.call(man) if man.past.is_empty() and man.age <= 22 and int(man.raw.get("g", 0)) * 2 > club.results.size() else out)
	give.call("Scoring champion", PLACES, func(man: Man, club: Club) -> float: return float(man.stats["PTS"]) if int(man.raw.get("g", 0)) >= club.results.size() * 0.6 else out)
