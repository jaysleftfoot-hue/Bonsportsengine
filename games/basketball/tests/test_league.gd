extends "res://tests/test_base.gd"
## The league pack: schools, conferences, schedule, sponsors, networks, looks and saves.


func _init() -> void:
	var league := _new_league()
	_check(league.teams.size() == 362 and league.conferences.size() == 32, "362 schools in 32 conferences")
	_check(league.conferences.all(func(entry: Dictionary) -> bool: return league.teams_in(entry["id"]).size() in range(8, 19)), "8 to 18 in each")
	for what in ["id", "school"]:
		var names := {}
		for team in league.teams:
			names[team.get(what)] = true
		_check(names.size() == 362, "every %s is used once" % what)
	var broken := _broken_rules(league)
	_check(broken.is_empty(), "nothing is wrong with the rosters %s" % [broken.slice(0, 5)])
	_check(_state(league) == _state(_new_league()), "the same seed gives the same league")
	_check(_state(league) != _state(_new_league(2)), "another seed gives another one")
	_lineups(league)
	_schedule(league)
	_brands(league)
	_networks(league)
	_looks(league)
	_saves(league)
	_broken_packs()
	_finish()


func _lineups(league: League) -> void:
	_check(Team.SPOTS == (["PG", "SG", "SF", "PF", "C"] as Array[String]), "the starting five are PG, SG, SF, PF and C")
	var out := 0
	var strange := 0
	for team in league.teams:
		team.set_order()
		for spot in 5:
			var away := Team.misfit(team.rotation()[spot], spot)
			out += int(away > 0)
			strange += int(away > 2)
	_check(out < 362 and strange == 0, "coaches start players at their own spots (%d of 1810 are somewhere else, %d far away)" % [out, strange])
	var team := league.teams[5]
	var center := team.rotation()[4]
	center.injury_days = 20
	var five := team.rotation().slice(0, 5)
	_check(five.size() == 5 and not center in five and Team.misfit(five[4], 4) <= 2, "somebody who fits stands in for a hurt center")
	center.injury_days = 0


func _schedule(league: League) -> void:
	var wrong := 0
	var clash := 0
	for team in league.teams:
		var games := league.games_of(team)
		var inside := games.filter(func(fixture: Fixture) -> bool: return fixture.kind == Fixture.Kind.CONFERENCE)
		var size := league.teams_in(team.conference).size()
		var at_home := inside.filter(func(fixture: Fixture) -> bool: return fixture.home == team).size()
		var rests := 18 - inside.size()
		wrong += int(games.size() - inside.size() != 12 or rests > (0 if size % 2 == 0 else 2) or absi(at_home * 2 - inside.size()) > 2)
		for other in league.teams_in(team.conference):
			if other != team:
				var times := inside.filter(func(fixture: Fixture) -> bool: return fixture.other(team) == other).size()
				wrong += int(times < 1 or times > (3 if size < 10 else 2))
		var days := {}
		for fixture in games:
			clash += int(days.has(fixture.day))
			days[fixture.day] = true
	_check(wrong == 0, "12 games outside, 16 to 18 inside, half of them at home (one more or less), and everybody is met (%d wrong)" % wrong)
	_check(clash == 0, "nobody plays twice on a day")


func _brands(league: League) -> void:
	_check(Brands.all().size() == 6, "six companies make uniforms and shoes")
	_check(Brands.problem(JSON.parse_string(FileAccess.get_file_as_string("res://leagues/default/brands.json"))) == "", "brands.json is fine")
	var schools := {}
	var wrong := 0
	for team in league.teams:
		var brand := Brands.of(team)
		schools[brand["id"]] = int(schools.get(brand["id"], 0)) + 1
		wrong += int(brand != Brands.of(team))
		for player in team.roster:
			wrong += int(not Brands.shoe(player, team) in brand["shoes"])
		for which: String in ["home", "away", "alternate"]:
			var kit := Uniforms.kit(team, which)
			wrong += int(kit.is_empty())
	_check(schools.size() == 6 and schools.values().min() >= 15, "every company has schools: %s" % schools)
	_check(wrong == 0, "every school has one sponsor, three uniforms, and only its sponsor's shoes")
	var mover := league.teams[0].roster[0]
	for team in league.teams:
		if Brands.of(team) != Brands.of(league.teams[0]):
			_check(Brands.shoe(mover, team) in Brands.of(team)["shoes"], "a transfer changes his shoes with his school")
			break


func _networks(league: League) -> void:
	var ids: Array[String] = []
	for entry in league.conferences:
		ids.append(entry["id"])
	_check(Networks.problem_in(LeagueLoader.DEFAULT_PACK, league.conferences) == "", "networks.json is fine")
	var missing := 0
	for fixture: Fixture in league.fixtures.slice(0, 600):
		var shown := Networks.plan(league, fixture)
		missing += int(not shown.has("network") or not shown["design"] in Networks.DESIGNS)
	_check(missing == 0, "every game is on some network")


func _looks(league: League) -> void:
	var styles := {}
	var wrong := {}
	var extras := {}
	for team in league.teams:
		for player in team.roster:
			styles[player.looks["hair_style"]] = int(styles.get(player.looks["hair_style"], 0)) + 1
			var problem := PlayerRandomizer.problem({"looks": player.looks, "gear": player.gear})
			if problem != "":
				wrong[problem] = true
			for key in PlayerRandomizer.EXTRAS:
				if player.gear[key] != "none":
					extras[key] = int(extras.get(key, 0)) + 1
			for key in ["shorts", "socks"]:
				extras[key + player.gear[key]] = int(extras.get(key + player.gear[key], 0)) + 1
	var unused := (PlayerRandomizer.LOOKS["hair_style"]["options"] as Array).filter(func(style: String) -> bool: return not styles.has(style))
	_check(wrong.is_empty(), "all looks and gear are allowed %s" % [wrong.keys().slice(0, 3)])
	_check(unused.is_empty(), "every hairstyle is worn by somebody %s" % [unused])
	_check(styles.values().max() < league.teams.size() * 13 / 5, "no hairstyle is on more than a fifth of the players")
	_check(PlayerRandomizer.EXTRAS.all(func(key: String) -> bool: return extras.get(key, 0) > 40), "every accessory is worn: %s" % extras)
	_check(["short", "medium", "long"].all(func(length: String) -> bool: return extras.get("shorts" + length, 0) > 200), "short, medium and long shorts are all worn")
	var player := league.teams[1].roster[2]
	var before := player.looks.duplicate()
	var luck := RandomNumberGenerator.new()
	luck.seed = 4
	PlayerRandomizer.new_hair(player, luck, league.odds)
	var changed: Array = before.keys().filter(func(key: String) -> bool: return before[key] != player.looks[key])
	_check(not changed.is_empty() and changed.all(func(key: String) -> bool: return key == "hair_style" or key in PlayerRandomizer.BARBER), "a new haircut changes only the hair %s" % [changed])


func _saves(league: League) -> void:
	league.take_over(league.teams[40])
	Recruiting.fill_board(league)
	var copy := _copy(league)
	_check(_state(copy) == _state(league), "a loaded save is the same league %s" % _difference(_state(copy), _state(league)).substr(0, 300))
	# A save from before hair had fades and dyed tips.
	var data: Dictionary = JSON.parse_string(JSON.stringify(league.to_dict(), "", true, true))
	for team: Dictionary in data["teams"]:
		for player: Dictionary in team["roster"]:
			for key in PlayerRandomizer.BARBER:
				player["looks"].erase(key)
	var old := League.from_dict(data)
	_check(old.teams.all(func(team: Team) -> bool: return team.roster.all(func(player: Player) -> bool: return PlayerRandomizer.BARBER.all(func(key: String) -> bool: return player.looks.has(key)))), "an older save gets the new hair")
	data["version"] = 99
	_check(League.from_dict(data) == null, "a save from another version isn't opened")


## A mod with a mistake says what is wrong and doesn't crash.
func _broken_packs() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://leagues/default/league.json"))
	_check(LeagueLoader.problem(data) == "" and LeagueLoader.team_problem(data) == "", "league.json is fine")
	var bad := data.duplicate(true)
	bad["teams"][3].erase("school")
	_check(LeagueLoader.problem(bad) + LeagueLoader.team_problem(bad) != "", "a school without a name is noticed")
	bad = data.duplicate(true)
	bad["teams"][3]["conference"] = "nowhere"
	_check(LeagueLoader.problem(bad) + LeagueLoader.team_problem(bad) != "", "an unknown conference is noticed")
	_check(Brands.problem({"brands": []}) != "", "a pack without companies is noticed")
