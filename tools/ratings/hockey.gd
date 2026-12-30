extends "base.gd"

const PACK := LeagueLoader.DEFAULT_PACK
const DERIVED: Array[String] = ["offensive_iq", "defensive_iq", "shooting", "playmaking", "agility", "physical", "defending", "passing", "puck_handling", "checking", "defense", "stamina"]


func _collect() -> void:
	game = "hockey"
	for number in [1, 2]:
		var league := LeagueLoader.new().load_pack(PACK, number)
		_all("league%d" % number, league)
		_round_trip("league%d" % number, league)
	for name in ["combined", "menu", "menus"]:
		var league := League.load_save(place.path_join("ratings/old_saves/hockey_old_%s.json" % name))
		if league == null:
			problems.append("the old save %s can't be read" % name)
			continue
		_all("old_%s" % name, league)
		_round_trip("old_%s" % name, league)
	_oldest()


## Players from before ratings had parts, which are filled in when they are read.
func _oldest() -> void:
	for position in Player.POSITIONS:
		for step in 5:
			var ratings := {}
			var keys: Array = Player.OLD_GOALIE_WEIGHTS.keys() if position == "G" else Skills.OLD.slice(0, 7 + step)
			for i in keys.size():
				ratings[keys[i]] = 48 + (i * 7 + step * 11) % 45
			add("oldest", "%s%d" % [position, step], _fields(Player.from_dict({"id": 900 + step, "first_name": "Old", "last_name": "Data%d" % step, "position": position, "age": 20 + step * 4, "ratings": ratings})))


func _round_trip(source: String, league: League) -> void:
	var path := "user://ratings_check_%d.json" % OS.get_process_id()
	league.save(path)
	var again := League.load_save(path)
	DirAccess.remove_absolute(path)
	_all(source + "_saved", again)
	same(source, source + "_saved")


func _all(source: String, league: League) -> void:
	var seen := {}
	for team in league.teams:
		for player: Player in team.roster + team.reserves:
			_one(source, player, seen)
	for player in league.free_agents:
		_one(source, player, seen)
	if league.draft:
		for entry: Variant in league.draft.to_dict().values():
			if entry is Array:
				for data: Variant in entry:
					if data is Dictionary and data.has("ratings"):
						_one(source, Player.from_dict(data), seen)


func _one(source: String, player: Player, seen: Dictionary) -> void:
	if seen.has(player.id):
		return
	seen[player.id] = true
	add(source, player.id, _fields(player))


func _fields(player: Player) -> Dictionary:
	var kept := {}
	var all := player.to_dict()
	for key: String in ["position", "side", "others", "shoots", "age", "ratings", "tendencies", "sense", "skills", "personality", "potential", "form", "stamina", "stamina_age", "scout_error", "scout_range", "scouted", "sure", "lessons"]:
		if all.has(key):
			kept[key] = all[key]
	for key: String in ["height", "weight"]:
		if player.looks.has(key):
			kept["looks_" + key] = player.looks[key]
	var made := {"overall": player.overall(), "sense_total": Sense.total(player)}
	if not player.is_goalie():
		for key in DERIVED:
			made[key] = player.rating(key)
	for key in Sense.keys_for(player.position):
		made["sense_" + key] = Sense.level(player, key)
	kept["worked_out"] = made
	return kept


func _scripts() -> Array[String]:
	return ["res://core/player.gd", "res://core/skills.gd", "res://core/sense.gd", "res://core/tendencies.gd", "res://core/sub_skills.gd", "res://core/personality.gd", "res://core/stamina.gd", "res://core/stick_skill.gd", "res://core/roster_file.gd", "res://core/player_randomizer.gd", "res://sim/goaltending.gd", "res://sim/skill_effects.gd"]


func _files() -> Array[String]:
	return ["res://core/player.gd", "res://core/skills.gd", "res://core/sense.gd", "res://core/tendencies.gd", "res://core/sub_skills.gd", "res://core/personality.gd", "res://core/stamina.gd", "res://core/stick_skill.gd", "res://core/roster_file.gd", "res://core/roster_import.gd", "res://core/player_generator.gd", "res://core/player_randomizer.gd", "res://leagues/default/players.json", "res://leagues/default/league.json", "res://leagues/default/personality.json"]
