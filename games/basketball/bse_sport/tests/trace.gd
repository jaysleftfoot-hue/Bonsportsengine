extends "res://bse/tools/bse_trace.gd"


func _init() -> void:
	game_name = "basketball"
	super()


func reader() -> BseReader:
	return BasketballReader.new()


func step_length() -> float:
	return LiveGame.STEP


func new_game(number: int) -> Object:
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, number)
	for team: Team in [league.teams[number], league.teams[number + 40]]:
		team.set_order()
	var game := LiveGame.new()
	game.begin(league.teams[number], league.teams[number + 40], false, number)
	return game


func one_step(game: Object) -> bool:
	(game as LiveGame).step()
	return (game as LiveGame).phase != LiveGame.Phase.OVER


func new_view(number: int) -> Object:
	return new_game(number)


func game_in(view: Object) -> Object:
	return view


func watched_step(view: Object) -> bool:
	var goes := one_step(view)
	LiveFrame.take(view)
	return goes
