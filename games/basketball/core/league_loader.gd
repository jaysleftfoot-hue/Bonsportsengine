class_name LeagueLoader
extends RefCounted
## Reads a league pack: a folder with league.json, names.json, players.json and personality.json. Files that are left out come
## from the default league. Packs of your own go into the "mods" folder of the game's user data. A single .json file is a pack too.

const DEFAULT_PACK := "res://leagues/default"
## The rules a league can set, with the lowest and highest number that works. Only true or false for the last ones.
const RULES := {"games_out_of_conference": [0, 14], "scholarships": [10, 15], "recruiting_points": [100, 2000], "visits": [0, 20], "recruits_per_team": [2, 8], "portal_weeks": [1, 8], "difficulty": [0, 5], "personalities": [0, 3], "injuries": [0, 3], "home_edge": [0, 3], "transfers": [0, 3], "transfer_most": [0, 12], "director_can_fire": []}
## A team with fewer players from a file gets made-up ones beside them.
const FEWEST := 11

## The pack of the league on the screen: its logos are used.
static var in_use := ""

## Why load_league failed, or "".
var error := ""


static func file_of(pack: String, file: String) -> String:
	if BseMods.is_file(pack):
		return pack if file == "league.json" else DEFAULT_PACK.path_join(file)
	var path := pack.path_join(file)
	return path if pack != "" and FileAccess.file_exists(path) else DEFAULT_PACK.path_join(file)


static func packs() -> Array[String]:
	var found: Array[String] = [DEFAULT_PACK]
	found.append_array(BseMods.find())
	return found


func read(pack: String, file: String) -> Dictionary:
	var path := file_of(pack, file)
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		error = "%s, line %d: %s" % [path, json.get_error_line() + 1, json.get_error_message()]
		return {}
	if not json.data is Dictionary:
		error = "%s should be a set of named values." % path
		return {}
	return json.data


## A new league with made-up players, or null with the reason in `error`. The same seed always gives the same league.
## rosters: team id -> { players, reserves } from a roster file, in place of the players of the pack.
func load_league(pack := DEFAULT_PACK, new_seed := -1, rosters := {}) -> League:
	error = ""
	var data := read(pack, "league.json")
	var names := read(pack, "names.json")
	var odds := PlayerRandomizer.read(pack)
	if error == "":
		error = problem(data)
	if error == "":
		error = names_problem(names)
	if error == "":
		error = PlayerRandomizer.error
	if error == "":
		error = Brands.problem(read(pack, Brands.FILE))
	if error == "":
		Brands.use(pack)
		error = team_problem(data)
	if error == "":
		error = Networks.problem_in(pack, data["conferences"])
	if error != "":
		return null
	in_use = pack
	for entry: Dictionary in data["teams"]:
		if rosters.has(str(entry["id"])):
			entry["players"] = rosters[str(entry["id"])]["players"] + rosters[str(entry["id"])]["reserves"]
	var league := League.new()
	league.pack = pack
	league.names = names
	league.odds = odds
	league.name = str(data["name"])
	league.first_year = int(str(data["start_date"]).get_slice("-", 0))
	league.year = league.first_year
	league.start_date = str(data["start_date"])
	league.tournament_name = data["tournament"]
	league.rules.merge(data.get("rules", {}), true)
	league.sponsors = Sponsors.complete(data.get("sponsors", []))
	if new_seed < 0:
		league.rng.randomize()
	else:
		league.rng.seed = new_seed
	league.luck.seed = league.rng.randi()
	for entry: Dictionary in data["conferences"]:
		league.conferences.append({"id": str(entry["id"]), "name": str(entry["name"]), "short": str(entry.get("short", entry["name"])), "slogan": str(entry.get("slogan", "")), "strength": int(entry.get("strength", 50))})
	for entry: Dictionary in data["teams"]:
		league.teams.append(_team(league, entry))
	league.prepare_season()
	return league


func _team(league: League, entry: Dictionary) -> Team:
	var team := Team.new()
	team.id = str(entry["id"])
	team.school = str(entry["school"])
	team.name = str(entry["name"])
	team.state = str(entry.get("state", ""))
	team.conference = str(entry["conference"])
	team.primary = Color(str(entry.get("primary", "#335577")))
	team.secondary = Color(str(entry.get("secondary", "#ffffff")))
	team.prestige = float(entry.get("prestige", 50))
	team.uniform = entry.get("uniform", {})
	team.brand = str(entry.get("brand", ""))
	if team.brand == "":
		team.brand = Brands.pick(team)["id"]
	team.facilities = clampi(roundi(team.prestige + league.rng.randfn(0, 9)), 10, 99)
	team.campus = clampi(roundi(55 + league.rng.randfn(0, 17)), 10, 99)
	team.coach = PlayerMaker.coach(league, team.prestige)
	# A pack may bring its own players.
	if entry.get("players") is Array and not (entry["players"] as Array).is_empty():
		for made: Dictionary in entry["players"]:
			team.roster.append(custom(league, made, team))
		fill(league, team)
	else:
		PlayerMaker.roster(league, team)
	return team


## A player from a pack. Whatever is left out is made up.
static func custom(league: League, made: Dictionary, team: Team) -> Player:
	var position := str(made.get("position", "SF"))
	var year := clampi(int(made.get("year", 2)), 1, 4)
	var player := PlayerMaker.make(league, float(made.get("overall", PlayerMaker.level_at(team.prestige))), position, year)
	write_on(player, made)
	return player


## Puts everything that a file says about a player on him.
static func write_on(player: Player, made: Dictionary) -> void:
	for key: String in ["first_name", "last_name", "hometown", "state", "hand"]:
		if made.has(key):
			player.set(key, str(made[key]))
	for key: String in ["number", "height", "wingspan", "weight", "potential", "year"]:
		if made.has(key):
			player.set(key, int(made[key]))
	player.year = clampi(player.year, 1, Player.LAST_YEAR)
	if made.has("redshirt"):
		player.redshirted = made["redshirt"] == "yes"
	if made.has("year") or made.has("redshirt"):
		player.age = int(made.get("age", 18 + player.year + int(player.redshirted)))
	var given: Dictionary = made.get("ratings", {})
	for key: String in given:
		if key in Player.RATINGS:
			player.ratings[key] = clampi(int(given[key]), 25, 99)
	player.forget()
	if made.has("overall"):
		_reach(player, given, int(made["overall"]))
	player.height = clampi(player.height, BodySize.MIN, BodySize.MAX)
	if not made.has("wingspan"):
		player.wingspan = player.height + 4
	if not made.has("weight"):
		player.weight = roundi(BodySize.usual_weight(player.height))
	player.weight = BodySize.weight_in_limits(player.weight, player.height)
	# Looks and gear can be set too. What is left out stays made up.
	for section: String in ["looks", "gear"]:
		PlayerRandomizer.section_of(player, section).merge(PlayerRandomizer.clean(section, made.get(section, {})), true)
	player.forget()
	player.potential = maxi(player.potential, player.overall())


## Moves the ratings that a file doesn't give until the overall is the one it does give.
static func _reach(player: Player, given: Dictionary, wanted: int) -> void:
	for attempt in 40:
		var off := wanted - player.overall()
		var open: Array = (Player.WEIGHTS[player.position] as Dictionary).keys().filter(func(key: String) -> bool: return not given.has(key))
		if off == 0 or open.is_empty():
			return
		for key: String in open:
			player.ratings[key] = clampi(int(player.ratings[key]) + off, 25, 99)
		player.forget()


## The best stay when there are too many, and made-up players join when there are too few.
static func fill(league: League, team: Team) -> void:
	var most := maxi(int(league.rules["scholarships"]), FEWEST)
	if team.roster.size() > most:
		var order := team.roster.duplicate()
		order.sort_custom(func(a: Player, b: Player) -> bool: return a.exact_overall() > b.exact_overall())
		for player: Player in order.slice(most):
			team.roster.erase(player)
	while team.roster.size() < FEWEST:
		var place := Player.POSITIONS[0]
		var fewest := 99
		for one in Player.POSITIONS:
			var many := team.roster.filter(func(player: Player) -> bool: return player.position == one).size()
			if many < fewest:
				fewest = many
				place = one
		team.roster.append(PlayerMaker.make(league, PlayerMaker.level_at(team.prestige) - 4.0, place, 1 + league.rng.randi() % 3))
	PlayerMaker.give_numbers(team)
	team.forget()


static func names_problem(names: Dictionary) -> String:
	for key: String in ["first", "last", "towns"]:
		if not names.get(key) is Array or names[key].size() < 20:
			return "names.json: \"%s\" must be a list of at least 20 names." % key
	if not names.get("never", []) is Array or not names.get("states") is Dictionary or names["states"].is_empty():
		return "names.json needs \"never\" and \"states\", as in the default league."
	return ""


## What is wrong with the uniforms and players that a pack brings, or "".
static func team_problem(data: Dictionary) -> String:
	var brands := Brands.all().map(func(one: Dictionary) -> String: return one["id"])
	for entry: Dictionary in data["teams"]:
		if entry.has("brand") and not entry["brand"] in brands:
			return "Team %s: there is no brand \"%s\" in brands.json." % [entry["id"], entry["brand"]]
		if entry.has("uniform"):
			var wrong := Uniforms.problem(entry["uniform"])
			if wrong != "":
				return "Team %s: %s" % [entry["id"], wrong]
		if entry.get("players") is Array:
			for made: Variant in entry["players"]:
				if not made is Dictionary:
					return "Team %s: every player must be a set of named values." % entry["id"]
				if made.has("position") and not made["position"] in Player.POSITIONS:
					return "Team %s: a player's position must be one of %s." % [entry["id"], ", ".join(Player.POSITIONS)]
				var height := int(made.get("height", 75))
				if height < BodySize.MIN or height > BodySize.MAX:
					return "Team %s: a player's height must be %d to %d inches." % [entry["id"], BodySize.MIN, BodySize.MAX]
				if made.has("weight") and (int(made["weight"]) < BodySize.least_weight(height) or int(made["weight"]) > BodySize.most_weight(height)):
					return "Team %s: at %s a player can weigh %d to %d pounds." % [entry["id"], BodySize.text(height), BodySize.least_weight(height), BodySize.most_weight(height)]
				var wrong := PlayerRandomizer.problem(made)
				if wrong != "":
					return "Team %s: %s" % [entry["id"], wrong]
	return ""


## What is wrong with a league file, or "".
static func problem(data: Dictionary) -> String:
	for key: String in ["name", "start_date", "tournament", "conferences", "teams"]:
		if not data.has(key):
			return "league.json needs \"%s\"." % key
	var sizes := {}
	for entry: Variant in data["conferences"]:
		if not entry is Dictionary or not entry.has("id") or not entry.has("name"):
			return "Every conference needs an \"id\" and a \"name\"."
		sizes[str(entry["id"])] = 0
	var ids := {}
	for entry: Variant in data["teams"]:
		if not entry is Dictionary:
			return "Every team must be a set of named values."
		for key: String in ["id", "school", "name", "conference"]:
			if not entry.has(key):
				return "Team %s needs \"%s\"." % [entry.get("id", "?"), key]
		if ids.has(str(entry["id"])):
			return "Two teams have the id %s." % entry["id"]
		ids[str(entry["id"])] = true
		if not sizes.has(str(entry["conference"])):
			return "Team %s: there is no conference \"%s\"." % [entry["id"], entry["conference"]]
		sizes[str(entry["conference"])] += 1
		for key: String in ["primary", "secondary"]:
			if entry.has(key) and not Color.html_is_valid(str(entry[key])):
				return "Team %s: \"%s\" must be a color like \"#0b3d6e\"." % [entry["id"], key]
	var rules: Variant = data.get("rules", {})
	if not rules is Dictionary:
		return "\"rules\" must be a set of named values."
	for key: String in rules:
		if not RULES.has(key):
			return "There is no rule \"%s\". The rules are: %s." % [key, ", ".join(RULES.keys())]
		var wrong := "%s must be true or false." % key if RULES[key].is_empty() and not rules[key] is bool else ("" if RULES[key].is_empty() else BseMods.number_problem(rules, key, RULES[key]))
		if wrong != "":
			return "Rules: " + wrong
	for key: String in sizes:
		if sizes[key] < 8 or sizes[key] > 18:
			return "Conference %s has %d teams. It needs 8 to 18." % [key, sizes[key]]
	if sizes.size() < 7 or sizes.size() > 32:
		return "There must be 7 to 32 conferences."
	return Sponsors.problem(data.get("sponsors", []))
