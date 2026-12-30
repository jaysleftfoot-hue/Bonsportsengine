extends "res://bse/tools/bse_reach.gd"


## The same men in the same places, whatever they are rated.
class SetTeam:
	extends Team
	var fixed := {}

	func lineup(_rng: RandomNumberGenerator = null, _days_off := 2) -> Dictionary:
		return fixed


func _init() -> void:
	game_name = "hockey"
	super()


func reader() -> BseReader:
	return HockeyReader.new()


func _league() -> League:
	return LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 1)


func fields() -> Array[String]:
	var all: Array[String] = ["age", "form", "potential", "stamina_given", "looks.weight", "looks.height"]
	for player: Player in _league().teams[1].roster:
		for group: String in ["ratings", "tendencies", "sense", "skills", "personality"]:
			for key: Variant in player.get(group):
				if not "%s.%s" % [group, key] in all:
					all.append("%s.%s" % [group, key])
	return all


func new_game(field: String) -> Object:
	var league := _league()
	var dice := RandomNumberGenerator.new()
	dice.seed = number
	var teams: Array[Team] = []
	for i in [1, 10]:
		var from := league.teams[i]
		var plan := RandomNumberGenerator.new()
		plan.seed = 9
		var made := SetTeam.new()
		for property in from.get_property_list():
			if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				made.set(property["name"], from.get(property["name"]))
		made.fixed = from.lineup(plan)
		teams.append(made)
	if field != "":
		# One side only: what is weighed against the other side, such as a faceoff, would cancel out.
		for player: Player in teams[0].roster + teams[0].reserves:
			_change(player, field)
	return LiveGame.new(teams[0], teams[1], league.rules, dice)


func _change(player: Player, field: String) -> void:
	var parts := field.split(".")
	if parts.size() == 1:
		match field:
			"age":
				player.age = 38 if player.age < 28 else 19
			"form":
				player.form = 2.5
			"stamina_given":
				player.stamina_given = roundi(moved(Stamina.of(player), 0, 99))
				player.stamina_age = player.age
			_:
				player.set(field, moved(float(player.get(field)), 0, 99))
		return
	var group: Dictionary = player.get(parts[0])
	if not group.has(parts[1]):
		return
	if group[parts[1]] is int or group[parts[1]] is float:
		group[parts[1]] = moved(float(group[parts[1]]), 0, 230) if parts[0] == "looks" else moved(float(group[parts[1]]), 0, 99)
	elif group[parts[1]] is bool:
		group[parts[1]] = not group[parts[1]]


func one_step(game: Object) -> bool:
	(game as LiveGame).step()
	return not (game as LiveGame).is_over()
