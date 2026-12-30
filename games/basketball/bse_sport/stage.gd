extends BseStage
## Exhibitions and trials on the floor.

var view: LiveView
var _league: League


func heading() -> String:
	return "Bon Sports: College Basketball"


func make_view() -> Node:
	_league = LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	_league.user_team = _league.teams[number % _league.teams.size()]
	var fixture := Fixture.new()
	fixture.home = _league.user_team
	fixture.away = _league.teams[(number + 40) % _league.teams.size()]
	for team: Team in [fixture.home, fixture.away]:
		team.set_order()
	view = LiveView.new()
	view.league = _league
	view.fixture = fixture
	view.game_seed = number
	if what == "lab":
		var made := BasketballTrials.new(_league)
		trials = made.trials
		var lab := LabGame.new()
		lab.athletes = made.players
		view.sim = lab
		view.replays = false
	elif what == "exhibition":
		view.sim = ThreesGame.new()
	return view


func game() -> Object:
	return view.sim


func clock() -> BseClock:
	return view.clock


func reader() -> BseReader:
	return BasketballReader.new()


func take(trial: BseTrial) -> void:
	(view.sim as LabGame).take_trial(trial)


func places() -> Array[Vector2]:
	var all: Array[Vector2] = []
	for man in view.sim.men:
		all.append(man.at)
	return all


func title_of(key: String) -> String:
	return "Weight (lb)" if key == "weight" else key.capitalize()


func clear_picture() -> void:
	view.bug.visible = false
	for id: int in view.figures:
		var here := false
		for man in view.sim.men:
			here = here or man.player.id == id
		(view.figures[id] as Node3D).visible = here
