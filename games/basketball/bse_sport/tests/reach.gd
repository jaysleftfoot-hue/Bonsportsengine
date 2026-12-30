extends "res://bse/tools/bse_reach.gd"


func _init() -> void:
	game_name = "basketball"
	super()


func reader() -> BseReader:
	return BasketballReader.new()


func step_length() -> float:
	return LiveGame.STEP


func _league() -> League:
	return LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 1)


func fields() -> Array[String]:
	var all: Array[String] = ["age", "potential", "height", "wingspan", "weight", "hand"]
	for key in Player.RATINGS:
		all.append("ratings." + key)
	for key: String in _league().teams[1].roster[0].personality:
		all.append("personality." + key)
	return all


func new_game(field: String) -> Object:
	var league := _league()
	var teams: Array[Team] = [league.teams[1], league.teams[41]]
	for team in teams:
		# The order is settled before anything is changed.
		team.set_order()
	if field != "":
		for team in teams:
			for player: Player in team.roster:
				var parts := field.split(".")
				if parts.size() == 2:
					var group: Dictionary = player.get(parts[0])
					group[parts[1]] = roundi(moved(float(group[parts[1]]), 25 if parts[0] == "ratings" else 0, 99))
				elif field == "hand":
					player.hand = "L" if player.hand == "R" else "R"
				else:
					player.set(field, int(player.get(field)) + (3 if field != "weight" else 30))
	var game := LiveGame.new()
	game.begin(teams[0], teams[1], false, number)
	return game


func one_step(game: Object) -> bool:
	(game as LiveGame).step()
	return (game as LiveGame).phase != LiveGame.Phase.OVER
