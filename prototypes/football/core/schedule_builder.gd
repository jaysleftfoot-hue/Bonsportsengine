class_name ScheduleBuilder
extends RefCounted
## Makes the regular season: games outside the conference from the holidays to February, then everyone in the conference twice.

## The games in a conference start on the Sunday week that has this day.
const CONFERENCE_START := 48
const WEEK := 7


static func build(league: League) -> Array[Fixture]:
	var made: Array[Fixture] = []
	_outside(league, made)
	for conference in league.conferences:
		_inside(league, league.teams_in(conference["id"]), made)
	made.sort_custom(func(a: Fixture, b: Fixture) -> bool: return a.day < b.day if a.day != b.day else a.id < b.id)
	return made


static func _add(league: League, list: Array[Fixture], day: int, home: Team, away: Team, kind: Fixture.Kind) -> Fixture:
	var fixture := Fixture.new()
	fixture.id = league.next_id()
	fixture.day = day
	fixture.home = home
	fixture.away = away
	fixture.kind = kind
	list.append(fixture)
	return fixture


## Two rounds a week. Every other one is for big schools paying small ones to visit, the rest are between equals.
static func _outside(league: League, made: Array[Fixture]) -> void:
	var rng := league.rng
	var met := {}
	var at_home := {}
	var last_day := {}
	for team in league.teams:
		met[team] = {}
		at_home[team] = 0
		last_day[team] = -9
	var rounds := int(league.rules.get("games_out_of_conference", 12))
	for number in rounds:
		var is_buy := number % 2 == 0
		var keys := {}
		for team in league.teams:
			keys[team] = team.prestige + rng.randfn(0.0, 9.0 if is_buy else 7.0)
		var order := league.teams.duplicate()
		order.sort_custom(func(a: Team, b: Team) -> bool: return keys[a] > keys[b])
		var half := order.size() / 2
		var pairs: Array = []
		if is_buy:
			var guests := order.slice(half)
			for host: Team in order.slice(0, half):
				var found := -1
				for i in guests.size():
					if guests[i].conference != host.conference and not met[host].has(guests[i]):
						found = i
						break
				pairs.append([host, guests.pop_at(maxi(found, 0))])
		else:
			while order.size() > 1:
				var host: Team = order.pop_front()
				var found := -1
				for i in order.size():
					if order[i].conference != host.conference and not met[host].has(order[i]):
						found = i
						break
				pairs.append([host, order.pop_at(maxi(found, 0))])
		_mend(pairs, met)
		var from := number * 4
		for pair: Array in pairs:
			var home: Team = pair[0]
			var away: Team = pair[1]
			if not is_buy and at_home[home] > at_home[away]:
				home = pair[1]
				away = pair[0]
			met[home][away] = true
			met[away][home] = true
			at_home[home] += 1
			var day := maxi(from + rng.randi() % 3, maxi(last_day[home], last_day[away]) + 2)
			last_day[home] = day
			last_day[away] = day
			_add(league, made, day, home, away, Fixture.Kind.REGULAR)


## Pairs from the same conference, or that met before, swap partners with another pair.
static func _mend(pairs: Array, met: Dictionary) -> void:
	var is_bad := func(a: Team, b: Team) -> bool: return a.conference == b.conference or met[a].has(b)
	for i in pairs.size():
		if not is_bad.call(pairs[i][0], pairs[i][1]):
			continue
		for j in pairs.size():
			if j != i and not is_bad.call(pairs[i][0], pairs[j][1]) and not is_bad.call(pairs[j][0], pairs[i][1]):
				var kept: Team = pairs[i][1]
				pairs[i][1] = pairs[j][1]
				pairs[j][1] = kept
				break


## Everyone twice, once at home, two games a week: on Tuesday or Wednesday, and on Saturday or Sunday.
static func _inside(league: League, teams: Array[Team], made: Array[Fixture]) -> void:
	var circle := teams.duplicate()
	for i in range(circle.size() - 1, 0, -1):
		var other := league.rng.randi_range(0, i)
		var kept: Team = circle[i]
		circle[i] = circle[other]
		circle[other] = kept
	var single := circle.size() - 1
	var sunday := CONFERENCE_START + (7 - league.weekday(CONFERENCE_START)) % 7
	for number in single * 2:
		var day := sunday + number / 2 * WEEK + (2 if number % 2 == 0 else 6)
		for i in circle.size() / 2:
			var a: Team = circle[i]
			var b: Team = circle[circle.size() - 1 - i]
			var flip := (number + i) % 2 == 0 if i > 0 else number % 2 == 0
			if number >= single:
				flip = (number - single + i) % 2 == 1 if i > 0 else (number - single) % 2 == 1
			_add(league, made, day + (i + number) % 2, a if flip else b, b if flip else a, Fixture.Kind.CONFERENCE)
		circle.insert(1, circle.pop_back())
