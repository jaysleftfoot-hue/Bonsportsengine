class_name PlayerMaker
extends RefCounted
## Makes players: name, home, body, looks, ratings and character. Everything comes from the league's own luck.

## How far the usual player is from what he will become, by year, from high school to senior.
const TO_GROW: Array[float] = [14.0, 11.0, 8.5, 6.5, 5.0]


## A player whose overall is about `wanted`. His potential comes from his year.
static func make(league: League, wanted: float, position: String, year: int) -> Player:
	var rng := league.rng
	var player := Player.new()
	player.id = league.next_id()
	player.position = position
	player.year = year
	player.age = 18 + year + (1 if rng.randf() < 0.2 else 0) - (1 if year == 0 else 0)
	_name(league, player)
	BodySize.fill(player, rng)
	player.hand = "L" if rng.randf() < 0.1 else "R"
	PlayerRandomizer.fill(player, "%d/%d" % [player.id, rng.randi()], league.odds)
	_ratings(rng, player, wanted)
	var room := maxf(rng.randfn(TO_GROW[year], 1.5 + TO_GROW[year] * 0.38), 0.0)
	player.potential = clampi(roundi(player.exact_overall() + room), player.overall(), 99)
	Personality.fill(player, rng, league.odds["personality"])
	player.scout_error = clampf(rng.randfn(0.0, 3.5), -9.0, 9.0) * (1.0 if year == 0 else 0.4)
	return player


static func _name(league: League, player: Player) -> void:
	var rng := league.rng
	var names := league.names
	while true:
		player.first_name = names["first"][rng.randi() % (names["first"] as Array).size()]
		player.last_name = names["last"][rng.randi() % (names["last"] as Array).size()]
		if not player.full_name() in names["never"] and player.first_name != player.last_name:
			break
	player.hometown = names["towns"][rng.randi() % (names["towns"] as Array).size()]
	player.state = pick_state(league)


## A state, the ones with many players more often.
static func pick_state(league: League) -> String:
	var total := 0.0
	for key: String in league.names["states"]:
		total += float(league.names["states"][key]["players"])
	var at := league.rng.randf() * total
	for key: String in league.names["states"]:
		at -= float(league.names["states"][key]["players"])
		if at <= 0.0:
			return key
	return "CA"


## Miles between two states, near enough.
static func miles(league: League, a: String, b: String) -> float:
	var states: Dictionary = league.names["states"]
	if a == b or not states.has(a) or not states.has(b):
		return 0.0
	var north := float(states[a]["lat"]) - float(states[b]["lat"])
	var east := (float(states[a]["lon"]) - float(states[b]["lon"])) * 0.78
	return sqrt(north * north + east * east) * 69.0


## Ratings around the wanted overall. The pull towards one or two styles is what makes equal players different.
static func _ratings(rng: RandomNumberGenerator, player: Player, wanted: float) -> void:
	var lean := {}
	var fitting: Array[String] = []
	for title: String in Styles.STYLES:
		if player.position in Styles.STYLES[title]["at"]:
			fitting.append(title)
	for i in 2:
		var title := fitting[rng.randi() % fitting.size()]
		for key: String in Styles.STYLES[title]["wants"]:
			lean[key] = float(lean.get(key, 0.0)) + maxf(rng.randfn(9.0 - i * 4.0, 4.0), 0.0)
	# A thinker or an athlete.
	var mind := rng.randfn(0.0, 5.0)
	for key in Player.RATINGS:
		var value := wanted + Styles.usual(player.position, key) + rng.randfn(0.0, 5.5) + float(lean.get(key, 0.0))
		if key in ["offensive_iq", "defensive_iq"]:
			value += mind
		elif key in ["speed", "agility", "vertical", "strength"]:
			value -= mind * 0.8
		player.ratings[key] = value
	player.ratings["stamina"] = 68.0 + (wanted - 60.0) * 0.3 + rng.randfn(0, 7)
	player.ratings["durability"] = 74.0 + rng.randfn(0, 10)
	player.ratings[Player.DISCIPLINE] = player.calm(rng.randf())
	# What a longer or shorter body than usual does for him.
	for key in Player.RATINGS:
		player.ratings[key] += BodySize.effect(player.position, player.height, player.wingspan, key)
	# Dunks need legs.
	var spring := float(player.ratings["vertical"]) - wanted
	player.ratings["driving_dunk"] += spring * 0.6
	player.ratings["standing_dunk"] += spring * 0.4
	player.ratings["free_throw"] += 5.0
	settle(player, wanted)


## Moves the ratings that count until the overall is the wanted one, then makes them whole.
static func settle(player: Player, wanted: float) -> void:
	for attempt in 3:
		var off := wanted - player.exact_overall()
		for key: String in Player.WEIGHTS[player.position]:
			player.ratings[key] = clampf(float(player.ratings[key]) + off, 25.0, 99.0)
	for key in Player.RATINGS:
		player.ratings[key] = clampi(roundi(player.ratings[key]), 25, 99)
	player.forget()


## A coach for a program of this size.
static func coach(league: League, prestige: float) -> Coach:
	var rng := league.rng
	var made := Coach.new()
	made.name = "%s %s" % [league.names["first"][rng.randi() % (league.names["first"] as Array).size()], league.names["last"][rng.randi() % (league.names["last"] as Array).size()]]
	made.age = clampi(roundi(rng.randfn(50, 9)), 32, 74)
	for key: String in Coach.RATINGS:
		made.set(key, clampi(roundi(42 + prestige * 0.4 + rng.randfn(0, 8)), 30, 97))
	made.style = {"pace": clampi(roundi(rng.randfn(2.0, 1.1)), 0, 4), "shots": clampi(roundi(rng.randfn(1.05, 0.7)), 0, 2), "star": 1, "defense": [0, 0, 0, 0, 1, 1, 2, 2, 3][rng.randi() % 9], "boards": clampi(roundi(rng.randfn(1.0, 0.7)), 0, 2)}
	return made


## The overall a team of this size wants from a player, before luck.
static func level_at(prestige: float) -> float:
	return 51.7 + prestige * 0.215


## A full roster for a new league: 13 players from all four years.
static func roster(league: League, team: Team) -> void:
	var rng := league.rng
	var wanted := level_at(team.prestige) + rng.randfn(0.0, 1.8)
	var positions: Array[String] = ["PG", "PG", "SG", "SG", "SG", "SF", "SF", "SF", "PF", "PF", "C", "C", ["PG", "SG", "SF", "PF", "C"][rng.randi() % 5]]
	for i in positions.size():
		var year := [1, 2, 3, 4, 1, 2, 3, 4, 1, 2, 3, 4, 1][(i * 5 + rng.randi() % 3) % 13] as int
		var skill: float = wanted + [4.0, 2.5, 1.5, 0.5, 0.0, -1.0, -2.0, -3.0, -4.5, -6.0, -7.0, -8.0, -9.0][(i * 4) % 13] + (year - 2.5) * 2.2 + rng.randfn(0.0, 2.2)
		var player := make(league, skill, positions[i], year)
		player.redshirted = year > 1 and rng.randf() < 0.18
		player.age += int(player.redshirted)
		team.roster.append(player)
	give_numbers(team)


static func give_numbers(team: Team) -> void:
	var used := {}
	for player in team.roster:
		if player.number > 0 and not used.has(player.number):
			used[player.number] = true
		else:
			player.number = 0
	for player in team.roster:
		if player.number > 0:
			continue
		var wanted := absi(hash(player.full_name())) % 55 + 1
		# College numbers only have the digits 0 to 5, so that referees can show them with their hands.
		while used.has(wanted) or wanted % 10 > 5:
			wanted = wanted % 55 + 1
		player.number = wanted
		used[wanted] = true
