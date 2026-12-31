extends "res://tests/test_base.gd"
## Leagues, roster files and logos that people bring themselves.

const PACK := "user://mods/zz_test"
const FILE := "user://zz_test.csv"


func _init() -> void:
	_run.call_deferred()


func _write(path: String, data: Variant) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(data if data is String else JSON.stringify(data))


func _sum_up(league: League) -> Array:
	return league.teams.map(func(team: Team) -> Array:
		var all := team.roster.map(func(player: Player) -> String: return "%s %s %d %d %d %d %d %s %s" % [player.full_name(), player.position, player.number, player.year, player.age, player.height, player.weight, player.hand, player.ratings.values()])
		all.sort()
		return all)


func _squads(league: League) -> Dictionary:
	return BseRosterMatch.new(BseRosterFile.read(FILE, RosterImport.form()), RosterImport.teams_of(league, "")).by_id()


func _run() -> void:
	var plain := _new_league()
	var data: Dictionary = LeagueLoader.new().read(LeagueLoader.DEFAULT_PACK, "league.json")
	# Leagues.
	var mine := data.duplicate(true)
	mine["name"] = "My League"
	mine["rules"] = {"scholarships": 12}
	mine["teams"][0]["players"] = [{"first_name": "Ada", "last_name": "Stone", "position": "PG", "overall": 88, "year": 3, "number": 4}]
	_write(PACK + ".json", mine)
	_check(PACK + ".json" in LeagueLoader.packs(), "a single file is found")
	var league := LeagueLoader.new().load_league(PACK + ".json", 1)
	var star := league.teams[0].find(league.teams[0].roster.filter(func(one: Player) -> bool: return one.last_name == "Stone")[0].id)
	_check(league.name == "My League" and league.rules["scholarships"] == 12, "its name and rules are taken")
	_check(star.overall() == 88 and star.year == 3 and star.number == 4 and league.teams[0].roster.size() == LeagueLoader.FEWEST, "its player is as written, and others join him")
	for wrong: Array in [[{"scholarships": 99}, "from 10 to 15"], [{"nonsense": 1}, "no rule"], [{"director_can_fire": 3}, "true or false"]]:
		mine["rules"] = wrong[0]
		_check(wrong[1] in LeagueLoader.problem(mine), "refused: " + LeagueLoader.problem(mine))
	_write(PACK + ".json", "{\n oops")
	var loader := LeagueLoader.new()
	_check(loader.load_league(PACK + ".json") == null and "line 2" in loader.error, "broken file: " + loader.error)
	DirAccess.remove_absolute(PACK + ".json")
	# Out and in again.
	LeagueLoader.in_use = LeagueLoader.DEFAULT_PACK
	_check(RosterImport.export(plain, FILE) == OK, "exported")
	var file := BseRosterFile.read(FILE, RosterImport.form())
	_check(file.error == "" and file.problems.is_empty(), "read back without a word: %s %s" % [file.error, file.problems.slice(0, 2)])
	var now := Time.get_ticks_msec()
	var twin := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 77, _squads(plain))
	_check(_sum_up(twin) == _sum_up(plain), "a new league has the same players (%d ms)" % (Time.get_ticks_msec() - now))
	_check(_broken_rules(twin).is_empty(), "nothing is wrong with it: %s" % [_broken_rules(twin).slice(0, 3)])
	# In a league being played.
	league = plain
	league.take_over(league.teams[0])
	var all := _squads(league)
	var first := league.teams[0]
	var second := league.teams[1]
	var kept := first.roster[0]
	kept.career = [{"year": 2020}]
	# Somebody with the same name elsewhere must not get in his way.
	league.teams[-1].roster[0].first_name = kept.first_name
	league.teams[-1].roster[0].last_name = kept.last_name
	var gone := first.roster[1]
	var moved := second.roster[0]
	var row: Dictionary = (all[second.id]["players"] as Array).filter(func(one: Dictionary) -> bool: return one["last_name"] == moved.last_name and one["first_name"] == moved.first_name)[0]
	var players: Array = (all[first.id]["players"] as Array).filter(func(one: Dictionary) -> bool: return one["first_name"] + " " + one["last_name"] != gone.full_name())
	RosterImport.replace(league, {first.id: {"players": players + [row], "reserves": []}})
	_check(kept in first.roster and kept.career.size() == 1, "known players keep their careers")
	_check(not gone in first.roster and moved in first.roster and not moved in second.roster, "players leave and move")
	_check(_broken_rules(league).is_empty(), "nothing is wrong afterwards: %s" % [_broken_rules(league).slice(0, 3)])
	league.staff_recruits = true
	league.start_season()
	for i in 6:
		league.advance()
	_check(_state(_copy(league)) == _state(league), "it plays on, and saves")
	_check(RosterImport.replace_problem(league) != "", "not in the middle of a season")
	_check(RosterImport.template(FILE, RosterImport.teams_of(league, "")) == OK and BseRosterFile.read(FILE, RosterImport.form()).problems.is_empty(), "the template can be read")
	# Logos.
	UiKit.make_theme()
	RosterImport.logo_folder(PACK, RosterImport.teams_of(league, ""))
	var image := Image.create(700, 700, false, Image.FORMAT_RGBA8)
	image.save_png("%s/graphics/%s/logo.png" % [PACK, first.id])
	LeagueLoader.in_use = PACK
	UiKit.forget_logos()
	_check(UiKit.team_picture(first, 40).get_width() == 512 and UiKit.team_picture(second, 40).get_width() < 512, "one school has its own logo, the others the drawn one")
	LeagueLoader.in_use = LeagueLoader.DEFAULT_PACK
	# The screens.
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.show_mods()
	await process_frame
	RosterImport.export(league, FILE)
	main._screen.open_import(FILE)
	await process_frame
	_press(main, "Start a new league with these")
	await process_frame
	_check(main._screen is StartScreen and main._screen._league.teams[0].roster.any(func(one: Player) -> bool: return one.full_name() == kept.full_name()), "a new league starts with the players of the file")
	var other := _new_league(3)
	other.take_over(other.teams[2])
	main._on_league_ready(other)
	main.show_mods()
	await process_frame
	main._screen.save_path = "user://saves/zz_test.json"
	main._screen.open_import(FILE)
	await process_frame
	main._screen._replace(main._screen.find_children("*", "ImportPreview", true, false)[0].found.by_id())
	await process_frame
	_check(main._screen is HubScreen and _sum_up(main._league) == _sum_up(league), "rosters are replaced from the screen")
	_check(FileAccess.file_exists("user://saves/zz_test_before_import.json"), "and there is a backup")
	main.free()
	OS.move_to_trash(ProjectSettings.globalize_path(PACK))
	for path: String in [FILE, "user://saves/zz_test_before_import.json"]:
		DirAccess.remove_absolute(path)
	_finish()


func _press(main: Node, text: String) -> void:
	for button: Button in main._screen.find_children("*", "Button", true, false):
		if button.text.to_lower() == text.to_lower():
			button.pressed.emit()
			return
	_check(false, "there is a button \"%s\"" % text)
