class_name Bracket
extends RefCounted
## A knockout tournament. Each round is a list of games in order, and the winners of games 0 and 1 meet in game 0 of the next.
## A game is {"a", "b": team ids or "", "seed_a", "seed_b", "fixture": id or 0, "winner": team id or ""}.
## A place that waits for a game before the first round has "a_from" or "b_from", the place of that game in `extra`.

var title := ""
var rounds: Array = []
## The games before the first round.
var extra: Array = []
var regions: Array = []
var round_names: Array = []
## The days of the extra games and of each round. A round may have two days: the first half of the games plays on the first.
var days: Array = []
var champion := ""

## Which seeds meet, from the top of a region down. The winners of neighbors meet next.
const SEEDS: Array[int] = [1, 16, 8, 9, 5, 12, 4, 13, 6, 11, 3, 14, 7, 10, 2, 15]


static func game(a := "", seed_a := 0, b := "", seed_b := 0) -> Dictionary:
	return {"a": a, "b": b, "seed_a": seed_a, "seed_b": seed_b, "fixture": 0, "winner": ""}


## The best ten teams, best first: seeds 7 to 10 play an extra game, and seeds 1 and 2 meet one of the winners. With nine
## teams only one of these games is played, and with eight none.
static func conference(name: String, seeds: Array[Team], first_day: int) -> Bracket:
	var made := Bracket.new()
	made.title = name
	made.round_names = ["First round", "Quarterfinals", "Semifinals", "Final"]
	made.days = [[first_day], [first_day + 1], [first_day + 2], [first_day + 3]]
	var at := func(place: int) -> String: return seeds[place - 1].id
	var first := game(at.call(1), 1, at.call(8), 8)
	var last := game(at.call(2), 2, at.call(7), 7)
	if seeds.size() > 8:
		made.extra.append(game(at.call(8), 8, at.call(9), 9))
		first = game(at.call(1), 1)
		first["b_from"] = 0
	if seeds.size() > 9:
		made.extra.append(game(at.call(7), 7, at.call(10), 10))
		last = game(at.call(2), 2)
		last["b_from"] = 1
	made.rounds = [[first, game(at.call(4), 4, at.call(5), 5), game(at.call(3), 3, at.call(6), 6), last], [game(), game()], [game()]]
	return made


## 64 teams. 60 are in, and the last eight invited play four games for the last four places, one in every region as a 12 seed.
static func national(league: League, names: Dictionary, automatic: Array[Team], invited: Array[Team], first_day: int) -> Bracket:
	var made := Bracket.new()
	made.title = str(names["name"])
	made.round_names = names["rounds"]
	made.regions = names["regions"]
	var d := first_day
	# From May 1 on, that is May 1, 2-3, 4-5, 9-10, 11-12, 16 and 18.
	made.days = [[d], [d + 1, d + 2], [d + 3, d + 4], [d + 8, d + 9], [d + 10, d + 11], [d + 15], [d + 17]]
	var better := func(a: Team, b: Team) -> bool: return a.power > b.power
	# Every champion is in. The last eight invited are on the bubble.
	var bubble := invited.slice(-8)
	var field: Array[Team] = automatic.duplicate()
	field.append_array(invited.slice(0, -8))
	field.sort_custom(better)
	var places: Array = []
	places.append_array(field)
	for i in 4:
		places.insert(44 + i, [bubble[i], bubble[7 - i]])
	var regions: Array = [{}, {}, {}, {}]
	for i in places.size():
		var line := i / 4
		var region := i % 4 if line % 2 == 0 else 3 - i % 4
		regions[region][line + 1] = places[i]
	_keep_rivals_apart(regions)
	var first: Array = []
	# The best team can only meet the second best in the final.
	for region: Dictionary in [regions[0], regions[3], regions[1], regions[2]]:
		for i in 8:
			var pair := [SEEDS[i * 2], SEEDS[i * 2 + 1]]
			var entry := game("", pair[0], "", pair[1])
			for side in 2:
				var key: String = ["a", "b"][side]
				var who: Variant = region[pair[side]]
				if who is Team:
					entry[key] = who.id
					who.seed_number = pair[side]
				else:
					entry[key + "_from"] = made.extra.size()
					made.extra.append(game(who[0].id, pair[side], who[1].id, pair[side]))
					who[0].seed_number = pair[side]
					who[1].seed_number = pair[side]
			first.append(entry)
	made.rounds.append(first)
	while (made.rounds[-1] as Array).size() > 1:
		var next: Array = []
		for i in (made.rounds[-1] as Array).size() / 2:
			next.append(game())
		made.rounds.append(next)
	return made


## Teams of one conference shouldn't meet in the first round, and its best four seeds go to different regions.
static func _keep_rivals_apart(regions: Array) -> void:
	for line in range(2, 17):
		for at in 4:
			if not _clashes(regions[at], line):
				continue
			for other in 4:
				if other == at:
					continue
				_swap(regions, at, other, line)
				if not _clashes(regions[at], line) and not _clashes(regions[other], line):
					break
				_swap(regions, at, other, line)


static func _swap(regions: Array, a: int, b: int, line: int) -> void:
	var kept: Variant = regions[a][line]
	regions[a][line] = regions[b][line]
	regions[b][line] = kept


static func _clashes(region: Dictionary, line: int) -> bool:
	if not region[line] is Team:
		return false
	var team: Team = region[line]
	var check: Array = range(1, line) if line <= 4 else [17 - line]
	for other: int in check:
		if region.get(other) is Team and other != line and region[other].conference == team.conference:
			return true
	return false


## All games before the first round and then the rounds.
func stages() -> Array:
	return [extra] + rounds


## The team whose game came out writes its name in the next one. False if the fixture isn't in here.
func report(fixture: Fixture) -> bool:
	var all := stages()
	for stage in all.size():
		for i in (all[stage] as Array).size():
			var entry: Dictionary = all[stage][i]
			if int(entry["fixture"]) != fixture.id:
				continue
			var winner := fixture.winner().id
			entry["winner"] = winner
			var is_a: bool = winner == entry["a"]
			if stage == 0:
				for next: Dictionary in rounds[0]:
					for key: String in ["a", "b"]:
						if int(next.get(key + "_from", -1)) == i:
							next[key] = winner
			elif stage < all.size() - 1:
				var next: Dictionary = all[stage + 1][i / 2]
				next["a" if i % 2 == 0 else "b"] = winner
				next["seed_a" if i % 2 == 0 else "seed_b"] = entry["seed_a"] if is_a else entry["seed_b"]
			else:
				champion = winner
			return true
	return false


## Games whose teams are known and that have no fixture yet: [stage, day, entry].
func ready() -> Array:
	var found: Array = []
	var all := stages()
	for stage in all.size():
		var games: Array = all[stage]
		var on: Array = days[stage]
		for i in games.size():
			var entry: Dictionary = games[i]
			if entry["a"] != "" and entry["b"] != "" and int(entry["fixture"]) == 0:
				found.append([stage, on[mini(i * on.size() / games.size(), on.size() - 1)], entry])
	return found


## How far a team got: the last stage it played in, or -1. The champion gets one more.
func reached(team_id: String) -> int:
	var last := -1
	var all := stages()
	for stage in all.size():
		for entry: Dictionary in all[stage]:
			if team_id in [entry["a"], entry["b"]]:
				last = stage
	return last + 1 if champion == team_id else last


func region_of(first_round_game: int) -> String:
	return str(regions[first_round_game / 8]) if not regions.is_empty() else ""


func to_dict() -> Dictionary:
	return {"title": title, "rounds": rounds, "extra": extra, "regions": regions, "round_names": round_names, "days": days, "champion": champion}


static func from_dict(data: Dictionary) -> Bracket:
	var made := Bracket.new()
	for key: String in data:
		made.set(key, data[key])
	for stage: Array in made.stages():
		for entry: Dictionary in stage:
			for key: String in ["seed_a", "seed_b", "fixture", "a_from", "b_from"]:
				if entry.has(key):
					entry[key] = int(entry[key])
	for i in made.days.size():
		made.days[i] = (made.days[i] as Array).map(func(day: Variant) -> int: return int(day))
	return made
