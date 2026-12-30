extends "res://tests/test_base.gd"
## Checks the leagues around the main one: farm teams, juniors, colleges and leagues abroad. Run from the project folder with:
##   godot --headless --path . --script res://tests/world_tests.gd

const PACK := "user://test_world_pack"


func _initialize() -> void:
	var league := _league_of(8, 3)
	_test_teams()
	_test_homes(league)
	_test_lineups(league)
	_test_places(league)
	_test_signing(_league_of(8, 6))
	_test_call_ups(_league_of(8, 4))
	_test_years(league)
	_test_leaving()
	_test_faces()
	_test_old_saves()
	_test_same_luck()
	_test_packs()
	_test_light_games()
	_finish()


## Problems that should never happen out there.
func _world_problems(league: League) -> Array[String]:
	var world := league.world
	# The game does this after each day and when a page about the farm team opens.
	world.sync(league)
	var found: Array[String] = []
	var places := {}
	for world_league in world.leagues:
		for team in world_league.teams:
			for player in team.roster:
				if places.has(player):
					found.append("%s plays in two places" % player.full_name())
				places[player] = team
				if world.club_of(player) != team:
					found.append("%s isn't on the list of his club" % player.full_name())
				if player.nationality == "" or player.hometown == "":
					found.append("%s is from nowhere" % player.full_name())
	var farm_age := int(world.settings["farm_age"])
	for team in league.teams:
		for player in team.reserves:
			if places.get(player) == null:
				found.append("%s of %s has nowhere to play" % [player.full_name(), team.id])
			elif Loans.is_away(player):
				if places[player] != Loans.club_of(world, player):
					found.append("%s isn't with the club he is on loan to" % player.full_name())
			elif player.age >= farm_age and places[player] != world.farm_of(team):
				found.append("%s (%d) isn't with his farm team" % [player.full_name(), player.age])
		for player in team.roster:
			if places.has(player):
				found.append("%s plays for %s and %s" % [player.full_name(), team.id, places[player].id])
	for player in league.free_agents:
		if places.has(player):
			found.append("%s is a free agent with a club" % player.full_name())
	if league.phase == League.SEASON and not league.draft.prospects.is_empty():
		for player in league.draft.prospects:
			if places.get(player) == null:
				found.append("prospect %s has nowhere to play" % player.full_name())
	return found


func _say(problems: Array[String]) -> void:
	for problem in problems.slice(0, 5):
		print("      ", problem)


func _test_teams() -> void:
	var data := LeagueLoader.new().read_pack(LeagueLoader.DEFAULT_PACK)
	var league := _new_league(2)
	var farms := {}
	var wrong := 0
	for team in league.teams:
		var farm := league.world.farm_of(team)
		farms[farm] = true
		if farm == null or league.teams.any(func(other: Team) -> bool: return other.city == farm.city):
			wrong += 1
	_check(farms.size() == (data["teams"] as Array).size() and wrong == 0, "every main league team has its own farm team in another city")
	var pros := {}
	var young := {}
	var twice := {}
	for world_league in league.world.leagues:
		var cities := {}
		for team in world_league.teams:
			twice[team.full_name()] = int(twice.get(team.full_name(), 0)) + 1
			cities[team.city] = true
		if cities.size() != world_league.teams.size():
			print("      two teams in one city in ", world_league.name)
		for code in world_league.countries:
			var list := pros if world_league.is_pro() else young
			list[code] = int(list.get(code, 0)) + 1
	_check(twice.values().all(func(count: int) -> bool: return count == 1), "no two teams share a name")
	_check(young["CAN"] == 3 and young["USA"] == 2, "Canada has three leagues for the young, and the US a college and a high school league")
	var both := pros.keys().filter(func(code: String) -> bool: return not code in ["CAN", "USA"] and pros[code] == 1 and young.get(code, 0) == 1)
	_check(both.size() == 8 and pros.size() == 10, "eight countries abroad have two leagues each")
	_check(_world_problems(league).is_empty(), "everyone has a country and a place to play")
	_say(_world_problems(league))


func _test_homes(league: League) -> void:
	var world := league.world
	var closest := func(country: String, age: int) -> Array:
		var found: Array = []
		for world_league in world.leagues:
			if world_league.kind != "farm" and world._is_home(country, "", age, world_league):
				for code in world_league.countries:
					if not code in found:
						found.append(code)
		return found
	_check(closest.call("NOR", 17) == ["SWE"] and closest.call("EST", 25) == ["LAT"] and closest.call("AUT", 17) == ["CZE"], "players without a league at home belong to the closest country")
	var astray := 0
	for world_league in world.leagues:
		var guests := 0
		var count := 0
		for team in world_league.teams:
			for player in team.roster:
				count += 1
				guests += 0 if world.is_home(player, world_league) or world_league.kind == "farm" else 1
				if not world_league.takes_age(player.age):
					astray += 1
		if guests > count * (world_league.imports + 0.02):
			astray += 100
			print("      %s has %d of %d from elsewhere" % [world_league.name, guests, count])
	_check(astray == 0, "every league has players of the right age, mostly from home")
	var player := Player.from_dict(league.teams[0].roster[0].to_dict())
	var answers := {}
	for i in 5:
		player.nationality = ""
		player.hometown = ""
		world.people.guess(player)
		answers[player.nationality + player.hometown] = true
	_check(answers.size() == 1, "the same older player always gets the same home")
	player.first_name = "Pekka"
	player.last_name = world.people._names["countries"]["FIN"]["last"][0]
	var finns := 0
	for i in 40:
		player.id = 1000 + i
		player.nationality = ""
		player.hometown = ""
		world.people.guess(player)
		finns += 1 if player.nationality == "FIN" else 0
	_check(finns > 10, "an older player's name points to his country (%d of 40)" % finns)


## A lineup depends on contracts, injuries and ratings, and none of them tells the club.
func _test_lineups(league: League) -> void:
	var club: WorldTeam = league.world.farm_of(league.teams[0])
	club.dress()
	_check(not club.is_out_of_date(), "a club keeps its lineup while nothing happens")
	var player := club.roster[0]
	var years := player.contract_years
	player.contract_years = 0 if years > 0 else 2
	_check(club.is_out_of_date(), "it picks another when a contract changes")
	player.contract_years = years
	player.injury_days = 5
	_check(club.is_out_of_date(), "and when somebody is hurt")
	player.injury_days = 0
	_check(not club.is_out_of_date(), "and none when all is as it was")


func _test_places(league: League) -> void:
	var prospects := league.draft.prospects
	_check(prospects.size() >= WorldYear.class_size(league) and prospects.all(func(player: Player) -> bool: return player.age == 18 and league.world.club_of(player) != null), "the draft class is made of 18-year-olds who play somewhere")
	SeasonCycle.let_assistant_handle(league)
	SeasonCycle.advance(league)
	league.sim_until(league.day + 60)
	var played := 0
	for player in prospects:
		league.world.club_of(player).count_games()
		played += 1 if int(player.club_stats.get("gp", 0)) > 0 else 0
	_check(played > prospects.size() * 0.7, "prospects have numbers this season (%d of %d)" % [played, prospects.size()])
	var wrong := 0
	for world_league in league.world.leagues:
		var wins := 0
		var lost := 0
		for team in world_league.teams:
			wins += team.count("w")
			lost += team.count("l") + team.count("otl")
			var goals := 0
			for player in team.roster:
				goals += int(player.club_stats.get("g", 0))
			if goals > team.count("gf"):
				wrong += 1
		if wins != lost or wins == 0:
			wrong += 1
	_check(wrong == 0, "results, standings and players' goals agree")


func _test_signing(league: League) -> void:
	SeasonCycle.let_assistant_handle(league)
	SeasonCycle.advance(league)
	var team := league.teams[0]
	var player: Player = league.world._available(league)[0]
	var problem := league.world.sign(league, team, player, int(league.rules["minimum_salary"]), 1)
	_check(problem == "" and player in team.everyone() and league.team_of(player) == team, "a professional from another league can be signed (%s)" % problem)
	league.world.sync(league)
	_check(_world_problems(league).is_empty() and _broken_rules(league).is_empty(), "and then plays for nobody else")
	_say(_world_problems(league) + _broken_rules(league))
	_check(league.world.leagues.all(func(world_league: WorldLeague) -> bool: return world_league.is_pro() or not world_league.teams.any(func(club: WorldTeam) -> bool: return club.roster.any(func(young: Player) -> bool: return league.world.can_sign(league, young) and young.age < 20))),
		"nobody younger than 20 can be signed away")


func _test_call_ups(league: League) -> void:
	var team := league.teams[0]
	league.user_team = team
	SeasonCycle.let_assistant_handle(league)
	SeasonCycle.advance(league)
	var farm := league.world.farm_of(team)
	var who: Player = null
	for player in team.reserves:
		if player.age >= 20 and player.contract_years > 0 and not player.is_goalie():
			who = player
	if who == null:
		who = team.roster.filter(func(player: Player) -> bool: return player.position == "D")[-1]
		Rosters.send_down(league, team, who)
	league.world.sync(league)
	_check(who in farm.roster, "a reserve plays for the farm team")
	while team.roster.size() >= Rosters.active_limit(league):
		team.reserves.append(team.roster.pop_back())
	_check(Rosters.call_up(league, team, who) == "", "he can be called up")
	league.world.sync(league)
	_check(not who in farm.roster and league.world.club_of(who) == null, "and leaves the farm team")
	Rosters.send_down(league, team, who)
	league.world.sync(league)
	_check(who in farm.roster and farm.roster.count(who) == 1, "and comes back when he is sent down")
	for automatic: bool in [true, false]:
		league.world.auto_call_ups = automatic
		var centers := team.roster.filter(func(player: Player) -> bool: return player.position == "C")
		for center: Player in centers:
			center.injury = "sore knee"
			center.injury_days = 20
		var spare: Player = league.world._available(league).filter(func(player: Player) -> bool: return player.position == "C" and player.is_healthy())[0]
		league.world.sign(league, team, spare, int(league.rules["minimum_salary"]), 1)
		if spare in team.roster:
			Rosters.leave(team, spare)
			team.reserves.append(spare)
		while team.roster.size() >= Rosters.active_limit(league):
			for player in team.roster:
				if player.position != "C":
					Rosters.leave(team, player)
					team.reserves.append(player)
					break
		var before := team.roster.size()
		league.world._call_up_and_send_down(league)
		_check((team.roster.size() > before) == automatic, "a short bench is filled from the farm" if automatic else "but not when the GM wants to do it himself")
		for center: Player in centers:
			center.injury_days = 0


func _test_years(league: League) -> void:
	var broken: Array[String] = []
	var world := league.world
	_play_until(league, 2027, League.SEASON)
	broken.append_array(_world_problems(league) + _broken_rules(league))
	_check(world.leagues.all(func(world_league: WorldLeague) -> bool: return world_league.history.size() == 1 and world_league.history[0]["champion"] != ""), "every league finds a champion")
	var in_junior := 0
	var on_farm := 0
	for team in league.teams:
		for player in team.reserves:
			if int(player.drafted.get("year", 0)) == 2027:
				on_farm += 1 if world.club_of(player).parent != "" else 0
				in_junior += 1 if world.club_of(player).parent == "" else 0
	_check(in_junior > 10 and on_farm == 0, "drafted 18- and 19-year-olds stay in junior, college or abroad (%d)" % in_junior)
	league.sim_until(league.day + 40)
	var text := _state(league)
	var copy := _copy(league)
	_check(_state(copy) == text, "a loaded save is the same as the league")
	_check(_world_problems(copy).is_empty(), "and everyone is still in his place")
	_say(_world_problems(copy))
	for one: League in [league, copy]:
		one.sim_until(one.day + 20)
	_check(_numbers(league) == _numbers(copy), "and the other leagues go on the same way")
	for year in 3:
		_play_until(league, 2028 + year, League.SEASON)
		broken.append_array(_world_problems(league) + _broken_rules(league))
	_check(broken.is_empty(), "nobody is lost or in two places over four years")
	_say(broken)
	var with_path := 0
	for player in league.draft.prospects:
		with_path += 1 if player.path.size() >= 2 else 0
	_check(with_path > league.draft.prospects.size() / 2, "prospects come with a history (%d of %d)" % [with_path, league.draft.prospects.size()])
	var total := world.everyone().size()
	var places := 0
	for world_league in world.leagues:
		places += world_league.teams.size() * 22
	_check(absi(total - places) < places * 0.06, "the world stays the same size (%d players)" % total)


## The standings of all other leagues.
func _numbers(league: League) -> String:
	var parts: Array = []
	for world_league in league.world.leagues:
		for team in world_league.teams:
			parts.append([team.id, team.count("w"), team.count("gf"), team.count("ga")])
	return str(parts)


## Reserves who are released don't stay with their farm team as well.
func _test_leaving() -> void:
	var league := _league_of(6, 5, {"games_per_team": 4})
	league.user_team = league.teams[0]
	SeasonCycle.let_assistant_handle(league)
	SeasonCycle.advance(league)
	league.world.sync(league)
	var farm := league.world.farm_of(league.user_team)
	var released := league.user_team.reserves.filter(func(player: Player) -> bool: return league.world.club_of(player) == farm)
	Rosters.release(league, league.user_team, released[0])
	_check(league.world.club_of(released[0]) == null and not league.world.can_sign(league, released[0]), "a reserve who is released can't be signed twice")


## Players who have been in the main league keep their face and their style in a save.
func _test_faces() -> void:
	var league := _league_of(6, 5, {"games_per_team": 4})
	_play_until(league, league.year + 1, League.SEASON)
	var copy := _copy(league)
	var known := 0
	var changed := 0
	for player in league.world.everyone():
		if player.tendencies.is_empty() or World.spoken_for(league).has(player.id):
			continue
		known += 1
		var other: Player = copy.world.player_by_id(player.id)
		copy.world.fill_in(copy, other)
		for section in PlayerRandomizer.SECTIONS:
			if PlayerRandomizer.section_of(player, section) != PlayerRandomizer.section_of(other, section):
				changed += 1
	_check(known > 0 and changed == 0, "players keep their looks, gear and style in a save (%d players, %d changes)" % [known, changed])
	# A picture in a list, before anyone opened his page, shows the face he has on it.
	var strangers := copy.world.everyone().filter(func(player: Player) -> bool: return player.looks.is_empty())
	var wrong := 0
	Portraits.odds = copy.odds
	for player: Player in strangers:
		Portraits.ask(player, null, Portraits.Kind.BUST)
		var seen := [player.looks.duplicate(), player.gear.duplicate()]
		copy.world.fill_in(copy, player)
		if seen[0].size() < PlayerRandomizer.fields_for("looks", player).size() or seen != [player.looks, player.gear]:
			wrong += 1
	_check(not strangers.is_empty() and wrong == 0, "a picture of a farm player shows his own face (%d players, %d wrong)" % [strangers.size(), wrong])


func _test_old_saves() -> void:
	for phase: String in [League.PRESEASON, League.SEASON, League.PLAYOFFS, League.DRAFT, League.FREE_AGENCY]:
		var league := _league_of(6, 9)
		_play_until(league, 2026, phase)
		if phase == League.SEASON:
			league.sim_until(30)
		var data: Dictionary = JSON.parse_string(JSON.stringify(league.to_dict()))
		data.erase("world")
		(data["names"] as Dictionary).erase("countries")
		(data["names"] as Dictionary).erase("table")
		for team: Dictionary in data["teams"]:
			for list: String in ["roster", "reserves"]:
				for player: Dictionary in team.get(list, []):
					for key: String in ["nationality", "hometown", "club_stats", "path"]:
						player.erase(key)
		var path := "user://test_old_%d.json" % OS.get_process_id()
		var results: Array[String] = []
		var loaded: League
		for i in 2:
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_string(JSON.stringify(data))
			file.close()
			loaded = League.load_save(path)
			results.append(str(loaded.teams.map(func(team: Team) -> Array: return team.everyone().map(func(player: Player) -> String: return player.nationality + player.hometown))))
		DirAccess.remove_absolute(path)
		var same := loaded.world != null
		for i in league.teams.size():
			same = same and loaded.teams[i].everyone().map(func(player: Player) -> Array: return [player.id, player.overall(), player.salary]) == league.teams[i].everyone().map(func(player: Player) -> Array: return [player.id, player.overall(), player.salary]) \
				and loaded.teams[i].count("w") == league.teams[i].count("w")
		_check(same and results[0] == results[1] and not "\"\"" in results[0], "an old save from the %s gets a world, and keeps its players and standings" % phase)
		var problems := _world_problems(loaded)
		_play_until(loaded, 2027, League.SEASON)
		problems.append_array(_world_problems(loaded) + _broken_rules(loaded))
		_check(problems.is_empty(), "and it goes on into the next year")
		_say(problems)


func _test_same_luck() -> void:
	var one := _league_of(4, 12)
	var two := _league_of(4, 12)
	for league: League in [one, two]:
		_play_until(league, 2027, League.PRESEASON)
	_check(_state(one) == _state(two), "the same luck gives the same world")


func _test_packs() -> void:
	for size: int in [2, 5, 40]:
		var league := _league_of(size, 5)
		var farms := {}
		for team in league.teams:
			farms[league.world.farm_of(team)] = true
		_check(farms.size() == size and not farms.has(null) and _world_problems(league).is_empty(), "%d teams get %d farm teams" % [size, size])
	var data := LeagueLoader.new().read_pack(LeagueLoader.DEFAULT_PACK)
	data["teams"] = data["teams"].slice(0, 4)
	var own := {"name": "Beer League", "country": "GER", "kind": "junior", "ages": [15, 20], "level": 40, "teams": [{"id": "AAA", "city": "Aachen", "name": "Aces"}, {"id": "BBB", "city": "Bonn", "name": "Bees"}]}
	var league := _load(data, {"leagues/germany_2.json": own, "settings.json": {"farm_age": 19}})
	_check(league != null and league.world.league_by_id("germany_2").name == "Beer League" and league.world.league_by_id("sweden_1") != null, "a pack can replace one league and keep the others")
	league = _load(data, {"settings.json": {"enabled": false}})
	_check(league != null and league.world == null, "a pack can switch the other leagues off")
	if league:
		_play_until(league, 2027, League.SEASON)
		_check(_broken_rules(league).is_empty() and _copy(league).world == null, "and plays on without them")
	for wrong: Array in [
			[{"leagues/x.json": own.merged({"country": "XXX"}, true)}, "XXX"], [{"leagues/x.json": own.merged({"kind": "pub"}, true)}, "kind"],
			[{"leagues/x.json": own.merged({"ages": 5}, true)}, "ages"], [{"leagues/x.json": own.merged({"teams": []}, true)}, "teams"],
			[{"leagues/x.json": own.merged({"level": "good"}, true)}, "level"], [{"settings.json": {"farm_age": 90}}, "farm age"],
			[{"countries.json": {"countries": {"CAN": {"share": 1, "position": [1]}}}}, "position"], [{"leagues/x.json": "{ oops"}, "line 1"]]:
		var result := _load(data, wrong[0])
		_check(result == null and str(wrong[1]) in _error, "a mistake is explained: %s" % _error.trim_prefix(PACK))
	_clean(PACK)


var _error := ""


func _load(data: Dictionary, files: Dictionary) -> League:
	_clean(PACK)
	DirAccess.make_dir_recursive_absolute(PACK + "/world/leagues")
	_write(PACK + "/league.json", data)
	for file: String in files:
		_write(PACK + "/world/" + file, files[file])
	var loader := LeagueLoader.new()
	var league := loader.load_pack(PACK, 7)
	_error = loader.error
	return league


func _write(path: String, content: Variant) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(content if content is String else JSON.stringify(content))
	file.close()


func _clean(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for inside in DirAccess.get_directories_at(folder):
		_clean(folder.path_join(inside))
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)


## The light simulation should value players about like the full engine does: the same two teams, one of them made better.
func _test_light_games() -> void:
	var league := _league_of(8, 3)
	var farm: WorldLeague = league.world.league_of(league.world.farm_of(league.teams[0]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var model := farm.teams[1]
	var better := WorldTeam.new()
	better.id = "farm/BET"
	for player in model.roster:
		var copy := Player.from_dict(player.to_dict())
		copy.id += 100000
		if not copy.is_goalie():
			for key: String in copy.ratings:
				copy.set_rating(key, mini(roundi(copy.rating(key)) + 4, 99))
		better.roster.append(copy)
	farm.goalie_level = 0.0
	for player in model.roster:
		if player.is_goalie():
			farm.goalie_level = maxf(farm.goalie_level, player.overall())
	var shares: Array[float] = []
	for games: int in [300, 6000]:
		var wins := 0
		for i in games:
			var home := better if i % 2 == 0 else model
			var away := model if i % 2 == 0 else better
			var side := i % 2
			if games == 300:
				wins += 1 if GameSim.play(home, away, league.rules, rng).winner() == side else 0
			else:
				var goals: Array = farm._play(home, away, rng, false)["goals"]
				wins += 1 if goals[side] > goals[1 - side] else 0
		shares.append(float(wins) / games)
	_check(absf(shares[0] - shares[1]) < 0.1, "four points better skaters win about as often as in the full engine (%.0f%% and %.0f%%)" % [shares[1] * 100, shares[0] * 100])
	var skilled := 0.0
	var count := 0
	for world_league in league.world.leagues:
		world_league.play_until(1.0, rng)
		for team in world_league.teams:
			skilled += team.count("gf")
			count += team.played
	_check(absf(skilled / count - 3.1) < 0.3, "about as many goals as in the main league (%.2f a game)" % (skilled / count))