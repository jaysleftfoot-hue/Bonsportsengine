extends "res://bse/tools/bse_trace.gd"
## The seeds are the five games: 1 pro baseball, 2 college baseball, 3 pro football, 4 college football, 5 pro basketball, 6 pro
## baseball with other luck, and so on. A step is a day in baseball and basketball, a week in football and a stage of the summer, and counts as a second.

const EDITIONS: Array[String] = ["baseball_pro", "baseball_college", "football_pro", "football_college", "basketball_pro"]


func _init() -> void:
	game_name = "franchise"
	super()


func reader() -> BseReader:
	return FranchiseReader.new()


func step_length() -> float:
	return 1.0


static func make(number: int) -> World:
	var edition := EDITIONS[(number - 1) % EDITIONS.size()]
	return World.make(edition.get_slice("_", 0), edition.ends_with("college"), "", number)


func new_game(number: int) -> Object:
	return make(number)


func one_step(game: Object) -> bool:
	return FranchiseYear.step(game)


func new_view(number: int) -> Object:
	return make(number)


func game_in(view: Object) -> Object:
	return view


## Reads what the pages read. pages.gd does the same with the real pages.
func watched_step(view: Object) -> bool:
	var goes := one_step(view)
	var w := view as World
	for club in w.clubs:
		club.record()
		club.streak()
		club.payroll()
		w.place_text(club)
		w.next_game(club)
		for man in club.men:
			FranchiseAttributes.of(man)
			man.stats.size()
	w.ranked()
	for place in {Sport.BASEBALL: ["SP", "CF"], Sport.BASKETBALL: ["PG", "C"]}.get(w.sport, ["QB", "WR"]):
		for column: Array in Sport.stat_columns(w.sport, place):
			w.leaders(column[0], [place])
	return goes
