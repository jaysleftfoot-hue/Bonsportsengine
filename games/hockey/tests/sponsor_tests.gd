extends "res://tests/test_base.gd"
## Checks the companies on the rink boards. Run from the project folder with:
##   godot --headless --path . --script res://tests/sponsor_tests.gd


func _initialize() -> void:
	_test_files()
	_test_default_league()
	_test_arenas()
	_test_no_countries()
	_test_saving()
	_finish()


func _test_files() -> void:
	_check(Sponsors.problem(["JOE'S PIZZA", {"name": "CITY BANK", "color": "#ff0000"}]) == "", "plain names and full sponsors can be mixed")
	_check(Sponsors.problem("JOE'S PIZZA") != "", "sponsors that aren't a list are refused")
	_check(Sponsors.problem([{"lines": ["Hello"]}]) != "", "a sponsor without a name is refused")
	_check(Sponsors.problem([{"name": "A", "color": "bluish"}]) != "", "a made-up color is refused")
	_check(Sponsors.problem([{"name": "A", "lines": "Hello"}]) != "", "slogans that aren't a list are refused")
	var table := {"CAN": {}, "USA": {}}
	var teams: Array = [{"id": "AAA", "country": "CAN"}, {"id": "BBB"}]
	_check(Sponsors.country_problem({"teams": teams, "sponsors": ["A", {"name": "B", "country": "USA"}, {"name": "C", "countries": ["CAN", "USA"]}]}, table) == "", "countries are optional for teams and sponsors")
	_check("Sponsor 2" in Sponsors.country_problem({"teams": teams, "sponsors": ["A", {"name": "B", "country": "UAS"}]}, table), "a sponsor's made-up country is refused")
	_check("Sponsor 1" in Sponsors.country_problem({"teams": teams, "sponsors": [{"name": "B", "countries": "USA"}]}, table), "countries that aren't a list are refused")
	var loader := LeagueLoader.new()
	var data := loader.read_pack(LeagueLoader.DEFAULT_PACK)
	data["teams"][3]["country"] = "FLA"
	_check(loader.build(data, LeagueLoader.DEFAULT_PACK, 1) == null and "Team TPA" in loader.error and "FLA" in loader.error, "a team's made-up country is refused: %s" % loader.error)
	var filled := Sponsors.complete(["JOE'S PIZZA"])
	_check(filled[0]["name"] == "JOE'S PIZZA" and filled[0].has("color") and filled[0].has("ink"), "a plain name is given colors")


## The names of the companies in an arena or a game.
func _names(ads: Array[Dictionary]) -> Array:
	return ads.map(func(ad: Dictionary) -> String: return ad["name"])


func _test_default_league() -> void:
	_check(Sponsors.FAR_PLACES == Bowl.AD_PLACES_FAR.size() and Sponsors.NEAR_PLACES == Bowl.AD_PLACES_NEAR.size(), "there is an ad for every place on the boards")
	var league := _new_league()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var lines := {}
	var side_by_side := true
	var once := true
	var on_tv := true
	var fewest_orders := 100
	for home in league.teams:
		var here := Sponsors.for_arena(league.sponsors, home, league.teams)
		var orders := {}
		for i in 60:
			var ads := Sponsors.for_game(here, rng)
			var names := _names(ads)
			orders[",".join(names)] = true
			for ad in ads:
				lines[ad["line"]] = true
			side_by_side = side_by_side and names.slice(2, 4) in [["LUCKY GUY", "SAMESONG"], ["SAMESONG", "LUCKY GUY"]]
			# A slogan is no use where nobody can read it, so all of them are where the TV camera looks: on the far side,
			# or behind a goal, which it sees whenever the play is there.
			var seen := names.slice(0, Sponsors.FAR_PLACES) + names.slice(-Sponsors.END_PLACES)
			for sponsor in here:
				on_tv = on_tv and (not sponsor.has("lines") or sponsor["name"] in seen)
				once = once and names.count(sponsor["name"]) <= 1
			once = once and ads.size() == Sponsors.FAR_PLACES + Sponsors.NEAR_PLACES + Sponsors.END_PLACES
		fewest_orders = mini(fewest_orders, orders.size())
	_check(once, "every place has an ad, and nobody has two")
	_check(on_tv, "everyone with a slogan is where the TV camera looks")
	_check(Sponsors.two_lines("HOT. MOSTLY ROUND.") == PackedStringArray(["HOT.", "MOSTLY ROUND."]) and Sponsors.two_lines("HELLO").size() == 1, "slogans split into two lines")
	_check(side_by_side, "LUCKY GUY and SAMESONG are beside each other at centre ice in every arena")
	_check(fewest_orders > 50, "the ads move around: at least %d orders in 60 games" % fewest_orders)
	var unseen: Array[String] = []
	for sponsor in league.sponsors:
		var rival := Sponsors.rival_of(league.sponsors, sponsor)
		_check(rival.is_empty() or rival.get("rival", "") == sponsor["name"], "%s: a rivalry goes both ways" % sponsor["name"])
		if not sponsor.has("lines") or not ["USA", "CAN"].any(func(code: String) -> bool: return Sponsors._is_everywhere(sponsor) or code in Sponsors._countries(sponsor)):
			continue
		for line: String in sponsor["lines"] + sponsor.get("jabs", []):
			if not lines.has(line):
				unseen.append(line)
	_check(unseen.is_empty(), "every American and Canadian slogan and jab gets its turn %s" % [unseen])


func _test_arenas() -> void:
	var league := _new_league()
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var everywhere := ["DECENT BUY", "PITY CITY", "LUCKY GUY", "SAMESONG"]
	var arenas := {}
	var uses := {}
	var together := {"USA": 0, "CAN": 0}
	var at_home := true
	var always := true
	var fair := true
	for home in league.teams:
		var here := Sponsors.for_arena(league.sponsors, home, league.teams)
		var names := _names(here)
		always = always and everywhere.all(func(name: String) -> bool: return name in names)
		var locals := here.filter(func(sponsor: Dictionary) -> bool: return not Sponsors._is_everywhere(sponsor))
		at_home = at_home and locals.size() == Sponsors.LOCAL_ADS
		var jabs: Array = []
		for sponsor: Dictionary in locals:
			at_home = at_home and home.country in Sponsors._countries(sponsor)
			uses[sponsor["name"]] = int(uses.get(sponsor["name"], 0)) + 1
			if Sponsors.rival_of(here, sponsor).is_empty():
				jabs.append_array(sponsor.get("jabs", []))
			elif sponsor["name"] in ["LOWISH", "DUMBBELL"]:
				together[home.country] += 1
		for i in 40:
			fair = fair and not Sponsors.for_game(here, rng).any(func(ad: Dictionary) -> bool: return ad["line"] in jabs)
		names.sort()
		arenas[",".join(names)] = home.id
	var canadian := league.teams.filter(func(team: Team) -> bool: return team.country == "CAN").map(func(team: Team) -> String: return team.id)
	canadian.sort()
	_check(canadian == ["CGY", "HFX", "MTL", "QUE", "SAS", "TOR", "VAN", "WPG"] and league.teams.all(func(team: Team) -> bool: return team.country in ["CAN", "USA"]), "every team has a country")
	_check(at_home, "every arena has %d companies of its own country and none of another" % Sponsors.LOCAL_ADS)
	_check(always, "%s are in every arena" % ", ".join(everywhere))
	_check(arenas.size() == league.teams.size(), "no two arenas have the same companies")
	for code: String in ["USA", "CAN"]:
		var counts := league.sponsors.filter(func(sponsor: Dictionary) -> bool: return code in Sponsors._countries(sponsor)).map(func(sponsor: Dictionary) -> int: return int(uses.get(sponsor["name"], 0)))
		_check(counts.size() == 10 and counts.min() > 0, "all 10 companies of %s are seen, in %d to %d arenas" % [code, counts.min(), counts.max()])
		_check(together[code] > 0, "the rivals of %s meet in %d arenas" % [code, together[code]])
	_check(fair, "no jabs when the rival isn't in the arena")
	# The same all season: after games, after loading and with the teams in another order.
	var before := league.teams.map(func(team: Team) -> Array: return _names(Sponsors.for_arena(league.sponsors, team, league.teams)))
	SeasonCycle.start_season(league)
	league.sim_until(3)
	var loaded := _copy(league)
	var same := true
	for i in league.teams.size():
		same = same and _names(Sponsors.for_arena(league.sponsors, league.teams[i], league.teams)) == before[i]
		same = same and _names(Sponsors.for_arena(loaded.sponsors, loaded.teams[i], loaded.teams)) == before[i]
	_check(same, "an arena keeps its companies all season and after loading")
	var state := league.rng.state
	for team in league.teams:
		Sponsors.for_arena(league.sponsors, team, league.teams)
	_check(league.rng.state == state, "choosing them leaves the league's luck alone")


## League packs from before sponsors and teams had countries.
func _test_no_countries() -> void:
	var loader := LeagueLoader.new()
	var data := loader.read_pack(LeagueLoader.DEFAULT_PACK)
	for team: Dictionary in data["teams"]:
		team.erase("country")
	data["sponsors"] = data["sponsors"].slice(0, 12)
	var league := loader.build(data, LeagueLoader.DEFAULT_PACK, 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var all := _names(league.sponsors)
	all.sort()
	var everywhere := true
	for team in league.teams:
		var names := _names(Sponsors.for_game(Sponsors.for_arena(league.sponsors, team, league.teams), rng))
		names.sort()
		everywhere = everywhere and names == all
	_check(everywhere and all.size() == 12, "without countries every sponsor is in every arena, once")
	# Teams with a country, but nobody from there.
	league.teams[0].country = "SWE"
	_check(Sponsors.for_arena(league.sponsors, league.teams[0], league.teams).size() == 12, "a team from a country without companies gets the others")
	# A small league still shows every company.
	var few: Array[Team] = [Team.from_dict({"id": "A", "country": "USA"}), Team.from_dict({"id": "B", "country": "USA"})]
	var seen := {}
	for team in few:
		for sponsor in Sponsors.for_arena(_new_league().sponsors, team, few):
			if not Sponsors._is_everywhere(sponsor):
				seen[sponsor["name"]] = true
	_check(seen.size() == 10, "two American teams share all %d American companies" % seen.size())


func _test_saving() -> void:
	var league := _new_league()
	var loaded := League.from_dict(JSON.parse_string(JSON.stringify(league.to_dict())))
	_check(JSON.stringify(loaded.sponsors, "", true) == JSON.stringify(league.sponsors, "", true), "sponsors are saved and loaded")
	var data := league.to_dict()
	data["sponsors"] = ["GLACIER COLA", "HARBOUR BANK"]
	var old := League.from_dict(JSON.parse_string(JSON.stringify(data)))
	_check(old.sponsors.size() == 2 and old.sponsors[0]["name"] == "GLACIER COLA", "older saves with plain names still load")
	# A save from before teams had a country.
	var path := "user://test_sponsors_%d.json" % OS.get_process_id()
	for own: bool in [false, true]:
		data = JSON.parse_string(JSON.stringify(league.to_dict(), "", true, true))
		data["sponsors"] = ["JOE'S PIZZA", "DECENT BUY"] if own else data["sponsors"].slice(0, 12)
		for team: Dictionary in data["teams"]:
			team.erase("country")
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify(data, "", true, true))
		file.close()
		old = League.load_save(path)
		if own:
			_check(old.sponsors.size() == 2 and old.teams[0].country == "", "an old save with its own companies keeps them")
		else:
			_check(_state(old) == _state(league), "an old save with the game's companies gets the new ones, and nothing else changes")
	DirAccess.remove_absolute(path)
