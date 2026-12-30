extends "res://tests/test_base.gd"
## Checks lines, roster moves, and importing and exporting rosters. Run from the project folder with:
##   godot --headless --path . --script res://tests/roster_tests.gd

const HEADER := "team,squad,first_name,last_name,position,age,number,potential,salary,contract_years"


func _initialize() -> void:
	_test_lines()
	_test_moves()
	_test_export_and_import()
	_test_messy_files()
	_test_json()
	_test_new_league()
	_test_replacing()
	_test_mods_folder()
	_finish()


func _read(text: String, extension := "csv") -> RosterFile:
	return _read_bytes(text.to_utf8_buffer(), extension)


func _read_bytes(bytes: PackedByteArray, extension := "csv") -> RosterFile:
	var path := "user://test_roster_%d.%s" % [OS.get_process_id(), extension]
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	var result := RosterFile.read(path)
	DirAccess.remove_absolute(path)
	return result


func _team_data(league: League) -> Array:
	return league.teams.map(func(team: Team) -> Dictionary: return {"id": team.id, "city": team.city, "name": team.name})


func _export(league: League) -> String:
	var path := "user://test_export_%d.csv" % OS.get_process_id()
	RosterFile.write_league(path, league)
	var text := FileAccess.get_file_as_string(path)
	DirAccess.remove_absolute(path)
	return text


func _has_problem(file: RosterFile, words: String) -> bool:
	return file.problems.any(func(problem: String) -> bool: return words in problem)


func _test_lines() -> void:
	var league := _new_league()
	var team := league.teams[0]
	var centers := team.depth("C")
	var wingers := team.depth("LW")
	team.lines = {"forwards": [[wingers[3].id, centers[4].id, wingers[2].id]], "defense": [], "goalie": team.depth("G")[1].id}
	team.backup_chance = 0.0
	var lineup := team.lineup(league.rng)
	_check(lineup["forwards"][0] == [wingers[3], centers[4], wingers[2]] and lineup["goalie"] == team.depth("G")[1], "the GM's lines are used")
	centers[4].injury_days = 5
	lineup = team.lineup(league.rng)
	_check(lineup["forwards"][0][1] == centers[0], "an injured player is replaced by the best one left")
	for player in team.everyone():
		player.injury_days = 5
	team.reserves.clear()
	lineup = team.lineup(league.rng)
	var filled := 0
	for unit: Array in lineup["forwards"] + lineup["defense"]:
		filled += unit.filter(func(player: Player) -> bool: return player != null).size()
	_check(filled == 18 and lineup["goalie"] != null, "a team full of injuries can still play")


func _test_moves() -> void:
	var league := _new_league()
	var team := league.teams[0]
	league.user_team = team
	SeasonCycle.advance(league)
	_check(Rosters.send_down(league, team, team.depth("LW")[3]) != "", "too few left wingers is refused")
	var center := team.depth("C")[4]
	_check(Rosters.send_down(league, team, center) == "" and center in team.reserves, "a spare center can be sent down")
	_check(Rosters.call_up(league, team, center) == "" and center in team.roster, "and called up again")
	center.salary = 3_000_000
	center.contract_years = 2
	var before := league.payroll(team)
	_check(Rosters.release(league, team, center) == "" and center in league.free_agents, "a player can be released")
	_check(before - league.payroll(team) == 3_000_000 - 594_000, "part of his salary stays on the books")
	var star := league.teams[1].depth("C")[0]
	Rosters.leave(league.teams[1], star)
	Rosters.to_free_agents(league, star)
	_check(Contracts.sign_free_agent(league, team, star, league.cap_space(team) + 1, 1) != "", "a signing over the cap is refused")


func _test_export_and_import() -> void:
	var league := _new_league(3)
	var text := _export(league)
	var file := _read(text)
	_check(file.error == "" and file.problems.is_empty(), "an exported file has no problems %s" % [file.problems.slice(0, 3)])
	var importer := RosterImport.new(file, _team_data(league))
	_check(importer.unmatched_labels().is_empty(), "every exported team is recognised")
	var data := LeagueLoader.new().read_pack(LeagueLoader.DEFAULT_PACK)
	importer.add_to_pack(data)
	var rebuilt := LeagueLoader.new().build(data, LeagueLoader.DEFAULT_PACK, 99)
	_check(rebuilt != null and _without_potential(_export(rebuilt)) == _without_potential(text), "a new league from an exported file has exactly the same rosters")
	# The file holds what the scouts think, which becomes the truth there, and the new scouts have their own doubts about it.
	var told := {}
	for team in league.teams:
		for player in team.everyone():
			told["%s %s %d %d" % [team.id, player.full_name(), player.age, player.overall()]] = player.seen_potential()
	var kept_guess := true
	for team in rebuilt.teams:
		for player in team.everyone():
			kept_guess = kept_guess and player.potential == int(told["%s %s %d %d" % [team.id, player.full_name(), player.age, player.overall()]])
	_check(kept_guess, "and their potential is what the scouts thought, not the truth")
	var before := _state(league)
	var ids := {}
	for player in league.teams[4].roster:
		ids[player.id] = player.potential
	importer.replace_rosters(league)
	var kept := league.teams[4].roster.all(func(player: Player) -> bool: return ids.get(player.id) == player.potential)
	_check(_export(league) == text and kept, "putting the same file back changes nobody")
	_check(before.length() > 0 and _broken_rules(league).is_empty(), "and leaves the league in order")


func _test_messy_files() -> void:
	var file := _read("\uFEFF Contract Years ; POS;Name;Club;Age ;Salary;Ovr;Notes\r\n3;Goalie;\"Stone, Bo\";Halifax;24;$1,250,000;80;x\r\n2;ld;Al Von Berg;HALIFAX BREAKERS;31;950k;71;\r\n;L;Cy Park;qUe;;1,5M;;\r\n\r\n")
	_check(file.error == "" and file.player_count() == 3, "semicolons, odd headers and a byte order mark are fine")
	var goalie: Dictionary = file.squads["Halifax"]["players"][0]
	_check(goalie["first_name"] == "Bo" and goalie["last_name"] == "Stone" and goalie["salary"] == 1_250_000 and goalie["ratings"]["reflexes"] == 80,
		"\"Last, First\", money and an overall column are understood")
	var defender: Dictionary = file.squads["HALIFAX BREAKERS"]["players"][0]
	_check(defender["position"] == "D" and defender["last_name"] == "Von Berg" and defender["salary"] == 950_000, "LD and 950k are understood")
	_check(file.squads["qUe"]["players"][0]["salary"] == 1_500_000, "a decimal comma is understood")
	var importer := RosterImport.new(file, _team_data(_new_league()))
	_check(importer.mapping == {"Halifax": "HFX", "HALIFAX BREAKERS": "HFX", "qUe": "QUE"}, "teams match by id, city or full name")

	file = _read(HEADER + ",skating\nHFX,,Bo,Stone,C,abc,19,,,,\nHFX,,Al,Berg,X,20,,,,,\n,,No,Team,C,20,,,,,\nHFX,,,,C,20,,,,,\nHFX,,Cy,Park,LW,20,19,,,99,250\nMars,,Di,Voss,D,20,5,,,,\nHFX,,Bo,Stone,C,,8,,,,\nHFX,,=HYPER,\"A \"\"B\"\" C\",G")
	_check(file.player_count() == 4, "bad rows are skipped and the rest are kept (%d)" % file.player_count())
	for words: String in [
		"Row 2 (Bo Stone): age \"abc\" isn't a number", "Row 3: Al Berg was skipped, because the position", "Row 4: No Team was skipped, because there is no team",
		"Row 5: skipped, because there is no name", "Row 6: number 19 is already used by Bo Stone", "Row 6 (Cy Park): contract years must be a number from 0 to 15",
		"Row 6 (Cy Park): skating must be", "Row 8: Bo Stone was skipped, because he is already in row 2",
	]:
		_check(_has_problem(file, words), "reports: %s" % words)
	_check(file.squads["HFX"]["players"][-1]["first_name"] == "HYPER" and file.squads["HFX"]["players"][-1]["last_name"] == "A \"B\" C", "quotes work and formulas are defused")
	importer = RosterImport.new(file, _team_data(_new_league()))
	_check(importer.unmatched_labels() == ["Mars"], "an unknown team is pointed out")
	_check(_read("a,b\n1,2").error != "", "a file without the needed columns is refused")
	_check(_read("").error != "" and _read("x", "txt").error != "", "empty files and other types are refused")
	var old := "team,name,position\nHFX,Jos".to_utf8_buffer()
	old.append(0xE9)
	old.append_array(" Roy,C".to_utf8_buffer())
	_check(_read_bytes(old).squads["HFX"]["players"][0]["first_name"] == "José", "accents from older spreadsheets survive")
	var big := PackedByteArray()
	big.resize(RosterFile.MAX_BYTES + 1)
	_check("too big" in _read_bytes(big).error, "huge files are refused")


func _test_json() -> void:
	var file := _read('{"HFX": [{"first_name": "Bo", "last_name": "Stone", "position": "C", "ratings": {"skating": 90}}, 5], "QUE": {"reserves": [{"name": "Al Berg", "position": "G", "age": "x"}]}}', "json")
	_check(file.error == "" and file.player_count() == 2 and file.problems.size() == 2, "JSON by team works")
	_check(file.squads["HFX"]["players"][0]["ratings"]["skating"] == 90 and file.squads["QUE"]["reserves"].size() == 1, "with ratings and reserves")
	file = _read('[{"team": "HFX", "name": "Bo Stone", "position": "C"}]', "json")
	_check(file.player_count() == 1, "so does a plain list of players")
	_check("Line 1" in _read("{oops", "json").error, "broken JSON is explained")


## Too few players on one team, too many on another, and an expensive one.
func _uneven_file() -> RosterFile:
	var text := HEADER + ",overall\nHFX,,Bo,Stone,C,25,9,80,50000000,4,78\nHFX,,Al,Berg,G,25,,80,50000000,4,78\n"
	for i in 70:
		text += "QUE,,Kid,Number%s,%s,%d,,,,,%d\n" % [String.chr(65 + i / 26) + String.chr(65 + i % 26), Player.POSITIONS[i % 5], 20 + i % 15, 50 + i % 30]
	return _read(text)


func _test_new_league() -> void:
	var file := _uneven_file()
	var data := LeagueLoader.new().read_pack(LeagueLoader.DEFAULT_PACK)
	var importer := RosterImport.new(file, data["teams"])
	_check(importer.roster_notes(LeagueLoader.DEFAULT_RULES).size() == 2, "the preview says which rosters are too small or too big")
	importer.add_to_pack(data)
	var league := LeagueLoader.new().build(data, LeagueLoader.DEFAULT_PACK, 5)
	_check(league != null and league.teams[0].roster.size() == 22 and league.teams[1].roster.size() == 23 and league.teams[1].reserves.size() == int(league.rules["reserve_max"]),
		"small rosters are filled and big ones trimmed")
	_check(league.free_agents.size() == 70 - 23 - int(league.rules["reserve_max"]), "players who don't fit become free agents")
	_check(not RosterImport.cap_notes(league).is_empty(), "teams over the cap are named")
	league.user_team = league.teams[0]
	SeasonCycle.advance(league)
	_check(_broken_rules(league).is_empty() and league.payroll(league.teams[0]) > league.salary_cap(), "they may play their first season over the cap")
	_play_until(league, league.year + 1, League.SEASON)
	_check(_broken_rules(league).is_empty() and league.payroll(league.teams[0]) <= league.salary_cap(), "and are under it a year later")


func _test_replacing() -> void:
	var league := _league_of(6, 4, {"games_per_team": 20})
	league.user_team = league.teams[2]
	_play_until(league, league.year, League.SEASON)
	_check(RosterImport.replace_problem(league) != "", "rosters can't be replaced during the season")
	_play_until(league, league.year + 1, League.PRESEASON)
	var total := league.free_agents.size()
	for team in league.teams:
		total += team.everyone().size()
	var history := league.history.duplicate(true)
	# Take a player from a team that isn't in the file, along with the others.
	var traveller := league.teams[3].depth("D")[0]
	var stats := traveller.career.duplicate(true)
	var file := _uneven_file()
	(file.squads["HFX"]["players"] as Array).append({
		"first_name": traveller.first_name, "last_name": traveller.last_name, "position": "D", "age": traveller.age, "ratings": {"skating": 88}})
	var importer := RosterImport.new(file, _team_data(league))
	var report := importer.replace_rosters(league)
	print("      ", " ".join(report))
	var after := league.free_agents.size()
	for team in league.teams:
		after += team.everyone().size()
	var made_up := league.teams[0].everyone().size() - 3 + maxi(league.teams[3].depth("D").size() - league.quota("D") + 1, 0)
	_check(after >= total + 72 and after <= total + 72 + made_up, "nobody is lost or duplicated (%d before, %d after)" % [total, after])
	_check(traveller in league.teams[0].roster and traveller.career == stats and traveller.rating("skating") == 88.0, "a known player moves with his history")
	_check(league.history == history, "the league's history survives")
	_check(_broken_rules(league).is_empty(), "no roster is broken")
	var copy := _copy(league)
	_play_until(league, league.year + 1, League.SEASON)
	_play_until(copy, copy.year + 1, League.SEASON)
	_check(_broken_rules(league).is_empty(), "the league plays on into a new season")
	_check(_state(league) == _state(copy), "and a save made after the import plays out the same")


## A league file dropped into the mods folder shows up as a pack, loads, and can be read as rosters.
func _test_mods_folder() -> void:
	LeagueLoader.prepare_mods_folder()
	_check(FileAccess.file_exists(LeagueLoader.MODS_FOLDER.path_join(LeagueLoader.MODS_README)), "the mods folder has a README")
	var data := LeagueLoader.new().read_pack(LeagueLoader.DEFAULT_PACK)
	data["name"] = "Test mod"
	for team: Dictionary in data["teams"]:
		team["players"] = [{"first_name": "Mod", "last_name": "Player " + str(team["id"]), "position": "C", "age": 25}]
	var path := LeagueLoader.MODS_FOLDER.path_join("test_mod_%d.json" % OS.get_process_id())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	_check(path in LeagueLoader.find_packs() and LeagueLoader.is_mod(path), "a .json file in the mods folder is a league pack")
	_check(not LeagueLoader.is_mod(LeagueLoader.DEFAULT_PACK), "the built-in league is not a mod")
	var loader := LeagueLoader.new()
	var league := loader.load_pack(path, 3)
	_check(league != null and league.name == "Test mod", "a mod loads: %s" % loader.error)
	var roster := RosterFile.read(path)
	_check(roster.problems.is_empty() and roster.squads.size() == data["teams"].size(), "a mod can be imported as rosters too")
	DirAccess.remove_absolute(path)


func _without_potential(text: String) -> PackedStringArray:
	var column := RosterFile.COLUMNS.find("potential")
	var lines := text.split("\n")
	for i in lines.size():
		var cells := lines[i].split(",")
		if cells.size() > column:
			cells[column] = ""
			lines[i] = ",".join(cells)
	return lines
