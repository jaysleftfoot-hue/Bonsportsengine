extends "base.gd"


func _collect() -> void:
	game = "basketball"
	for number in [1, 2]:
		var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, number)
		var name := "league%d" % number
		_all(name, league)
		var path := "user://ratings_check_%d.json" % OS.get_process_id()
		league.save(path)
		var again := League.load_save(path)
		DirAccess.remove_absolute(path)
		_all(name + "_saved", again)
		same(name, name + "_saved")


func _all(source: String, league: League) -> void:
	for team in league.teams:
		for player in team.roster:
			add(source, player.id, _fields(player))
	for one in league.recruits:
		if one.from == "":
			add(source + "_recruits" if not source.ends_with("_saved") else source.trim_suffix("_saved") + "_recruits_saved", one.player.id, _fields(one.player))


func _fields(player: Player) -> Dictionary:
	var kept := {}
	var all := player.to_dict()
	for key: String in ["position", "height", "wingspan", "weight", "hand", "year", "age", "ratings", "potential", "personality", "freak", "stars", "scout_error", "scouted"]:
		kept[key] = all[key]
	var made := {"overall": player.overall(), "style": player.style()}
	for spot in Player.POSITIONS:
		made["overall_" + spot] = player.exact_overall(spot)
	kept["worked_out"] = made
	return kept


func _scripts() -> Array[String]:
	return ["res://core/player.gd", "res://core/personality.gd", "res://core/body_size.gd", "res://core/freaks.gd", "res://core/styles.gd", "res://core/player_maker.gd", "res://core/development.gd"]


func _files() -> Array[String]:
	return _scripts() + (["res://core/league_loader.gd", "res://core/player_randomizer.gd", "res://leagues/default/players.json", "res://leagues/default/league.json", "res://leagues/default/personality.json"] as Array[String])
