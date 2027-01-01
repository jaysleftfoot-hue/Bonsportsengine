extends SceneTree
## Checks the framework and prints scoring averages. Run from the project folder with:
##   godot --headless --path . --script res://tests/run_tests.gd

const SAVE_PATH := "user://test_save.json"

var _failures := 0


func _initialize() -> void:
	_test_every_pack()
	_test_schedule_sizes()
	_test_big_schedule()
	_test_season_and_save()
	_test_team_graphics()
	_test_arenas()
	_test_captains()
	_test_weather()
	print("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## Every team has a captain and two alternates, and the letters stay with them until they leave.
func _test_captains() -> void:
	var league := _new_league()
	var right := func(team: Team) -> bool:
		var worn: Array = team.roster.filter(func(player: Player) -> bool: return Captains.letter(player, team) != "")
		return worn.size() == 3 and team.alternates.size() == 2 and worn.all(Captains.can_wear) and worn.any(func(player: Player) -> bool: return player.id == team.captain)
	_check(league.teams.all(right), "every team has a captain and two alternates, none of them a goalie")
	var team := league.teams[0]
	var before := [team.captain, team.alternates.duplicate()]
	Captains.fill(league)
	_check(before == [team.captain, team.alternates], "nobody loses his letter for no reason")
	var data: Dictionary = JSON.parse_string(JSON.stringify(league.to_dict()))
	var copy := League.from_dict(data)
	_check(copy.teams[0].captain == team.captain and copy.teams[0].alternates == team.alternates, "the letters survive saving")
	for entry: Dictionary in data["teams"]:
		entry.erase("captain")
		entry.erase("alternates")
	_check(League.from_dict(data).teams.all(right), "an older save gets captains")
	var others: Array = team.roster.filter(func(player: Player) -> bool: return Captains.can_wear(player) and Captains.letter(player, team) == "")
	var old := team.captain
	Captains.make_captain(team, others[0])
	_check(Captains.letter(others[0], team) == "C" and old in team.alternates and right.call(team), "the GM can name a captain, and the old one gets an A")
	Captains.make_alternate(team, others[1])
	_check(Captains.letter(others[1], team) == "A" and right.call(team), "and an alternate")
	team.roster.erase(others[0])
	league.teams[1].roster.append(others[0])
	Captains.fill(league)
	_check(Captains.letter(others[0], league.teams[1]) == "" and right.call(team) and right.call(league.teams[1]), "a captain who leaves is replaced, and brings no letter along")


## Teams without an arena share the built-in ones evenly, and nothing wrong in the data stops the game.
func _test_arenas() -> void:
	var teams: Array[Team] = []
	for i in 14:
		var team := Team.new()
		team.id = "T%d" % i
		teams.append(team)
	teams[3].arena = "barn"
	ArenaDesign.assign(teams)
	var counts := {}
	for team in teams:
		counts[team.arena] = int(counts.get(team.arena, 0)) + 1
	_check(counts.size() == ArenaDesign.BUILT_IN.size() and counts.values().max() - counts.values().min() <= 1, "teams without an arena are spread evenly")
	_check(teams[3].arena == "barn", "a chosen arena is kept")
	var again: Array[Team] = []
	for team in teams:
		var twin := Team.new()
		twin.id = team.id
		again.append(twin)
	again[3].arena = "barn"
	ArenaDesign.assign(again)
	_check(range(14).all(func(i: int) -> bool: return teams[i].arena == again[i].arena), "arenas are given out the same way every time")
	var league := _new_league()
	var data: Dictionary = JSON.parse_string(JSON.stringify(league.to_dict()))
	var copy := League.from_dict(data)
	_check(range(league.teams.size()).all(func(i: int) -> bool: return league.teams[i].arena == copy.teams[i].arena), "arenas survive saving")
	for team: Dictionary in data["teams"]:
		team.erase("arena")
	_check(League.from_dict(data).teams.all(func(team: Team) -> bool: return ArenaDesign.exists(team.arena, team)), "an older save gets arenas")
	var odd := Team.new()
	odd.arena = "no such place"
	_check(ArenaDesign.for_team(odd) == ArenaDesign.read(ArenaDesign.FALLBACK, odd), "an unknown arena falls back to the usual one")
	var folder := "user://test_arenas/arenas"
	DirAccess.make_dir_recursive_absolute(folder)
	for text: Array in [["mine", "{ \"base\": \"barn\", \"house_light\": 0.4 }"], ["broken", "{ not an arena"]]:
		var file := FileAccess.open(folder.path_join(text[0] + ".json"), FileAccess.WRITE)
		file.store_string(text[1])
		file.close()
	odd.graphics = ["user://test_arenas/ODD"]
	odd.arena = "mine"
	var mine := ArenaDesign.for_team(odd)
	_check(mine["house_light"] == 0.4 and mine["roof"] == ArenaDesign.read("barn", odd)["roof"], "a player's own arena builds on another one")
	# Every built-in arena with every kind of decoration, on teams of the real league.
	for team in league.teams:
		var design := ArenaDesign.for_team(team)
		if not team.interior.is_empty():
			var plain := Team.from_dict(team.to_dict())
			plain.interior = {}
			if design == ArenaDesign.for_team(plain):
				_check(false, "the interior of %s changes nothing" % team.id)
	var looks := {}
	for team in league.teams:
		looks[str(ArenaDesign.for_team(team)) + str(team.primary)] = true
	_check(looks.size() == league.teams.size(), "no two teams have the same interior")
	league.teams[0].titles.assign([2027, 2030])
	var saved := League.from_dict(JSON.parse_string(JSON.stringify(league.to_dict())))
	_check(saved.teams[0].titles == league.teams[0].titles and saved.teams[0].interior == league.teams[0].interior, "interiors and championship banners survive saving")
	odd.arena = "broken"
	_check(ArenaDesign.for_team(odd).has("roof"), "a damaged arena file is no problem")
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(folder.get_base_dir())


## Weather fits the city and month, repeats, and never changes a result.
func _test_weather() -> void:
	var league := _new_league()
	var before := league.rng.state
	var plan := Opening.plan(league, league.fixtures[0])
	var same := _new_league()
	_check(plan == Opening.plan(same, same.fixtures[0]), "the same game always has the same weather")
	var saved := League.from_dict(JSON.parse_string(JSON.stringify(league.to_dict())))
	_check(plan == Opening.plan(saved, saved.fixtures[0]), "a saved league keeps its weather")
	_check(league.rng.state == before, "the opening takes no luck from the league")
	var snowy := {}
	for id: String in ["SDS", "ANC", "HOU"]:
		snowy[id] = 0
		for day in 60:
			var weather: Dictionary = Opening.plan_for(league.team_by_id(id), "2027-01-15", day)["weather"]
			if weather["sky"] == "snow" or float(weather["snow_cover"]) > 0.0:
				snowy[id] += 1
	_check(snowy["SDS"] == 0 and snowy["ANC"] > 50 and snowy["HOU"] < 6, "winter looks right in warm and cold places")
	var wintry := 0
	for team in league.teams:
		for day in 20:
			var weather: Dictionary = Opening.plan_for(team, "2027-06-10", day)["weather"]
			if weather["sky"] == "snow" or float(weather["snow_cover"]) > 0.0 or weather["leaves"] == "bare":
				wintry += 1
	_check(wintry == 0, "June has no snow and no bare trees")
	var normal: Dictionary = plan["weather"]
	var fine := true
	for bad: Variant in [null, 7, "nowhere", [], {"base": "nowhere"}, {"months": {"13": 4, "jan": "x"}}, {"months": [1, 2]},
			{"high": "warm", "low": {}, "latitude": "north", "wind": [1e30]}, {"towers": -50, "trees": "oak", "water": 3, "tower_height": 1e12, "ground": "lava"}]:
		var team := Team.new()
		team.id = "odd"
		team.city = "Atlantis"
		team.place = {"climate": bad, "scenery": bad}
		for date: String in ["2027-01-15", "2027-02-30", "never", ""]:
			var odd := Opening.plan_for(team, date, 1)
			fine = fine and (odd["weather"] as Dictionary).size() == normal.size() and MatchWeather.WATERS.has(odd["scenery"]["water"])
	_check(fine, "unknown cities and bad climates still give weather")
	var frozen := Team.new()
	frozen.city = "San Diego"
	frozen.place = {"climate": {"months": {"1": {"high": -20, "low": -28}}}, "scenery": "prairie"}
	_check(MatchWeather.climate_for(frozen)["high"][0] == -20.0 and MatchWeather.climate_for(frozen)["high"][6] > 15.0
		and MatchWeather.scenery_for(frozen)["towers"] == MatchWeather.scenery_for(league.team_by_id("SAS"))["towers"], "a team can change one month and borrow scenery")
	var was_on := Opening.is_on()
	Opening.set_on(not was_on)
	_check(Opening.is_on() != was_on, "the opening can be turned on and off")
	Opening.set_on(was_on)


## Good pictures are used, and damaged or odd ones never stop the game.
func _test_team_graphics() -> void:
	var league := _new_league()
	var team := league.teams[0]
	var folder := "user://test_graphics".path_join(team.id)
	DirAccess.make_dir_recursive_absolute(folder)
	team.graphics = [folder]
	_check(TeamArt.logo(team) == null and TeamArt.font(team) == null, "a team without pictures uses the built-in look")
	var image := Image.create_empty(300, 100, false, Image.FORMAT_RGB8)
	image.fill(Color.RED)
	image.save_jpg(folder.path_join("Logo.PNG"))
	var logo := TeamArt.logo(team)
	_check(logo != null and logo.get_width() == logo.get_height(), "a logo loads whatever its shape and file ending")
	for file: String in ["mask.png", "font.ttf", "settings.json", "lgoo.png"]:
		var broken := FileAccess.open(folder.path_join(file), FileAccess.WRITE)
		broken.store_string("not really a file")
		broken.close()
	_check(TeamArt.picture(team, "mask") == null and TeamArt.font(team) == null, "damaged files are skipped")
	_check(TeamArt.problems(league).size() >= 4, "damaged and misnamed files are reported")
	var copy := League.from_dict(JSON.parse_string(JSON.stringify(league.to_dict())))
	var found := copy.teams[0].graphics
	var own := League.own_graphics_folder(league.pack)
	var places: Array[String] = [own, own.replace(BseMods.folder().path_join("graphics"), BseMods.OLD_PICTURES), league.pack.path_join("graphics")]
	_check(copy.pack == league.pack and places.all(func(place: String) -> bool: return place.path_join(team.id) in found), "a saved league finds its graphics again")
	var odd := Team.new()
	odd.id = "up/and/away"
	league.teams.append(odd)
	league.find_graphics()
	_check(odd.graphics.is_empty(), "a team id can't point outside the graphics folder")
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(folder.get_base_dir())


func _check(passed: bool, what: String) -> void:
	print("PASS  " if passed else "FAIL  ", what)
	if not passed:
		_failures += 1


func _new_league(league_seed := 1) -> League:
	return LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, league_seed)


func _test_every_pack() -> void:
	for pack in LeagueLoader.find_packs():
		var loader := LeagueLoader.new()
		var league := loader.load_pack(pack, 1)
		_check(league != null, "league pack loads: %s %s" % [pack, loader.error])
		if league == null:
			continue
		var over_cap := 0
		for team in league.teams:
			if league.cap_space(team) < 0:
				over_cap += 1
		_check(over_cap == 0, "teams start under the cap")


func _test_schedule_sizes() -> void:
	for size: int in [2, 5, 16, 32]:
		var teams: Array[Team] = []
		for i in size:
			var team := Team.new()
			team.id = str(i)
			teams.append(team)
		var rng := RandomNumberGenerator.new()
		rng.seed = 1
		var target := 60
		var games := {}
		var home := {}
		var busy := {}
		var double_booked := false
		for fixture in ScheduleBuilder.build(teams, target, 2, rng):
			home[fixture.home.id] = int(home.get(fixture.home.id, 0)) + 1
			for team: Team in [fixture.home, fixture.away]:
				games[team.id] = int(games.get(team.id, 0)) + 1
				var key := "%s/%d" % [team.id, fixture.day]
				double_booked = double_booked or busy.has(key)
				busy[key] = true
		var fair := true
		for team in teams:
			fair = fair and absi(int(games[team.id]) - target) <= 1 and absi(int(home[team.id]) * 2 - int(games[team.id])) <= 4
		_check(fair and not double_booked, "%d-team schedule is balanced" % size)


## The full league plays rivals most, spreads its games over the week and never wears a team out.
func _test_big_schedule() -> void:
	var league := _new_league()
	var met := {}
	var days := {}
	var nights := {}
	var home := {}
	for fixture in league.fixtures:
		for pair: Array in [[fixture.home, fixture.away], [fixture.away, fixture.home]]:
			met[pair] = int(met.get(pair, 0)) + 1
			(days.get_or_add(pair[0], []) as Array).append(fixture.day)
		home[fixture.home] = int(home.get(fixture.home, 0)) + 1
		nights[fixture.day] = int(nights.get(fixture.day, 0)) + 1
	var right := true
	for pair: Array in met:
		var a: Team = pair[0]
		var b: Team = pair[1]
		right = right and int(met[pair]) == (4 if a.division == b.division else 3 if a.conference == b.conference else 2)
	_check(right and met.size() == 32 * 31, "84 games: 4 against each division rival, 3 in the conference and 2 outside it")
	var tired := 0
	var in_a_row := 0
	for team in league.teams:
		var own: Array = days[team]
		right = right and own.size() == 84 and absi(int(home[team]) - 42) <= 1
		for i in range(1, own.size()):
			right = right and own[i] > own[i - 1]
			in_a_row += 1 if own[i] == own[i - 1] + 1 else 0
			tired += 1 if i > 1 and own[i] == own[i - 2] + 2 else 0
	_check(right and tired == 0, "everyone plays 84 games, half at home, never three days running")
	var last := league.fixtures[-1].day
	_check(nights.size() > last * 0.85 and last < 200 and in_a_row > 32 * 6 and in_a_row < 32 * 18, "there are games on %d of %d days, up to %d a night; a team plays two days running %.1f times" % [
		nights.size(), last + 1, nights.values().max(), in_a_row / 32.0])


func _test_season_and_save() -> void:
	var league := _new_league()
	league.user_team = league.teams[0]
	league.sim_until(40)
	_check(league.save(SAVE_PATH) == OK, "league saves")
	var loaded := League.load_save(SAVE_PATH)
	_check(loaded != null, "league loads")
	# A loaded game gets new luck on purpose, so give both the same.
	loaded.luck.seed = league.luck.seed
	loaded.luck.state = league.luck.state
	DirAccess.remove_absolute(SAVE_PATH)

	var start := Time.get_ticks_msec()
	league.sim_until(9999)
	var elapsed := Time.get_ticks_msec() - start
	loaded.sim_until(9999)
	var same := true
	for i in league.fixtures.size():
		same = same and league.fixtures[i].result.goals == loaded.fixtures[i].result.goals
	_check(same, "a loaded save plays out exactly like the original")

	var goals := 0
	var shots := 0
	var past_regulation := 0
	var wins := 0
	var losses := 0
	for fixture in league.fixtures:
		goals += fixture.result.goals[0] + fixture.result.goals[1]
		shots += fixture.result.shots[0] + fixture.result.shots[1]
		if fixture.result.decided_in != "REG":
			past_regulation += 1
	var complete := true
	for team in league.teams:
		complete = complete and team.games_played() == int(league.rules["games_per_team"])
		wins += team.count("w")
		losses += team.count("l") + team.count("otl")
	_check(complete and wins == losses, "every team plays a full season")
	var games := float(league.fixtures.size())
	var goal_average := goals / games / 2.0
	_check(goal_average > 2.4 and goal_average < 3.8, "scoring is realistic")
	var table := league.standings()
	var rules := league.rules
	print("      %.2f goals, %.1f shots per team; %d%% past regulation; points %d to %d; %d ms" % [
		goal_average, shots / games / 2.0, roundi(past_regulation / games * 100.0),
		table[0].points(rules), table[-1].points(rules), elapsed])
