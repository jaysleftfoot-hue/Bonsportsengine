class_name Calendar
extends RefCounted
## The schedules of the pro leagues, by the rules the real ones use.
## A season is made of rounds in which everybody plays once. Swapping games between rounds mixes them without breaking that.

## Baseball: who meets twice as often from the other league.
const RIVALS := {"NYS": "BRK", "BOS": "ATL", "BAL": "WAS", "TAM": "MIA", "TOR": "PHI", "MAD": "MIL", "CHI": "STL", "CLE": "CIN", "DET": "PIT", "MIN": "KCP", "SEA": "SDS", "OAK": "SFF", "LVH": "LAG", "HOU": "DEN", "DAL": "PHX"}
## Baseball: the half week without games in the middle of July.
const BREAK := 31
## Football: the first and last week in which clubs rest, counted from 0.
const REST := [4, 13]
const THANKSGIVING := 11


static func mixed(w: World, list: Array) -> Array:
	var made := list.duplicate()
	for i in range(made.size() - 1, 0, -1):
		var j := w.rng.randi_range(0, i)
		var kept: Variant = made[i]
		made[i] = made[j]
		made[j] = kept
	return made


## Rounds of [home, away] in which nobody meets twice. With an odd number somebody rests, and rests gets who.
static func circle(own: Array, many: int, rests: Array = []) -> Array:
	var order := own.duplicate()
	if order.size() % 2:
		order.append(null)
	var made: Array = []
	for number in many:
		var pairs: Array = []
		for i in order.size() / 2:
			var a: Variant = order[i]
			var b: Variant = order[-1 - i]
			if a == null or b == null:
				rests.append(b if a == null else a)
				continue
			pairs.append([a, b] if (number + i + number / (order.size() - 1)) % 2 == 0 else [b, a])
		order.insert(1, order.pop_back())
		made.append(pairs)
	return made


# Mixing

## Who plays what in each round: club to game.
static func _books(rounds: Array) -> Array:
	var made: Array = []
	for games: Array in rounds:
		var one := {}
		for game: Array in games:
			one[game[0]] = game
			one[game[1]] = game
		made.append(one)
	return made


## How bad a club's rounds look around one of them: the same opponent again too soon, or too long at home or away.
static func _pain(books: Array, club: Club, at: int, gap: int, row: int) -> float:
	var sum := 0.0
	for k in range(maxi(at, 0), mini(at + maxi(gap, row) + 1, books.size())):
		var game: Variant = books[k].get(club)
		if game == null:
			continue
		var other: Club = game[1] if game[0] == club else game[0]
		for back in range(1, mini(gap, k) + 1):
			var before: Variant = books[k - back].get(club)
			if before != null and other in before:
				sum += 3.0 * (gap + 1 - back)
		var long := 1
		while long < row + 2 and k - long >= 0 and books[k - long].get(club) != null and (books[k - long][club][0] == club) == (game[0] == club):
			long += 1
		sum += 2.0 * pow(maxf(long + 1 - row, 0.0), 2.0)
	return sum


## Swaps chains of games between two rounds. Everybody still plays once a round.
static func blend(w: World, rounds: Array, fixed: Array, gap: int, row: int, tries: int) -> void:
	var books := _books(rounds)
	var open := range(rounds.size()).filter(func(i: int) -> bool: return not i in fixed)
	for attempt in tries:
		var i: int = open[w.rng.randi_range(0, open.size() - 1)]
		var j: int = open[w.rng.randi_range(0, open.size() - 1)]
		if i == j or books[i].is_empty() or books[j].is_empty():
			continue
		var first: Club = books[i].keys()[w.rng.randi_range(0, books[i].size() - 1)]
		var chain := {first: true}
		var ask: Array = [first]
		while not ask.is_empty():
			var club: Club = ask.pop_back()
			for k: int in [i, j]:
				var game: Variant = books[k].get(club)
				if game != null:
					for other: Club in [game[0], game[1]]:
						if not chain.has(other):
							chain[other] = true
							ask.append(other)
		var turn := func() -> void:
			for club: Club in chain:
				var kept: Variant = books[i].get(club)
				books[i][club] = books[j].get(club)
				books[j][club] = kept
		var pain := func() -> float:
			var sum := 0.0
			for club: Club in chain:
				sum += _pain(books, club, i, gap, row) + _pain(books, club, j, gap, row)
			return sum
		var before: float = pain.call()
		turn.call()
		if pain.call() > before:
			turn.call()
	for i in rounds.size():
		var seen := {}
		for club: Club in books[i]:
			if books[i][club] != null:
				seen[books[i][club]] = true
		rounds[i] = seen.keys()


# Football

## 17 games in 18 weeks: the division twice, one other division of the conference, one of the other conference,
## two clubs that finished in the same place, and one more of those from the other conference.
static func football(w: World) -> void:
	var names := w.divisions()
	var teams: Array = []
	for group in 2:
		teams.append([])
		for division in names:
			var own: Array = w.clubs.filter(func(club: Club) -> bool: return club.group == group and club.division == division)
			own.sort_custom(func(a: Club, b: Club) -> bool: return int(w.places.get(a, 0)) < int(w.places.get(b, 0)) if w.places.get(a, 0) != w.places.get(b, 0) else a.overall > b.overall)
			teams[group].append(own)
	var y := w.year
	var others: Array = [[[0, 1], [2, 3]], [[0, 2], [1, 3]], [[0, 3], [1, 2]]]
	var rivals: Array = []
	for number in 6:
		rivals.append([])
	var rest: Array = []
	for number in 11:
		rest.append([])
	var all_four := func(one: Array, two: Array, from: int) -> void:
		for k in 4:
			for i in 4:
				var pair: Array = [one[i], two[(i + k) % 4]]
				if (i / 2 + k + y / 3) % 2:
					pair.reverse()
				rest[from + k].append(pair)
	for group in 2:
		for own: Array in teams[group]:
			var made := circle(mixed(w, own), 3)
			for number in 3:
				for pair: Array in made[number]:
					rivals[number].append(pair)
					rivals[number + 3].append([pair[1], pair[0]])
		for pair: Array in others[y % 3]:
			all_four.call(teams[group][pair[0]], teams[group][pair[1]], 0)
		# The other two divisions, same place: one at home, one away.
		var one: Array = others[(y + 1) % 3]
		var two: Array = others[(y + 2) % 3]
		var partner := func(list: Array, d: int) -> int:
			for pair: Array in list:
				if d in pair:
					return pair[1] if pair[0] == d else pair[0]
			return 0
		var d := 0
		for number in 4:
			var next: int = partner.call(one if number % 2 == 0 else two, d)
			for i in 4:
				var pair: Array = [teams[group][d][i], teams[group][next][i]]
				if (i + y) % 2:
					pair.reverse()
				rest[8 + number % 2].append(pair)
			d = next
	for d in 4:
		all_four.call(teams[0][d], teams[1][(d + y) % 4], 4)
		for i in 4:
			var pair: Array = [teams[0][d][i], teams[1][(d + y + 2) % 4][i]]
			if y % 2:
				pair.reverse()
			rest[10].append(pair)
	# Division games in the last week, the others all over the season.
	var rounds: Array = []
	rounds.resize(18)
	var empty := w.rng.randi_range(REST[0] + 1, REST[1] - 1)
	rounds[empty] = []
	rounds[17] = rivals[5]
	var early := mixed(w, range(1, 8).filter(func(i: int) -> bool: return i != empty))
	var late := mixed(w, range(9, 17).filter(func(i: int) -> bool: return i != empty))
	rounds[early[0]] = rivals[0]
	rounds[early[1]] = rivals[1]
	rounds[early[2]] = rivals[2]
	rounds[late[0]] = rivals[3]
	rounds[late[1]] = rivals[4]
	rest = mixed(w, rest)
	for i in 18:
		if rounds[i] == null:
			rounds[i] = rest.pop_back()
	blend(w, rounds, [empty, 17], 3, 3, 1100)
	_rests(w, rounds, empty)
	_weeknights(w, rounds)


## Two or four clubs rest in most of the middle weeks: their games move into the empty one.
static func _rests(w: World, rounds: Array, empty: int) -> void:
	var weeks := range(REST[0], REST[1] + 1).filter(func(i: int) -> bool: return i != empty)
	for attempt in 200:
		var counts := mixed(w, [1, 1, 1, 1, 1, 2, 2, 2, 2])
		var used := {}
		var moved: Array = []
		for k in weeks.size():
			for game: Array in mixed(w, rounds[weeks[k]]):
				if counts[k] == 0:
					break
				var close := false
				for near: int in [empty - 1, empty + 1]:
					close = close or near != weeks[k] and (rounds[near] as Array).any(func(other: Array) -> bool: return game[0] in other and game[1] in other)
				if not used.has(game[0]) and not used.has(game[1]) and (not close or attempt > 150):
					used[game[0]] = true
					used[game[1]] = true
					moved.append([weeks[k], game])
					counts[k] -= 1
		if moved.size() == 13:
			for row: Array in moved:
				rounds[row[0]].erase(row[1])
				rounds[empty].append(row[1])
			return


## A game on Thursday and one on Monday, three on Thanksgiving, and Sunday for everybody else. Day 0 is a Thursday.
static func _weeknights(w: World, rounds: Array) -> void:
	var thursdays := {}
	var monday := {}
	for number in rounds.size():
		var left := mixed(w, rounds[number])
		var after := {}
		var many := 3 if number == THANKSGIVING else (0 if number == 17 else 1)
		left.sort_custom(func(a: Array, b: Array) -> bool: return _tired(a, thursdays, monday) < _tired(b, thursdays, monday))
		for i in left.size():
			var game: Array = left[i]
			var day := 3
			if i < many:
				day = 0
				for club: Club in game:
					thursdays[club] = int(thursdays.get(club, 0)) + 1
			elif i == left.size() - 1 and number < 17:
				day = 4
				for club: Club in game:
					after[club] = true
			elif number == 17 and i < 2:
				day = 2
			w._add(game[0], game[1], number * 7 + day)
		monday = after


static func _tired(game: Array, thursdays: Dictionary, monday: Dictionary) -> int:
	return int(thursdays.get(game[0], 0)) + int(thursdays.get(game[1], 0)) + (20 if monday.has(game[0]) or monday.has(game[1]) else 0)


# Baseball

## 162 games in 52 series: 13 against everybody in the division, 6 or 7 against the rest of the league,
## 3 against everybody in the other league and 6 against the rival there.
static func baseball(w: World) -> void:
	var names := w.divisions()
	var one: Array = []
	var two: Array = []
	for division in names:
		one.append_array(w.clubs.filter(func(club: Club) -> bool: return club.group == 0 and club.division == division))
		two.append_array(w.clubs.filter(func(club: Club) -> bool: return club.group == 1 and club.division == division))
	# two[i] is the rival of one[i].
	var ordered: Array = []
	for i in one.size():
		var rival := w.by_id(RIVALS.get(one[i].id, ""))
		ordered.append(rival if rival in two else null)
	if ordered.has(null) or range(15).any(func(i: int) -> bool: return ordered[i].division != one[i].division or ordered.count(ordered[i]) > 1):
		ordered = two
	two = ordered
	var y := w.year
	var rounds: Array = []
	var at := {}
	for i in 15:
		at[one[i]] = i
		at[two[i]] = i
	# Everybody in the league twice. The club left over meets one from the other league.
	var turn: Array = mixed(w, range(1, 15))
	var across := func(i: int, shift: int, number: int) -> Array:
		return [one[i], two[(i + shift) % 15], 3] if number % 2 == 0 else [two[(i + shift) % 15], one[i], 3]
	var used := 0
	for time in 2:
		var order := mixed(w, range(15))
		var rests: Array = []
		var first := circle(order.map(func(i: int) -> Club: return one[i]), 15, rests)
		var second := circle(order.map(func(i: int) -> Club: return two[i]), 15)
		# The second league rests a fixed number of places behind the first.
		var shift: int = turn[used]
		var place := {}
		for i in 15:
			place[two[i]] = two[(i + shift) % 15]
		for number in 15:
			var games: Array = []
			for pair: Array in first[number]:
				games.append([pair[0], pair[1]])
			for pair: Array in second[number]:
				games.append([place[pair[0]], place[pair[1]]])
			games.append(across.call(at[rests[number]], shift, used))
			rounds.append(games)
		used += 1
	# The division twice more, with the rivals for those left over.
	for time in 2:
		var rests: Array = []
		var parts: Array = []
		var order := mixed(w, range(5))
		for d in 3:
			parts.append(circle(order.map(func(i: int) -> Club: return one[d * 5 + i]), 5, rests))
			parts.append(circle(order.map(func(i: int) -> Club: return two[d * 5 + i]), 5))
		for number in 5:
			var games: Array = []
			for part: Array in parts:
				for pair: Array in part[number]:
					games.append([pair[0], pair[1]])
			for d in 3:
				games.append(across.call(at[rests[d * 5 + number]], 0, time + y))
			rounds.append(games)
	while used < 14:
		var games: Array = []
		for i in 15:
			games.append(across.call(i, turn[used], used))
		rounds.append(games)
		used += 1
	_hosts(w, rounds, at, y)
	rounds = mixed(w, rounds)
	blend(w, rounds, [], 3, 3, 1500)
	# The players may not work more than twenty days in a row. One doubleheader a year is fine when nothing else fits, like in real life.
	var best: Array = []
	var least := 999
	for attempt in 60:
		w.games.clear()
		_series_days(w, rounds.map(func(games: Array) -> Array: return games.map(func(game: Array) -> Array: return game.duplicate())))
		_days_off(w)
		var wrong := _too_much(w)
		if wrong < least:
			least = wrong
			best = w.games.duplicate()
		if least <= (0 if attempt < 8 else 1):
			break
		if attempt % 6 == 5:
			rounds = mixed(w, rounds)
			blend(w, rounds, [], 3, 3, 1000)
	w.games.assign(best)


## Who has played more than twenty days in a row gets Monday or Thursday off, if both clubs have the room.
static func _days_off(w: World) -> void:
	var days := {}
	var series := {}
	for game: Dictionary in w.games:
		for club: Club in [game["home"], game["away"]]:
			if not days.has(club):
				days[club] = {}
				series[club] = []
			days[club][game["day"]] = int(days[club].get(game["day"], 0)) + 1
		var row: Array = series[game["home"]]
		if row.is_empty() or row[-1][0]["away"] != game["away"] or int(game["day"]) - int(row[-1][-1]["day"]) > 1:
			row = [game]
			series[game["home"]].append(row)
			series[game["away"]].append(row)
		else:
			(row[-1] as Array).append(game)
	var over := func(club: Club) -> int:
		var row := 0
		var sum := 0
		for day in range(-1, 190):
			row = row + 1 if days[club].has(day) else 0
			sum += int(row > 20)
		return sum
	for turn in 12:
		var left := 0
		for club: Club in days:
			left += int(over.call(club) > 0)
			for games: Array in series[club]:
				if over.call(club) == 0:
					break
				var first := int(games[0]["day"])
				if games.size() != 3 or not posmod(first, 7) in [3, 4]:
					continue
				var by := 1 if posmod(first, 7) == 3 else -1
				var away: Club = games[0]["away"]
				var home: Club = games[0]["home"]
				var new_day := first + 3 if by == 1 else first - 1
				var old_day := first if by == 1 else first + 2
				if days[home].has(new_day) or days[away].has(new_day):
					continue
				var before: int = over.call(home) + over.call(away)
				for one: Club in [home, away]:
					days[one].erase(old_day)
					days[one][new_day] = 1
				if over.call(home) + over.call(away) <= before:
					for game: Dictionary in games:
						game["day"] = int(game["day"]) + by
				else:
					for one: Club in [home, away]:
						days[one].erase(new_day)
						days[one][old_day] = 1
		if left == 0:
			return


## What is wrong with a schedule: 1 for a day with two games, 20 for a club with too many days in a row.
static func _too_much(w: World) -> int:
	var days := {}
	var wrong := 0
	for game in w.games:
		for club: Club in [game["home"], game["away"]]:
			if not days.has(club):
				days[club] = {}
			wrong += int(club == game["home"] and days[club].has(game["day"]))
			days[club][game["day"]] = true
	for club: Club in days:
		var row := 0
		var most := 0
		for day in range(-1, 190):
			row = row + 1 if days[club].has(day) else 0
			most = maxi(most, row)
		wrong += 20 * int(most > 20)
	return wrong


## Shares out who is at home, and which series has a fourth game.
static func _hosts(w: World, rounds: Array, at: Dictionary, y: int) -> void:
	var met := {}
	for games: Array in rounds:
		for game: Array in games:
			if game.size() > 2:
				continue
			var a: Club = game[0]
			var b: Club = game[1]
			if a.id > b.id:
				a = game[1]
				b = game[0]
			var key := a.id + b.id
			var number := int(met.get(key, 0))
			met[key] = number + 1
			game[0] = a if (number + y) % 2 == 0 else b
			game[1] = b if (number + y) % 2 == 0 else a
			game.append(3)
	for i in 30:
		var club: Club = at.keys()[i]
		for j in 30:
			var other: Club = at.keys()[j]
			if club == other or club.group != other.group:
				continue
			var p: int = at[club] % 5
			var q: int = at[other] % 5
			var d: int = at[club] / 5
			var e: int = at[other] / 5
			# In the division he has one game more at home against two of the four, outside of it against one club of ten.
			if d == e and (q - p + 5) % 5 in ([1, 2] if y % 2 else [3, 4]) or d != e and (p + y) % 5 == q and (e - d + 3) % 3 == (1 if y % 2 else 2):
				met["4" + club.id + other.id] = true
	for games: Array in rounds:
		for game: Array in games:
			if met.has("4" + game[0].id + game[1].id):
				game[2] = 34


## Weekends from Friday to Sunday, the others from Monday or Tuesday on. Day 0 is a Friday.
static func _series_days(w: World, rounds: Array) -> void:
	# Half weeks: even ones are weekends. A series: [home, away, games, half week, 6 if it starts on Thursday, its number]
	var where := {}
	var long := {}
	var number := 0
	for i in rounds.size():
		var half := i if i < BREAK else i + 1
		for game: Array in rounds[i]:
			game.append(half)
			game.append(-1)
			number += 1
			game.append(number)
			for k in 2:
				where[[game[k], half]] = game
			if game[2] == 34:
				game[2] = 3
				var key: String = game[0].id + game[1].id
				if not long.has(key):
					long[key] = []
				long[key].append(game)
	# What is asked of a series in the middle of a week: 1 Monday to Wednesday, 2 Tuesday to Thursday, 3 all four days.
	# A fourth game fills a club's whole week, so two of those rarely follow each other. Whoever is in the way moves again.
	var asked := {}
	var full := {}
	var kept := {}
	var ask := mixed(w, long.keys())
	for attempt in 6000:
		if ask.is_empty():
			break
		var key: String = ask.pop_front()
		var best: Array = []
		var least := 99
		for game: Array in long[key]:
			var half: int = game[3]
			for way: Array in ([[half, 3]] if half % 2 else [[half - 1, 1], [half + 1, 2]]):
				if way[0] < 0 or way[0] > 52:
					continue
				var blocks := {}
				var close := 0
				for k in 2:
					if full.has([game[k], way[0]]):
						blocks[full[[game[k], way[0]]]] = true
					close += int(full.has([game[k], way[0] - 2])) + int(full.has([game[k], way[0] + 2]))
					close += 3 * (int(full.has([game[k], way[0] - 2]) and full.has([game[k], way[0] + 2])) + int(full.has([game[k], way[0] - 2]) and full.has([game[k], way[0] - 4])) + int(full.has([game[k], way[0] + 2]) and full.has([game[k], way[0] + 4])))
					var other: Variant = where.get([game[k], way[0]])
					if other != null:
						for one: Array in asked.get(other[5], []):
							if one[0] != way[1]:
								blocks[one[1]] = true
				var cost := blocks.size() * 4 + close * (4 if attempt < 400 else 2) + w.rng.randi_range(0, 3)
				if cost < least:
					least = cost
					best = [game, way, blocks]
		for other: String in best[2]:
			var row: Array = kept[other]
			for spot: Array in row[2]:
				full.erase(spot)
			for id: int in row[3]:
				asked[id] = (asked[id] as Array).filter(func(one: Array) -> bool: return one[1] != other)
			kept.erase(other)
			ask.append(other)
		var spots: Array = []
		var ids: Array = []
		for k in 2:
			var spot := [best[0][k], best[1][0]]
			full[spot] = key
			spots.append(spot)
			var other: Variant = where.get(spot)
			if other != null and not other[5] in ids:
				if not asked.has(other[5]):
					asked[other[5]] = []
				asked[other[5]].append([best[1][1], key])
				ids.append(other[5])
		kept[key] = [best[0], best[1][1], spots, ids]
	for key: String in kept:
		var game: Array = kept[key][0]
		game[2] = 4
		if kept[key][1] == 1:
			game[4] = 6
		long[key] = []
	# What is left gets a day with two games.
	var double := {}
	for key: String in long:
		if not long[key].is_empty():
			double[long[key][0][5]] = true
	for games: Array in rounds:
		for game: Array in games:
			var half: int = game[3]
			var week := half / 2 * 7
			var day := week
			var says: int = 0 if (asked.get(game[5], []) as Array).is_empty() else asked[game[5]][0][0]
			# After a full week Monday is off, before one it is Thursday.
			var rest := 0
			for k in 2:
				rest += int(full.has([game[k], half + 2])) - int(full.has([game[k], half - 2]))
			if half % 2:
				day = week + 3 + (0 if says in [1, 3] else (1 if says == 2 or w.rng.randf() + rest < 0.6 else 0))
			elif game[4] == 6:
				day = week - 1
			w._add(game[0], game[1], day, game[2])
			if double.has(game[5]):
				w._add(game[0], game[1], day + 1)
				w.games[-1]["series"] = 3


# Basketball

## How many games each weekday likes to have, from Sunday.
const NIGHTS: Array[float] = [1.0, 1.1, 0.8, 1.4, 0.45, 1.4, 1.05]
## What is asked for: about this many games on the day after another one, and never more than sixteen.
const BACK_TO_BACK := 13


## 82 games from a Tuesday in October to a Sunday in April. 4 against everybody in the division and six others of the conference,
## 3 against the last four, 2 against the other conference. Two of the 82 wait until the cup groups are over, see Hoops.cup().
## The other 80 are rounds of two days in which everybody plays once, so nobody ever plays three days in a row or four times in five.
static func basketball(w: World) -> void:
	# teams[conference][division * 5 + place]
	var teams: Array = []
	for group in 2:
		var own: Array = []
		for division in w.divisions(group):
			own.append_array(w.clubs.filter(func(club: Club) -> bool: return club.group == group and club.division == division))
		teams.append(own)
	var rounds: Array = []
	var open := {}
	for a: Club in teams[0]:
		open[a] = {}
		for b: Club in teams[1]:
			open[a][b] = 2
	var cross := func(a: Club, b: Club) -> Array:
		open[a][b] -= 1
		return [a, b]
	# Fifteen ways to pair the conferences up, by division and place. None is used twice.
	var ways := mixed(w, range(15))
	var other := func(i: int, way: int) -> int: return (i / 5 + way / 5) % 3 * 5 + (i + way) % 5
	# The whole conference, twice. With fifteen clubs one is left over in each, and those two meet.
	for time in 2:
		var order := mixed(w, range(15))
		var rests: Array = []
		var first := circle(order, 15, rests)
		var second := circle(order.map(func(i: int) -> int: return other.call(i, ways[time])), 15)
		for number in 15:
			var games: Array = first[number].map(func(pair: Array) -> Array: return [teams[0][pair[0]], teams[0][pair[1]]])
			games.append_array(second[number].map(func(pair: Array) -> Array: return [teams[1][pair[0]], teams[1][pair[1]]]))
			games.append(cross.call(teams[0][rests[number]], teams[1][other.call(rests[number], ways[time])]))
			rounds.append(games)
	# A third time by cup groups: first inside of them, then against the other two.
	var groups := Hoops.draw(w)
	var rests_of: Array = [[], []]
	for number in 5:
		rounds.append([])
	for group in 2:
		for k in 3:
			var rests: Array = []
			var parts := circle(range(5), 5, rests)
			rests_of[group].append(rests)
			for number in 5:
				for pair: Array in parts[number]:
					var home: bool = posmod(pair[1] - pair[0], 5) in [1, 2]
					rounds[30 + number].append([groups[group][k][pair[0 if home else 1]], groups[group][k][pair[1 if home else 0]], "group"])
	for number in 5:
		for k in 3:
			rounds[30 + number].append(cross.call(groups[0][k][rests_of[0][k][number]], groups[1][(k + 1) % 3][rests_of[1][(k + 1) % 3][number]]))
	for shift in 5:
		for k in 3:
			var games: Array = []
			for i in 5:
				for group in 2:
					games.append([groups[group][k][i], groups[group][(k + 1) % 3][(i + shift) % 5]])
				games.append(cross.call(groups[0][(k + 2) % 3][i], groups[1][(k + 2) % 3][(i + shift) % 5]))
			rounds.append(games)
	# The division a fourth time.
	var order := mixed(w, range(5))
	for number in 5:
		rounds.append([])
	for d in 3:
		var rests: Array = []
		var first := circle(order.map(func(i: int) -> int: return d * 5 + i), 5, rests)
		var second := circle(order.map(func(i: int) -> int: return other.call(d * 5 + i, ways[2])), 5)
		for number in 5:
			var games: Array = rounds[50 + number]
			for pair: Array in first[number]:
				games.append([teams[0][pair[0]], teams[0][pair[1]]])
			for pair: Array in second[number]:
				games.append([teams[1][pair[0]], teams[1][pair[1]]])
			games.append(cross.call(teams[0][rests[number]], teams[1][other.call(rests[number], ways[2])]))
	# Four others of the conference a fourth time, new ones every year.
	for time in 2:
		for d in 3:
			var games: Array = []
			for i in 5:
				for group in 2:
					# The same divisions are left over in both conferences.
					var own: int = (d + (ways[3 + time] / 5 if group else 0)) % 3
					games.append([teams[group][own * 5 + i], teams[group][(own + 1) % 3 * 5 + (i + w.year + time) % 5]])
				var alone := (d + 2) % 3 * 5 + i
				games.append(cross.call(teams[0][alone], teams[1][other.call(alone, ways[3 + time])]))
			rounds.append(games)
	# What is left of two games against everybody in the other conference.
	while rounds.size() < 80:
		var by := {}
		for a: Club in mixed(w, teams[0]):
			_match(w, a, open, by, {})
		rounds.append(by.keys().map(func(b: Club) -> Array: return cross.call(by[b], b)))
	_court_hosts(w, rounds, teams)
	_court_days(w, rounds, groups)


## Finds somebody for a whom he still has to meet, and moves others along if he must.
static func _match(w: World, a: Club, open: Dictionary, by: Dictionary, seen: Dictionary) -> bool:
	for b: Club in mixed(w, open[a].keys()):
		if open[a][b] <= 0 or seen.has(b):
			continue
		seen[b] = true
		if not by.has(b) or _match(w, by[b], open, by, seen):
			by[b] = a
			return true
	return false


## Forty at home for everybody. Who meets three times has the odd one at the club whose division comes first, turned round every year.
static func _court_hosts(w: World, rounds: Array, teams: Array) -> void:
	var met := {}
	for games: Array in rounds:
		for game: Array in games:
			var key := w._key(game[0], game[1])
			met[key] = int(met.get(key, 0)) + 1
	var spot := {}
	for side: Array in teams:
		for i in side.size():
			spot[side[i]] = i / 5
	# How often each still has to be the host against the other.
	var need := {}
	for side: Array in teams:
		for a: Club in side:
			for b: Club in w.clubs:
				if a != b:
					var many := int(met.get(w._key(a, b), 0))
					var first: bool = posmod(spot[b] - spot[a], 3) == (1 if w.year % 2 else 2)
					need[a.id + b.id] = many / 2 + (many % 2 if first else 0)
	for games: Array in rounds:
		for game: Array in games:
			if game.size() > 2:
				need[game[0].id + game[1].id] -= 1
	for games: Array in rounds:
		for game: Array in games:
			if game.size() > 2:
				continue
			var a: Club = game[0]
			var b: Club = game[1]
			var one: int = need[a.id + b.id]
			var two: int = need[b.id + a.id]
			if two > one or two == one and w.rng.randf() < 0.5:
				game[0] = b
				game[1] = a
			need[game[0].id + game[1].id] -= 1


## Puts the rounds on days. Day 0 is a Tuesday.
static func _court_days(w: World, rounds: Array, groups: Array) -> void:
	# Days nobody plays: Thanksgiving, Christmas Eve, five days around the all-star game, and some for the cup.
	var pairs: Array = []
	var half := -1
	var cup: Array = []
	var stars := 0
	var day := -1
	while pairs.size() < 82:
		day += 1
		var date := w.date_of(day)
		if date["month"] == 11 and date["weekday"] == 4 and int(date["day"]) in range(22, 29) or date["month"] == 12 and date["day"] == 24:
			continue
		if date["month"] == 2 and date["weekday"] == 5 and int(date["day"]) in range(13, 20):
			stars = 5
		if stars > 0:
			stars -= 1
			continue
		if half < 0:
			half = day
			continue
		pairs.append([half, day])
		half = -1
		# The quarterfinals of the cup in the second week of December, the semifinals right after, then two days for the final.
		if cup.is_empty() and date["month"] == 12 and int(date["day"]) >= 8:
			cup.append(pairs.pop_back())
			day += 1
			cup.append([day + 1, day + 2])
			day += 4
			cup.append(day)
			cup.append(cup[1][0] - 1)
			pairs.append([])
			pairs.append([])
	pairs = pairs.filter(func(pair: Array) -> bool: return not pair.is_empty())
	w.finals = {"stage": 0, "groups": groups, "days": cup}
	# Cup nights: four Fridays and a Tuesday in November.
	var nights := {}
	for number in pairs.size():
		for k in 2:
			var date := w.date_of(pairs[number][k])
			if date["month"] == 11 and int(date["day"]) > 1 and date["weekday"] == 5 and nights.size() < 4:
				nights[number] = k
	for number in pairs.size():
		for k in 2:
			var date := w.date_of(pairs[number][k])
			if date["month"] == 11 and int(date["day"]) > 9 and date["weekday"] == 2 and nights.size() < 5 and not nights.has(number):
				nights[number] = k
	var play := mixed(w, rounds.slice(0, 30) + rounds.slice(35))
	var five := mixed(w, rounds.slice(30, 35))
	var order: Array = []
	for number in 80:
		order.append(five.pop_back() if nights.has(number) else play.pop_back())
	blend(w, order, nights.keys(), 4, 4, 1600)
	# Which of the two days: as few games on the day after another as the pros have, and more on the nights people like.
	var at := {}
	for club in w.clubs:
		var row := PackedInt32Array()
		row.resize(80)
		at[club] = row
	var last := order.size() - 1
	for number in order.size():
		for game: Array in order[number]:
			var k: int = nights[number] if nights.has(number) else (1 if number == last else w.rng.randi_range(0, 1))
			at[game[0]][number] = pairs[number][k]
			at[game[1]][number] = pairs[number][k]
	var tight := func(club: Club) -> int:
		var row: PackedInt32Array = at[club]
		var many := 0
		for i in range(1, 80):
			many += int(row[i] - row[i - 1] == 1)
		return many
	for sweep in 5:
		var count := {}
		for club in w.clubs:
			count[club] = tight.call(club)
		for number in last:
			if nights.has(number):
				continue
			var like: Array = pairs[number].map(func(one: int) -> float: return NIGHTS[w.date_of(one)["weekday"]])
			var wanted: float = order[number].size() * like[0] / (like[0] + like[1])
			var early := 0
			for game: Array in order[number]:
				early += int(at[game[0]][number] == pairs[number][0])
			for game: Array in order[number]:
				var now: int = 0 if at[game[0]][number] == pairs[number][0] else 1
				var gain := 0.0
				var more: Array = [0, 0]
				for k in 2:
					var row: PackedInt32Array = at[game[k]]
					for way in 2:
						var on: int = pairs[number][way]
						more[k] += (int(number > 0 and on - row[number - 1] == 1) + int(row[number + 1] - on == 1)) * (1 if way != now else -1)
					var many: int = count[game[k]]
					gain += pow(many - BACK_TO_BACK, 2) - pow(many + more[k] - BACK_TO_BACK, 2)
				var step := -1 if now == 0 else 1
				gain += (pow(early - wanted, 2) - pow(early + step - wanted, 2)) * 0.35
				if gain > 0:
					for k in 2:
						at[game[k]][number] = pairs[number][1 - now]
						count[game[k]] += more[k]
					early += step
	for number in order.size():
		for game: Array in order[number]:
			w._add(game[0], game[1], at[game[0]][number])
			if game.size() > 2:
				w.games[-1]["cup"] = "group"
