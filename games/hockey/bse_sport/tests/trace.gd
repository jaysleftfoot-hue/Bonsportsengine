extends "res://bse/tools/bse_trace.gd"


func _init() -> void:
	game_name = "hockey"
	super()


func reader() -> BseReader:
	return HockeyReader.new()


func new_game(number: int) -> Object:
	return _begin(number, false)


func one_step(game: Object) -> bool:
	(game as LiveGame).step()
	return not (game as LiveGame).is_over()


func new_view(number: int) -> Object:
	return _begin(number, true)


func game_in(view: Object) -> Object:
	return (view as LiveDirector).live


func watched_step(view: Object) -> bool:
	var director: LiveDirector = view
	director.step()
	HockeyFrame.take(director.live)
	for skater in director.skaters:
		director.reach_seen(skater, 0.02)
		director.aims(skater)
	return not director.live.is_over()


## The game itself, or the director that the 3D view watches it through.
func _begin(number: int, is_watched: bool) -> Object:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, number)
	var home: Team = league.teams[number]
	var away: Team = league.teams[number + 9]
	var dice := RandomNumberGenerator.new()
	dice.seed = number
	if build == "":
		# As it was before edge work counted here, to compare with the recordings of the original game.
		LiveGame.FIX.erase("edges")
	if not is_watched:
		return LiveGame.new(home, away, league.rules, dice)
	# LiveDirector.create() rolls once before the game begins. Left out here, so that it is the same game.
	var director := LiveDirector.new(home, away, league.rules)
	director._begin(home, away, league.rules, dice)
	return director
