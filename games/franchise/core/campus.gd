class_name Campus
extends RefCounted
## What only college leagues have: conferences of any size, two series in football, the big tournaments and the bowls.

const BOWLS: Array[String] = ["DECENT BUY Clearance Bowl", "PITY CITY Party Bowl", "LUCKY GUY Bowl", "SAMESONG Exploding Bowl", "Gas Station Sushi Bowl", "Mild Wings Bowl", "Extended Warranty Bowl", "Lawn Mower Bowl", "Discount Tire Fire Bowl", "Airport Parking Bowl", "Half Eaten Peach Bowl", "Lukewarm Queso Bowl", "Dollar Store Poinsettia Bowl", "Mattress Outlet Bowl", "Potato Bowl", "Mayonnaise Bath Bowl", "Payday Loan Liberty Bowl", "Timeshare Beach Bowl", "Used Boat Bowl", "Frozen Lasagna Bowl", "Car Wash Bowl", "Pawn Shop Gold Bowl", "Storage Unit Bowl", "Pool Noodle Bowl", "Free Tote Bag Bowl", "Leaf Blower Bowl", "Drive-Thru Speaker Bowl", "Cruise Buffet Bowl", "Outlet Mall Bowl", "Expired Coupon Bowl", "Truck Stop Coffee Bowl", "Sunscreen Bowl", "Motel Ice Machine Bowl", "Parking Ticket Bowl", "Laundromat Bowl", "Sunday Brunch Bowl", "Spare Key Bowl", "Fireworks Tent Bowl"]


## Which of the two football series a school plays in. Everything else has one.
static func series_of(w: World, club: Club) -> int:
	return w.series[club.group] if club.group < w.series.size() else 0


static func many_series(w: World) -> int:
	return w.series_names.size() if w.college and w.series.has(1) else 1


## Everybody who plays for the same title as the user.
static func mates(w: World) -> Array[Club]:
	if many_series(w) == 1:
		return w.clubs
	var mine := series_of(w, w.user)
	return w.clubs.filter(func(club: Club) -> bool: return series_of(w, club) == mine)


# The schedule

static func schedule(w: World) -> void:
	if w.sport == Sport.FOOTBALL:
		_autumn(w)
	else:
		_spring(w)


## Everybody's place in the circle stays the same for years, so rivals stay rivals.
static func _circle(w: World, group: int) -> Array:
	var own: Array = w.clubs.filter(func(club: Club) -> bool: return club.group == group)
	own.sort_custom(func(a: Club, b: Club) -> bool: return hash(a.id + w.title) < hash(b.id + w.title))
	return own


## The rounds of one conference this year: three opponents that never change, the others take turns. The rival comes last.
static func _conference(w: World, group: int, many: int) -> Array:
	var own := _circle(w, group)
	var wanted := many
	if own.size() % 2 and many < own.size() - 1 and w.sport == Sport.FOOTBALL:
		# Somebody rests in every round, so there is one more round, and those who never rest lose a game.
		many += 1
	var once := own.size() - 1 + own.size() % 2
	var all := Calendar.circle(own, once)
	var rounds: Array = []
	if many >= once:
		for i in many:
			rounds.append((all[i % once] as Array).map(func(pair: Array) -> Array: return [pair[i / once % 2], pair[1 - i / once % 2]]))
	else:
		var always := mini(3, many)
		var turns := once - always
		for i in many - always:
			rounds.append(all[always + (w.year * (many - always) + i) % turns])
		for i in always:
			rounds.append(all[i])
	if many > wanted:
		var most := {}
		for pairs: Array in rounds:
			for pair: Array in pairs:
				for club: Club in pair:
					most[club] = int(most.get(club, 0)) + 1
		var best: Array = []
		for attempt in 300:
			var over: Array = Calendar.mixed(w, own.filter(func(club: Club) -> bool: return most[club] > wanted))
			var out: Array = []
			for pairs: Array in Calendar.mixed(w, rounds.slice(0, -1)):
				for pair: Array in Calendar.mixed(w, pairs):
					if pair[0] in over and pair[1] in over:
						over.erase(pair[0])
						over.erase(pair[1])
						out.append(pair)
			# The one left over gives up a game against somebody who has just enough.
			for pairs: Array in rounds.slice(0, -1):
				for pair: Array in pairs:
					if over.size() == 1 and over[0] in pair and not pair in out and not out.any(func(other: Array) -> bool: return pair[0] in other and pair[1] in other):
						over.clear()
						out.append(pair)
			if over.is_empty() and (best.is_empty() or out.size() < best.size()):
				best = out
		rounds = rounds.map(func(pairs: Array) -> Array: return pairs.filter(func(pair: Array) -> bool: return not pair in best))
	var last: Variant = rounds.pop_back()
	var order := rounds
	var least := INF
	for attempt in 40:
		var tried := Calendar.mixed(w, rounds)
		var sum := 0.0
		var row := {}
		for pairs: Array in tried + [last]:
			for pair: Array in pairs:
				row[pair[0]] = maxi(int(row.get(pair[0], 0)), 0) + 1
				row[pair[1]] = mini(int(row.get(pair[1], 0)), 0) - 1
				sum += pow(maxf(row[pair[0]] - 2, 0), 2) + pow(maxf(-row[pair[1]] - 2, 0), 2)
		if sum < least:
			least = sum
			order = tried
	rounds = order
	rounds.append(last)
	# Who was at home last year goes away this year, and nobody has two more at home than away.
	var home := {}
	for pairs: Array in rounds:
		for i in pairs.size():
			var pair: Array = pairs[i].duplicate()
			if w.year % 2:
				pair.reverse()
			pairs[i] = pair
			home[pair[0]] = int(home.get(pair[0], 0)) + 1
			home[pair[1]] = int(home.get(pair[1], 0)) - 1
	for attempt in 30:
		var better := false
		for pairs: Array in rounds:
			for pair: Array in pairs:
				if home[pair[0]] - home[pair[1]] > 2 or home[pair[0]] - home[pair[1]] == 2 and w.rng.randf() < 0.3:
					home[pair[0]] -= 2
					home[pair[1]] += 2
					pair.reverse()
					better = true
		if not better:
			break
	return rounds


## Fourteen weeks, twelve games: eight or nine in the conference and the rest against others.
## Big conferences meet at least one other big one. Nobody plays more than one school from the smaller series.
static func _autumn(w: World) -> void:
	for attempt in 12:
		w.games.clear()
		if _try_autumn(w) == 0:
			return


## Gives back how many games are missing.
static func _try_autumn(w: World) -> int:
	var need := {}
	var free: Array = []
	for number in 14:
		free.append({})
		for club in w.clubs:
			free[number][club] = true
	var home := {}
	for club in w.clubs:
		need[club] = 12
		home[club] = 0
	for group in w.groups.size():
		var own := w.clubs.filter(func(club: Club) -> bool: return club.group == group)
		if own.size() < 4:
			continue
		var once := own.size() - 1 + own.size() % 2
		var many := mini(w.conference_games[group] if group < w.conference_games.size() else 8, once)
		var when := range(3, 14)
		while when.size() > many:
			when.remove_at(w.rng.randi_range(1, when.size() - 2))
		var rounds := _conference(w, group, many)
		while when.size() < rounds.size():
			when = range(14 - rounds.size(), 14)
		many = rounds.size()
		# Small conferences play on weeknights in November, when nobody else does.
		var nights := w.groups[group] == "The Big Snack"
		for i in many:
			for pair: Array in rounds[i]:
				var day := 2
				if nights and when[i] in [9, 10, 11]:
					day = 5 + w.rng.randi_range(0, 1)
				elif w.rng.randf() < 0.05:
					day = 1
				w._add(pair[0], pair[1], when[i] * 7 + day)
				home[pair[0]] += 1
				for club: Club in pair:
					need[club] -= 1
					free[when[i]].erase(club)
	var made: Array = []
	var met := {}
	var small := {}
	var big := func(club: Club) -> bool: return club.group < w.conference_games.size() and w.conference_games[club.group] >= 9 or own_way(w, club)
	var may := func(a: Club, b: Club) -> bool:
		if a.group == b.group and not own_way(w, a) or a == b or met.has(w._key(a, b)):
			return false
		var one := series_of(w, a)
		return one == series_of(w, b) or int(small.get(a, 0)) < 1 + one and int(small.get(b, 0)) < 1 + series_of(w, b)
	var put := func(a: Club, b: Club, number: int, sign: int) -> void:
		need[a] -= sign
		need[b] -= sign
		if sign > 0:
			met[w._key(a, b)] = true
			free[number].erase(a)
			free[number].erase(b)
			made.append([a, b, number])
		else:
			met.erase(w._key(a, b))
			free[number][a] = true
			free[number][b] = true
		if series_of(w, a) != series_of(w, b):
			small[a] = int(small.get(a, 0)) + sign
			small[b] = int(small.get(b, 0)) + sign
	var fill := func(ones: Array, others: Array, least: int) -> void:
		for one: Club in Calendar.mixed(w, ones):
			if need[one] <= least:
				continue
			var found := false
			for other: Club in Calendar.mixed(w, others):
				if need[other] <= 0 or not may.call(one, other):
					continue
				for number: int in Calendar.mixed(w, range(14)):
					if free[number].has(one) and free[number].has(other):
						put.call(one, other, number, 1)
						found = true
						break
				if found:
					break
	var strong := w.clubs.filter(big)
	var paired := {}
	strong.sort_custom(func(a: Club, b: Club) -> bool: return need[a] < need[b])
	for one: Club in strong:
		if paired.has(one):
			continue
		var before := made.size()
		fill.call([one], strong.filter(func(other: Club) -> bool: return not paired.has(other)), 0)
		if made.size() == before:
			fill.call([one], strong, 0)
		if made.size() > before:
			paired[made[-1][0]] = true
			paired[made[-1][1]] = true
	var little := w.clubs.filter(func(club: Club) -> bool: return series_of(w, club) == 1)
	var large := w.clubs.filter(func(club: Club) -> bool: return series_of(w, club) == 0)
	fill.call(little, large, 0)
	fill.call(little, large, 0)
	for time in 6:
		fill.call(little, little, 0)
	for time in 8:
		var hungry := w.clubs.filter(func(club: Club) -> bool: return need[club] > 0)
		hungry.sort_custom(func(a: Club, b: Club) -> bool: return need[a] > need[b])
		fill.call(hungry, hungry, 0)
	# Two schools that still miss a game step into a game of two others.
	for time in 150:
		var hungry := Calendar.mixed(w, w.clubs.filter(func(club: Club) -> bool: return need[club] > 0))
		if hungry.size() < 1:
			break
		var a: Club = hungry[0]
		var b: Club = hungry[1] if hungry.size() > 1 else a
		if a == b and need[a] < 2:
			break
		for game: Array in Calendar.mixed(w, made):
			var c: Club = game[0]
			var d: Club = game[1]
			if a in game or b in game:
				continue
			put.call(c, d, game[2], -1)
			var done := false
			if may.call(a, c) and may.call(b, d):
				for number: int in range(14):
					if free[number].has(a) and free[number].has(c):
						for other: int in range(14):
							if free[other].has(b) and free[other].has(d) and not (other == number and a == b):
								made.erase(game)
								put.call(a, c, number, 1)
								if may.call(b, d):
									put.call(b, d, other, 1)
								done = true
								break
					if done:
						break
			if done:
				break
			made.erase(game)
			put.call(c, d, game[2], 1)
	# The bigger school hosts, and everybody has at least five games at home.
	for game: Array in made:
		var a: Club = game[0]
		var b: Club = game[1]
		var turn := w.rng.randf() < 0.5 + clampf((a.level - b.level) * 0.03, -0.45, 0.45)
		if series_of(w, a) != series_of(w, b):
			turn = series_of(w, a) < series_of(w, b)
		if not turn:
			game[0] = b
			game[1] = a
		home[game[0]] += 1
	for time in 20:
		var changed := false
		for game: Array in Calendar.mixed(w, made):
			if series_of(w, game[0]) == series_of(w, game[1]) and (home[game[1]] < 5 and home[game[0]] > 5 or home[game[0]] > 7):
				home[game[0]] -= 1
				home[game[1]] += 1
				game.insert(0, game.pop_at(1))
				changed = true
		if not changed:
			break
	for game: Array in made:
		var day := 2
		if game[2] == 0 and w.rng.randf() < 0.3:
			day = [0, 0, 1, 1, 3, 4][w.rng.randi_range(0, 5)]
		w._add(game[0], game[1], game[2] * 7 + day)
	return need.values().reduce(func(sum: int, more: int) -> int: return sum + more, 0)


## Schools without a conference.
static func own_way(w: World, club: Club) -> bool:
	return w.groups[club.group] == "The Loners"


## Fourteen weekends of three games, the last ten in the conference, and a game every Tuesday: 56 at most.
static func _spring(w: World) -> void:
	var free: Array = []
	for number in 14:
		free.append({})
		for club in w.clubs:
			free[number][club] = true
	for group in w.groups.size():
		var own := w.clubs.filter(func(club: Club) -> bool: return club.group == group)
		var once := own.size() - 1 + own.size() % 2
		var many := mini(10, once if once >= 7 else once * 2)
		var rounds := _conference(w, group, many)
		for i in many:
			for pair: Array in rounds[i]:
				w._add(pair[0], pair[1], (14 - many + i) * 7, 3)
				for club: Club in pair:
					free[14 - many + i].erase(club)
	# Whoever has been away more often is at home. Big schools travel less.
	var home := {}
	for club in w.clubs:
		home[club] = (club.level - 70.0) * -0.12
	for game in w.games:
		home[game["home"]] += 0.5
		home[game["away"]] -= 0.5
	var host := func(pair: Array, day: int, many: int) -> void:
		if home[pair[0]] > home[pair[1]]:
			pair.reverse()
		home[pair[0]] += many * 0.5
		home[pair[1]] -= many * 0.5
		w._add(pair[0], pair[1], day, many)
	for number in 14:
		for pair: Array in _strangers(w, free[number].keys()):
			host.call(pair, number * 7, 3)
		# One week has a game on Tuesday and one on Wednesday, the last one has none.
		for pair: Array in _strangers(w, w.clubs):
			host.call(pair, number * 7 + 4 if number < 13 else 33, 1)


## Pairs schools of different conferences.
static func _strangers(w: World, list: Array) -> Array:
	var left := Calendar.mixed(w, list)
	var pairs: Array = []
	while left.size() > 1:
		var one: Club = left.pop_back()
		for i in range(left.size() - 1, -1, -1):
			if (left[i] as Club).group != one.group:
				pairs.append([one, left[i]])
				left.remove_at(i)
				break
	return pairs


## After the regular season: the two best of every big football conference play for its title,
## and the eight best of every baseball conference have a tournament. False when all of that is over.
static func finals(w: World) -> bool:
	var ball := w.sport == Sport.BASEBALL
	if w.finals.is_empty():
		for group in w.groups.size():
			var own := w.table(group)
			if own.size() >= 6 and series_of(w, own[0]) == 0:
				var top: Array = own.slice(0, 2 if not ball else (8 if own.size() >= 8 else 4))
				# Best against worst, so that the two best can only meet at the end.
				w.finals[group] = top if top.size() < 4 else ([0, 7, 3, 4, 1, 6, 2, 5] if top.size() == 8 else [0, 3, 1, 2]).map(func(i: int) -> Club: return top[i])
	else:
		for i in range(w.games.size() - 1, -1, -1):
			var game := w.games[i]
			if not game.has("title"):
				break
			var left: Array = w.finals[game["home"].group]
			left.erase(game["away"] if game["home_score"] > game["away_score"] else game["home"])
	var more := false
	var day := w.today + (1 if ball else 2)
	for group: int in w.finals:
		var left: Array = w.finals[group]
		if left.size() == 1:
			if not w.crowned.has(group):
				w.crowned[group] = left[0]
				if group == w.user.group or w.groups[group] in ["The Excess", "Big Tenure"]:
					w.tell("%s wins %s." % [left[0].full(), w.groups[group]])
			continue
		for i in left.size() / 2:
			w._add(left[i * 2], left[i * 2 + 1], day)
			w.games[-1]["title"] = true
			more = true
	return more


# The tournaments

## Who gets in, best first: the champions of the conferences, then the best of the rest.
static func field(w: World, series := 0) -> Array[Club]:
	var top := Season.by_power(w).filter(func(club: Club) -> bool: return series_of(w, club) == series)
	var many := 12 if top.size() > 40 else 8
	if w.sport == Sport.BASEBALL:
		many = 64 if top.size() >= 200 else 32
	var sure: Array[Club] = []
	for group in w.groups.size():
		var own := w.table(group)
		if own.size() >= 4 and series_of(w, own[0]) == series:
			sure.append(w.crowned.get(group, own[0]))
	sure.sort_custom(func(a: Club, b: Club) -> bool: return top.find(a) < top.find(b))
	if w.sport == Sport.FOOTBALL and series == 0:
		sure = sure.slice(0, 5)
	var places := many - sure.size()
	var inside := {}
	for club in sure:
		inside[club] = true
	for club: Club in top:
		if places > 0 and not inside.has(club):
			inside[club] = true
			places -= 1
	return top.filter(func(club: Club) -> bool: return inside.has(club))


## The first round for a field.
static func opening(top: Array[Club]) -> Array:
	var ties: Array = []
	var tie := func(a: int, b: int, seed_a: int, seed_b: int) -> void: ties.append(Season._tie(top[a], top[b], seed_a, seed_b, 1))
	match top.size():
		64, 32:
			var hosts := top.size() / 4
			for host: int in ([0, 15, 7, 8, 3, 12, 4, 11, 1, 14, 6, 9, 2, 13, 5, 10] if hosts == 16 else [0, 7, 3, 4, 1, 6, 2, 5]):
				tie.call(host, top.size() - 1 - host, 1, 4)
				tie.call(hosts * 2 - 1 - host, hosts * 2 + host, 2, 3)
		12:
			for pair: Array in [[7, 8], [4, 11], [6, 9], [5, 10]]:
				tie.call(pair[0], pair[1], pair[0] + 1, pair[1] + 1)
		_:
			for pair: Array in [[0, 7], [3, 4], [1, 6], [2, 5]]:
				tie.call(pair[0], pair[1], pair[0] + 1, pair[1] + 1)
	return ties


static func round_names(w: World, series: int, many: int) -> Array[String]:
	var names: Array[String] = []
	if w.sport == Sport.BASEBALL:
		names.assign(["Regionals", "Regional finals", "Super regionals", "First games in Bonmaha", "The last four in Bonmaha", "Bonmaha final"] if many == 64 else ["Regionals", "Regional finals", "Super regionals", "The last four in Bonmaha", "Bonmaha final"])
	elif series == 1:
		names.assign(["Quarterfinals", "Semifinals", "Bonster Champion Series final"])
	else:
		names.assign(["First round", "Quarterfinals", "Semifinals", "BonsterBowl" if not w.series.is_empty() else "National title"])
	return names


## Everybody else with six wins gets a bowl, as long as there are bowls.
static func bowls(w: World, inside: Array) -> Array:
	var good := Season.by_power(w).filter(func(club: Club) -> bool: return series_of(w, club) == 0 and not club in inside and club.won >= 6)
	var made: Array = []
	while good.size() > 1 and made.size() < BOWLS.size():
		var one: Club = good.pop_front()
		var at := 0
		for i in mini(6, good.size()):
			if good[i].group != one.group:
				at = i
				break
		var bowl := Season._tie(one, good.pop_at(at), 0, 0, 1)
		bowl["name"] = BOWLS[made.size()]
		made.append(bowl)
	return made


# Recruiting

## The schools he likes, best first, with how far each is along. Good players look at big schools.
static func suitors(w: World, man: Man, want: float) -> void:
	var schools: Array[Club] = []
	var near := func(club: Club, wide: float) -> float: return exp(-pow((club.level - want) / wide, 2))
	if w.rng.randf() < 0.05 + 0.32 * near.call(w.user, 13.0) and w.user != man.club:
		schools.append(w.user)
	var tries := 0
	while schools.size() < 6:
		tries += 1
		var club := w.clubs[w.rng.randi_range(0, w.clubs.size() - 1)]
		if not club in schools and club != man.club and club != w.user and w.rng.randf() < near.call(club, 8.0 + tries * 0.1):
			schools.append(club)
	for club in schools:
		man.interest.append({"club": club, "share": clampf(w.rng.randfn(30, 11), 5, 62)})
	man.interest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["share"] > b["share"])
