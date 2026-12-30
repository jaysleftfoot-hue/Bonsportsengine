extends "res://bse/tools/bse_trace.gd"


func _init() -> void:
	game_name = "hockey"
	super()


func reader() -> BseReader:
	return HockeyReader.new()


func new_game(number: int) -> Object:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, number)
	var dice := RandomNumberGenerator.new()
	dice.seed = number
	if build == "":
		# As it was before edge work counted here, to compare with the recordings of the original game.
		LiveGame.FIX.erase("edges")
	return LiveGame.new(league.teams[number], league.teams[number + 9], league.rules, dice)


func one_step(game: Object) -> bool:
	(game as LiveGame).step()
	return not (game as LiveGame).is_over()
