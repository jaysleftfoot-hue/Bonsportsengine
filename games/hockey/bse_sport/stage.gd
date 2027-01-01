extends BseStage
## Exhibitions and trials on the ice.

var view: LiveMatch3D
var _league: League


func heading() -> String:
	return "Bon Sports: Pro Hockey Manager"


func make_view() -> Node:
	_league = LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 1)
	var dice := RandomNumberGenerator.new()
	dice.seed = number
	var home := _league.teams[number % _league.teams.size()]
	var away := _league.teams[(number + 9) % _league.teams.size()]
	if what == "game":
		view = LiveMatch3D.new()
		view.setup(home, away, _league.rules, dice, _league.sponsors)
		view.is_test = true
		# view=end films it from behind one end.
		# It never takes the camera somebody chose for his own games.
		var angle := "end" if "view=end" in OS.get_cmdline_user_args() else "broadcast"
		view.ready.connect(func() -> void: CameraChoice.give(view._broadcast, angle))
		return view
	var players: Array[Player] = []
	if what == "lab":
		var made := HockeyTrials.new(_league)
		trials = made.trials
		players = made.players
	var staged := StageView.new()
	staged.stage(home, away, _league.rules, dice, players)
	view = staged
	return view


func game() -> Object:
	return view.sim.live


func clock() -> BseClock:
	return view.clock


func reader() -> BseReader:
	return HockeyReader.new()


func take(trial: BseTrial) -> void:
	(view.sim.live as LabGame).take(trial)


func places() -> Array[Vector2]:
	var all: Array[Vector2] = []
	for man in (view.sim.live as LiveGame).men:
		all.append(man.pos)
	if view.sim.live is LabGame and (view.sim.live as LabGame).tasks:
		all.append_array((view.sim.live as LabGame).tasks.sights())
	return all


func title_of(key: String) -> String:
	return "Weight (kg)" if key == "weight" else Player.rating_title(key)


func clear_picture() -> void:
	view._tv.bug.visible = false
	view._tv.third.visible = false
