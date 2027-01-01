class_name RosterImport
extends RefCounted
## Players from a spreadsheet or a .json file for this league, and back again. BseRosterFile does the reading.

const HELP := """BONSPORTS COLLEGE BASKETBALL: MODS

A mod is a folder in here with a league.json in it, or a single .json file. It shows up under "Mods and rosters" and under
"New league" on the first screen. Nothing in a mod is ever run as a program: it is only names, numbers and pictures.

The easiest way to start is to copy the default league: the folder leagues/default of the game.
Files you leave out come from the default league.

  league.json       conferences (8 to 18 schools in each, 7 to 32 conferences), schools, colors, sponsors, rules
  names.json        names of made-up players
  brands.json       the companies that make uniforms and shoes
  players.json      how common each hairstyle, beard and accessory is
  personality.json  characters
  networks.json     TV channels

Rules in league.json, with the lowest and highest number that works:
%s
Players
  A school in league.json can have "players": a list with first_name, last_name, position, and whatever else you know:
  number, year (1 to 4), height in inches, weight, wingspan, hand, overall, potential, hometown, state and "ratings".
  What you leave out is made up. A school with fewer than %d players gets made-up ones beside them.
  It is easier with a spreadsheet: use "Import a roster". "Save a template" shows every column.

Logos
  "Team logos" makes a folder for every school. Put a logo.png (or .webp or .jpg) in it.
"""
const LOGO_HELP := """TEAM LOGOS

Every school has a folder in here, named by its id. TEAMS.txt says which is which.
Put a picture called logo.png in it (.webp and .jpg work too). A square one with a see-through background looks best,
256 to 1024 pixels wide. Then choose "Look again" on the "Mods and rosters" page, or start the game again.
"""


static func help() -> String:
	var rules := ""
	for key: String in LeagueLoader.RULES:
		# It is in the default league, but nothing uses it yet.
		if key == "home_edge":
			continue
		var limits: Array = LeagueLoader.RULES[key]
		rules += "  %s  %s\n" % [key.rpad(24), "true or false" if limits.is_empty() else "%s to %s" % limits]
	return (HELP % [rules, LeagueLoader.FEWEST]).replace("\n", "\r\n")


static func form() -> BseRosterForm:
	var made := BseRosterForm.new()
	made.positions = {"PG": ["pointguard", "1"], "SG": ["shootingguard", "g", "guard", "2"], "SF": ["smallforward", "f", "forward", "wing", "3"], "PF": ["powerforward", "f", "forward", "4"], "C": ["center", "5", "big"]}
	(made.positions["PG"] as Array).append_array(["g", "guard"])
	made.columns.assign(["team", "first_name", "last_name", "position", "number", "year", "redshirt", "age", "height", "wingspan", "weight", "hand", "overall", "potential", "hometown", "state"])
	made.also = {"year": ["year", "class", "yr"], "redshirt": ["redshirt", "rs"], "hand": ["hand", "shoots", "handed"], "wingspan": ["wingspan", "wing", "reach"]}
	made.numbers = {"number": [0, 99], "age": [17, 30], "height": [BodySize.MIN, BodySize.MAX], "wingspan": [BodySize.MIN - 2, BodySize.MAX + 10], "weight": [130, 360], "overall": [25, 99], "potential": [25, 99]}
	made.lengths = ["height", "wingspan"]
	for i in PotentialGrade.GRADES.size():
		(made.grades.get_or_add("potential", {}) as Dictionary)[PotentialGrade.GRADES[i]] = PotentialGrade.LOWEST_OF_BEST + 1 - i * PotentialGrade.STEP
	made.choices = {"hand": {"R": ["right"], "L": ["left"]}, "redshirt": {"yes": ["y", "true", "1", "x", "rs"], "no": ["n", "false", "0"]},
		"year": {1: ["fr", "freshman", "rsfr"], 2: ["so", "sophomore", "rsso"], 3: ["jr", "junior", "rsjr"], 4: ["sr", "senior", "rssr", "5", "gr", "graduate"]}}
	made.words = ["hometown", "state"]
	made.ratings = Player.TITLES
	made.rating_limits = [25, 99]
	return made


## [id, school, name] of every team of a league file, or of the league being played.
static func teams_of(league: League, pack: String) -> Array:
	if league:
		return league.teams.map(func(team: Team) -> Array: return [team.id, team.school, team.name])
	var data := LeagueLoader.new().read(pack, "league.json")
	return (data.get("teams", []) as Array).filter(func(entry: Variant) -> bool: return entry is Dictionary and entry.has("id")).map(func(entry: Dictionary) -> Array: return [str(entry["id"]), str(entry.get("school", "")), str(entry.get("name", ""))])


## What will be different from the file.
static func notes(squads: Dictionary, teams: Array, most: int) -> Array[String]:
	var found: Array[String] = []
	for team: Array in teams:
		if not squads.has(team[0]):
			continue
		var many: int = squads[team[0]]["players"].size() + squads[team[0]]["reserves"].size()
		if many > most:
			found.append("%s has %d players and only %d scholarships. The best stay." % [team[1], many, most])
		elif many < LeagueLoader.FEWEST:
			found.append("%s has only %s, so made-up players join them." % [team[1], UiKit.plural(many, "player")])
		for one: Dictionary in squads[team[0]]["players"] + squads[team[0]]["reserves"]:
			if one.has("height") and one.has("weight") and BodySize.weight_in_limits(one["weight"], one["height"]) != one["weight"]:
				found.append("%s %s: %d pounds doesn't fit %s, so he gets the closest weight that does." % [one["first_name"], one["last_name"], one["weight"], BodySize.text(one["height"])])
	return found


## Why rosters can't be replaced now, or "".
static func replace_problem(league: League) -> String:
	return "" if league.phase == League.PRESEASON else "Rosters can only be replaced in the preseason. You can start a new league with them at any time."


## New rosters for a league that is being played. Known players keep their careers. Those who aren't in the file leave.
static func replace(league: League, squads: Dictionary) -> void:
	var all := BseRosterKnown.new()
	var teams := {}
	for team in league.teams:
		for player in team.roster:
			teams[player] = team
			all.add(player, team.id, player.full_name(), player.position, player.height)
	var rows: Array = []
	for id: String in squads:
		for row: Dictionary in squads[id]["players"] + squads[id]["reserves"]:
			rows.append({"team": id, "name": ("%s %s" % [row["first_name"], row["last_name"]]).strip_edges(), "position": row["position"], "height": row.get("height", 0)})
	var known := all.find(rows)
	var at := 0
	var changed := {}
	for id: String in squads:
		var team := league.team_by_id(id)
		var old := known.slice(at, at + squads[id]["players"].size() + squads[id]["reserves"].size())
		at += old.size()
		if team == null:
			continue
		var roster: Array[Player] = []
		for row: Dictionary in squads[id]["players"] + squads[id]["reserves"]:
			var player: Player = old.pop_front()
			if player == null:
				roster.append(LeagueLoader.custom(league, row, team))
				continue
			player.position = row["position"]
			player.number = 0
			player.redshirting = false
			player.forget()
			LeagueLoader.write_on(player, row)
			roster.append(player)
			var before: Team = teams[player]
			if before != team:
				before.roster.erase(player)
				changed[before] = true
		team.roster = roster
		changed[team] = true
	for team: Team in changed:
		LeagueLoader.fill(league, team)
		team.set_order()
	Rankings.rate(league)
	for team in league.teams:
		team.preseason_rank = team.power_rank
		team.rank = 0
	Rankings.vote(league)
	for team in league.teams:
		team.last_rank = 0
	if league.user_team:
		Director.set_goal(league)


static func export(league: League, path: String) -> Error:
	var rows: Array = []
	for team in league.teams:
		for player in team.roster:
			# Potential is the grade the scouts give him, so that the file gives nothing away.
			rows.append({"team": team.id, "first_name": player.first_name, "last_name": player.last_name, "position": player.position, "number": player.number, "year": Player.YEARS[clampi(player.year, 1, 4)], "redshirt": "yes" if player.redshirted else "no", "age": player.age,
				"height": player.height, "wingspan": player.wingspan, "weight": player.weight, "hand": player.hand, "overall": player.overall(), "potential": PotentialGrade.of(player.seen_potential()), "hometown": player.hometown, "state": player.state, "ratings": player.ratings})
	return BseRosterFile.write(path, form(), rows)


## An example player for every position.
static func template(path: String, teams: Array) -> Error:
	var rows: Array = []
	for place in Player.POSITIONS:
		var ratings := {}
		for key in Player.RATINGS:
			ratings[key] = 65
		var tall := roundi(BodySize.HEIGHTS[place][0])
		rows.append({"team": teams[0][0] if not teams.is_empty() else "TEAM", "first_name": "Example", "last_name": Player.POSITION_NAMES[place], "position": place, "number": rows.size() + 1, "year": "SO", "redshirt": "no", "age": 20, "height": tall, "wingspan": tall + 4, "weight": roundi(BodySize.usual_weight(tall)), "hand": "R", "overall": 65, "potential": "B", "hometown": "Madison", "state": "WI", "ratings": ratings})
	return BseRosterFile.write(path, form(), rows)


static func logo_folder(pack: String, teams: Array) -> String:
	return BseMods.prepare_pictures(pack, teams.map(func(team: Array) -> Array: return [team[0], "%s %s" % [team[1], team[2]]]), LOGO_HELP.replace("\n", "\r\n"))
